import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/groq_env.dart';
import '../models/law_article.dart';
import '../models/law_document.dart';
import 'search_service.dart';

/// فشل واضح للواجهة (مفتاح، شبكة، استجابة غير متوقعة).
class LegalChatException implements Exception {
  LegalChatException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// رسالة سابقة في المحادثة (role: `user` أو `assistant`).
class LegalChatHistoryTurn {
  const LegalChatHistoryTurn({required this.role, required this.content});

  final String role;
  final String content;
}

/// نتيجة جولة محادثة: رد النموذج + المواد التي استُخدمت كمرجع محلي.
class LegalChatTurnResult {
  const LegalChatTurnResult({
    required this.assistantReply,
    required this.sourceHits,
  });

  final String assistantReply;

  /// المواد المختارة محلياً قبل الإرسال لـ Groq (للعرض كمرجع).
  final List<LawSearchHit> sourceHits;
}

abstract final class LegalChatService {
  LegalChatService._();

  static const int _maxArticles = 8;
  static const int _maxCharsPerArticle = 2200;
  static const Duration _httpTimeout = Duration(seconds: 90);
  static const int _maxHistoryMessages = 8;
  static const int _maxHistoryChars = 900;

  static const String _systemPrompt = '''
أنت مساعد قانوني داخل تطبيق سوداني اسمه «اعرف قانونك».
القواعد:
1) أجب بالدارجة السودانية البسيطة والواضحة والمحترمة.
2) اعتمد فقط على نصوص المواد الموجودة تحت قسم «المرجع» أدناه. لا تختلق أرقام مواد ولا نصوصاً غير موجودة في المرجع.
3) إذا المرجع فاضي أو لا يغطي السؤال، قول للمستخدم صراحة إن المعلومات المتوفرة في التطبيق ما كافية للإجابة الدقيقة، ولا تلفّ ولا تخمن قواعد خارج المرجع.
4) هذا توضيح عام من نصوص القوانين المعروضة في التطبيق وليس استشارة قضائية شخصية أو بديلاً عن محامٍ.
5) لو احتجت تذكر رقم مادة أو عنوانها، انقلهما كما وردا في المرجع فقط.
''';

  /// بحث محلي ثم استدعاء Groq بصيغة OpenAI-compatible (`/chat/completions`).
  ///
  /// [conversationHistory]: جولات سابقة فقط (بدون رسالة المستخدم الحالية؛ تُقتطع لتوفير الرموز).
  static Future<LegalChatTurnResult> completeTurn({
    required String userMessage,
    required List<LawDocument> documents,
    List<LegalChatHistoryTurn> conversationHistory = const [],
  }) async {
    final q = userMessage.trim();
    if (q.isEmpty) {
      throw LegalChatException('اكتب سؤالك الأول.');
    }

    final apiKey = resolveGroqApiKey();
    if (apiKey.isEmpty) {
      throw LegalChatException(
        'مفتاح Groq غير مُعدّ. أضف GROQ_API_KEY في ملف `.env` أو استخدم --dart-define=GROQ_API_KEY=…',
      );
    }

    final hits = SearchService.searchInDocuments(
      documents: documents,
      query: q,
    );

    final seen = <String>{};
    final topHits = <LawSearchHit>[];
    for (final h in hits) {
      if (seen.add(h.article.id)) {
        topHits.add(h);
        if (topHits.length >= _maxArticles) break;
      }
    }

    final referenceBlock = _buildReferenceBlock(topHits);
    final url = resolveGroqChatCompletionsUrl();
    final model = resolveGroqModel();

    final userPayload = '''
سؤال المستخدم:
$q

---
المرجع (مواد من قوانين التطبيق فقط — لا تستخدم مصادر خارج هذا القسم):
$referenceBlock
''';

    final messages = <Map<String, String>>[
      {'role': 'system', 'content': _systemPrompt},
      ..._compactHistory(conversationHistory),
      {'role': 'user', 'content': userPayload},
    ];

    final body = jsonEncode({
      'model': model,
      'temperature': 0.35,
      'max_tokens': 1400,
      'messages': messages,
    });

    late http.Response res;
    try {
      res = await http
          .post(
            Uri.parse(url),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $apiKey',
            },
            body: body,
          )
          .timeout(_httpTimeout);
    } catch (e) {
      throw LegalChatException('تعذّر الاتصال بالخادم. تحقق من الإنترنت وحاول مرة تانية.\n($e)');
    }

    late final dynamic decoded;
    try {
      decoded = jsonDecode(res.body);
    } catch (_) {
      throw LegalChatException(
        'استجابة JSON غير صالحة (${res.statusCode}).',
      );
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      final msg = _httpErrorMessage(decoded, res.statusCode);
      throw LegalChatException(msg);
    }

    if (decoded is! Map<String, dynamic>) {
      throw LegalChatException('استجابة غير متوقعة من الخادم.');
    }

    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      throw LegalChatException('لا توجد إجابة في استجابة النموذج.');
    }

    final first = choices.first;
    if (first is! Map) {
      throw LegalChatException('صيغة الاستجابة غير صالحة.');
    }

    final messageObj = first['message'];
    final content =
        messageObj is Map ? messageObj['content']?.toString().trim() : null;
    if (content == null || content.isEmpty) {
      throw LegalChatException('النموذج رجّع نصاً فارغاً.');
    }

    return LegalChatTurnResult(
      assistantReply: content,
      sourceHits: topHits,
    );
  }

  static String _buildReferenceBlock(List<LawSearchHit> hits) {
    if (hits.isEmpty) {
      return '(لا توجد مواد مطابقة قوية من البحث المحلي في نصوص التطبيق لهذا السؤال.)';
    }

    final buf = StringBuffer();
    for (var i = 0; i < hits.length; i++) {
      final h = hits[i];
      final LawArticle a = h.article;
      var text = a.officialText.trim();
      if (text.length > _maxCharsPerArticle) {
        text =
            '${text.substring(0, _maxCharsPerArticle)}\n…[نص المادة اختصر للحد الأقصى]';
      }
      buf.writeln('### مرجع ${i + 1}');
      buf.writeln('القانون: ${h.lawNameAr}');
      buf.writeln('المادة: ${a.articleNumber} — ${a.title}');
      buf.writeln('النص الرسمي:');
      buf.writeln(text);
      buf.writeln();
    }
    return buf.toString().trim();
  }

  static String _httpErrorMessage(dynamic decoded, int statusCode) {
    if (decoded is Map) {
      final err = decoded['error'];
      if (err is Map && err['message'] != null) {
        final m = err['message'].toString().trim();
        if (m.isNotEmpty) return m;
      }
    }
    return 'خطأ من الخادم ($statusCode).';
  }

  static List<Map<String, String>> _compactHistory(
    List<LegalChatHistoryTurn> turns,
  ) {
    if (turns.isEmpty) return const [];

    final slice = turns.length <= _maxHistoryMessages
        ? turns
        : turns.sublist(turns.length - _maxHistoryMessages);

    return slice.map((t) {
      var c = t.content.trim();
      if (c.length > _maxHistoryChars) {
        c = '${c.substring(0, _maxHistoryChars)}\n…[مقتطف]';
      }
      return {'role': t.role, 'content': c};
    }).toList(growable: false);
  }
}
