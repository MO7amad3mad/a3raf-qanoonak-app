/// بحث **محلي** في نصوص القوانين فقط.
///
/// جلب المحامين من الشبكة يتم عبر [LawyerService] وعميل Supabase بعد تهيئة
/// المشروع في `main.dart` (ملف `assets/env/app.env` أو `--dart-define`).
///
/// تستخدم [LawyerService] هنا [containsNormalized] لتصفية التخصص بعد الجلب.
library;

import '../models/law_article.dart';
import '../models/law_document.dart';

/// تطبيع نصوص عربية للبحث: تشكيل، همزات، ألف/ياء لينة، تاء مربوطة، إلخ.
class ArabicSearchNormalizer {
  ArabicSearchNormalizer._();

  /// نطاقات التشكيل والعلامات الصغيرة الشائعة في النصوص العربية.
  static final RegExp _tashkeel = RegExp(
    r'[\u064B-\u065F\u0670\u0640]',
  );

  static final RegExp _hamzaMarks = RegExp(r'[\u0654\u0655\u0652]');

  static String normalize(String input) {
    if (input.isEmpty) return input;
    var s = input.trim();
    s = s.replaceAll(_tashkeel, '');
    s = s.replaceAll(_hamzaMarks, '');
    s = s.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
    s = s.replaceAll('ى', 'ي');
    s = s.replaceAll('ة', 'ه');
    s = s.replaceAll('ؤ', 'و');
    s = s.replaceAll('ئ', 'ي');
    s = s.replaceAll('ء', '');
    s = s.replaceAll(RegExp(r'\s+'), ' ');
    return s;
  }
}

/// نتيجة بحث مرتبطة بقانون ومادة.
class LawSearchHit {
  const LawSearchHit({
    required this.lawKey,
    required this.lawNameAr,
    required this.article,
  });

  final String lawKey;
  final String lawNameAr;
  final LawArticle article;
}

/// بحث في [officialText] و [keywords] بعد التطبيع.
class SearchService {
  SearchService._();

  static List<LawSearchHit> searchInDocuments({
    required List<LawDocument> documents,
    required String query,
  }) {
    final q = ArabicSearchNormalizer.normalize(query);
    if (q.isEmpty) return const [];

    final hits = <LawSearchHit>[];
    for (final doc in documents) {
      final lawKey = doc.lawKey;
      final lawNameAr = doc.lawNameAr;
      final articles = doc.articles;
      for (final article in articles) {
        if (_matchesArticle(article, q)) {
          hits.add(
            LawSearchHit(
              lawKey: lawKey,
              lawNameAr: lawNameAr,
              article: article,
            ),
          );
        }
      }
    }
    return hits;
  }

  static bool _matchesArticle(LawArticle article, String normalizedQuery) {
    final hayText = ArabicSearchNormalizer.normalize(article.officialText);
    if (hayText.contains(normalizedQuery)) return true;

    for (final k in article.keywords) {
      if (ArabicSearchNormalizer.normalize(k).contains(normalizedQuery)) {
        return true;
      }
      if (normalizedQuery.length >= 2 &&
          ArabicSearchNormalizer.normalize(k) == normalizedQuery) {
        return true;
      }
    }

    final titleNorm = ArabicSearchNormalizer.normalize(article.title);
    if (titleNorm.contains(normalizedQuery)) return true;

    return false;
  }

  /// للاستخدام الداخلي: هل سلسلة مُطبّعة جزء من الأخرى.
  static bool containsNormalized(String haystack, String needle) {
    if (needle.isEmpty) return true;
    return ArabicSearchNormalizer.normalize(haystack)
        .contains(ArabicSearchNormalizer.normalize(needle));
  }
}
