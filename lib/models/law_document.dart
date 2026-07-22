import 'law_article.dart';

/// وثيقة قانون كاملة (ملف JSON واحد).
class LawDocument {
  const LawDocument({
    required this.lawKey,
    required this.lawNameAr,
    required this.versionNote,
    required this.lastUpdated,
    required this.isOfficial,
    required this.articles,
  });

  final String lawKey;
  final String lawNameAr;
  final String? versionNote;
  final String lastUpdated;
  final bool isOfficial;
  final List<LawArticle> articles;

  factory LawDocument.fromJsonWithMeta(
    Map<String, dynamic> json, {
    required String manifestLawKey,
    required String manifestLawNameAr,
    required String lastUpdated,
    required bool isOfficial,
  }) {
    final key = json['lawKey']?.toString() ?? manifestLawKey;
    final name = json['lawNameAr']?.toString() ?? manifestLawNameAr;
    final vn = json['versionNote']?.toString();

    final articles = parseArticlesFromDecoded(json, lawKey: key);

    return LawDocument(
      lawKey: key,
      lawNameAr: name,
      versionNote: vn,
      lastUpdated: lastUpdated,
      isOfficial: isOfficial,
      articles: articles,
    );
  }
}
