import 'dart:convert';

/// مادة قانون واحدة. [id] فريد ضمن التطبيق (مثلاً: `labor|12`).
class LawArticle {
  const LawArticle({
    required this.id,
    required this.articleNumber,
    required this.title,
    required this.officialText,
    required this.dialectExplanation,
    required this.keywords,
  });

  final String id;
  final String articleNumber;
  final String title;
  final String officialText;
  final String dialectExplanation;
  final List<String> keywords;

  factory LawArticle.fromJson(
    Map<String, dynamic> json, {
    required String lawKey,
  }) {
    final numStr = json['articleNumber']?.toString() ?? '';
    final kw = json['keywords'];
    final List<String> keywordsList = kw is List
        ? kw.map((e) => e.toString()).toList(growable: false)
        : const <String>[];

    return LawArticle(
      id: '$lawKey|$numStr',
      articleNumber: numStr,
      title: json['title']?.toString() ?? '',
      officialText: json['officialText']?.toString() ?? '',
      dialectExplanation: json['dialectExplanation']?.toString() ?? '',
      keywords: keywordsList,
    );
  }

  Map<String, dynamic> toJson() => {
        'articleNumber': articleNumber,
        'title': title,
        'officialText': officialText,
        'dialectExplanation': dialectExplanation,
        'keywords': keywords,
      };

  @override
  String toString() => '$id: $title';
}

/// يُستدعى من [compute] لتحليل JSON نصي إلى قائمة مواد (بدون لف [LawDocument] كاملاً هنا إن لزم).
List<LawArticle> parseArticlesFromDecoded(
  Map<String, dynamic> decoded, {
  required String lawKey,
}) {
  final raw = decoded['articles'];
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map(
        (e) => LawArticle.fromJson(
          Map<String, dynamic>.from(e),
          lawKey: lawKey,
        ),
      )
      .toList(growable: false);
}

Map<String, dynamic> decodeJsonMap(String source) {
  final dynamic v = jsonDecode(source);
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return Map<String, dynamic>.from(v);
  throw const FormatException('Expected JSON object at root');
}
