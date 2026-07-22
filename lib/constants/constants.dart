/// مصفوفة ثابتة لميتادات القوانين ومسارات ملفات الأصول (Flutter `pubspec.yaml`).
/// تاريخ التحديث موحّد كما في نسخة الويب السابقة.
const List<Map<String, Object?>> kLawManifestMaps = [
  {
    'lawKey': 'labor',
    'lawNameAr': 'قانون العمل السوداني لسنة ١٩٩٧ م',
    'assetPath': 'src/assets/laws_data/labor_law.json',
    'lastUpdated': '30 أبريل 2026',
    'isOfficial': false,
  },
  {
    'lawKey': 'personal_status',
    'lawNameAr': 'قانون الأحوال الشخصية للمسلمين لسنة ١٩٩١ م',
    'assetPath': 'src/assets/laws_data/personal_status.json',
    'lastUpdated': '30 أبريل 2026',
    'isOfficial': false,
  },
  {
    'lawKey': 'criminal_procedure',
    'lawNameAr': 'قانون الإجراءات الجنائية السوداني لسنة ١٩٩١ م',
    'assetPath': 'src/assets/laws_data/criminal_procedure_1991.json',
    'lastUpdated': '30 أبريل 2026',
    'isOfficial': false,
  },
];

/// نسخة مُهياّة للاستخدام في الواجهات والتحميل.
class LawManifestEntry {
  const LawManifestEntry({
    required this.lawKey,
    required this.lawNameAr,
    required this.assetPath,
    required this.lastUpdated,
    required this.isOfficial,
  });

  final String lawKey;
  final String lawNameAr;
  final String assetPath;
  final String lastUpdated;
  final bool isOfficial;

  static List<LawManifestEntry> fromMaps() {
    return kLawManifestMaps.map((m) {
      return LawManifestEntry(
        lawKey: m['lawKey']! as String,
        lawNameAr: m['lawNameAr']! as String,
        assetPath: m['assetPath']! as String,
        lastUpdated: m['lastUpdated']! as String,
        isOfficial: m['isOfficial']! as bool,
      );
    }).toList(growable: false);
  }
}

/// نص إخلاء المسؤولية المعروض في التطبيق.
const String kLegalDisclaimerText =
    'هذا النص مرجع تقني مستخرج آلياً، يرجى الرجوع للجريدة الرسمية في القضايا الحساسة';
