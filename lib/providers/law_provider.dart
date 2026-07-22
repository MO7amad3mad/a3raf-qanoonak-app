import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../constants/constants.dart';
import '../models/law_document.dart';
import '../services/law_json_isolate.dart';

class LawProvider extends ChangeNotifier {
  List<LawDocument>? _documents;
  bool _loading = false;
  String? _error;

  List<LawDocument>? get documents => _documents;
  bool get isLoading => _loading;
  String? get loadError => _error;
  bool get hasLoaded => _documents != null && _error == null;

  /// يحمّل ملفات JSON من الأصول؛ التحليل يتم في isolate عبر [compute] لتخفيف الضغط على الـ UI.
  Future<void> loadLaws() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final manifest = LawManifestEntry.fromMaps();
      final out = <LawDocument>[];

      for (final entry in manifest) {
        final raw = await rootBundle.loadString(entry.assetPath);
        final doc = await compute<LawParseMessage, LawDocument>(
          parseLawDocumentInIsolate,
          (
            rawJson: raw,
            manifestLawKey: entry.lawKey,
            manifestLawNameAr: entry.lawNameAr,
            lastUpdated: entry.lastUpdated,
            isOfficial: entry.isOfficial,
          ),
        );
        out.add(doc);
      }

      _documents = out;
    } catch (e, st) {
      _error = e.toString();
      if (kDebugMode) {
        debugPrintStack(stackTrace: st);
      }
      _documents = null;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  LawDocument? documentByKey(String lawKey) {
    final list = _documents;
    if (list == null) return null;
    for (final d in list) {
      if (d.lawKey == lawKey) return d;
    }
    return null;
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
