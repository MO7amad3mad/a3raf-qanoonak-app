import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';

/// يدمج متغيرات `.env` في جذر المشروع فوق القيم المحمّلة من الأصول (سطح المكتب فقط).
void mergeProjectRootEnvIntoDotenv() {
  try {
    final f = File('.env');
    if (!f.existsSync()) return;
    final lines = f.readAsLinesSync();
    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final eq = line.indexOf('=');
      if (eq <= 0) continue;
      final key = line.substring(0, eq).trim();
      var val = line.substring(eq + 1).trim();
      if ((val.startsWith('"') && val.endsWith('"')) ||
          (val.startsWith("'") && val.endsWith("'"))) {
        val = val.substring(1, val.length - 1);
      }
      dotenv.env[key] = val;
    }
  } catch (_) {}
}
