import '../models/law_article.dart';
import '../models/law_document.dart';

/// رسالة آمنة للعزل (isolate) لتحليل JSON ثقيل دون تعليق واجهة المستخدم.
typedef LawParseMessage = ({
  String rawJson,
  String manifestLawKey,
  String manifestLawNameAr,
  String lastUpdated,
  bool isOfficial,
});

/// يُستدعى عبر [compute] فقط.
LawDocument parseLawDocumentInIsolate(LawParseMessage msg) {
  final map = decodeJsonMap(msg.rawJson);
  return LawDocument.fromJsonWithMeta(
    map,
    manifestLawKey: msg.manifestLawKey,
    manifestLawNameAr: msg.manifestLawNameAr,
    lastUpdated: msg.lastUpdated,
    isOfficial: msg.isOfficial,
  );
}
