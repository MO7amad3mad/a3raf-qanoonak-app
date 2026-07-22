import 'package:flutter_dotenv/flutter_dotenv.dart';

/// افتراضي غير سري: نموذج Groq ومسار OpenAI-compatible.
const String kDefaultGroqModel = 'llama-3.3-70b-versatile';
const String kDefaultGroqApiBase = 'https://api.groq.com/openai/v1';

/// من `assets/env/app.env` ثم دمج `.env` في الجذر (انظر `main.dart`) أو `--dart-define`.
String resolveGroqApiKey() {
  const fromDefine = String.fromEnvironment('GROQ_API_KEY');
  if (fromDefine.trim().isNotEmpty) return fromDefine.trim();
  return dotenv.env['GROQ_API_KEY']?.trim() ?? '';
}

String resolveGroqModel() {
  const fromDefine = String.fromEnvironment('GROQ_MODEL');
  if (fromDefine.trim().isNotEmpty) return fromDefine.trim();
  return dotenv.env['GROQ_MODEL']?.trim().isNotEmpty == true
      ? dotenv.env['GROQ_MODEL']!.trim()
      : kDefaultGroqModel;
}

/// يُكمَّل بـ `/chat/completions` عند الحاجة.
String resolveGroqChatCompletionsUrl() {
  const fromDefine = String.fromEnvironment('GROQ_API_URL');
  final raw = fromDefine.trim().isNotEmpty
      ? fromDefine.trim()
      : (dotenv.env['GROQ_API_URL']?.trim().isNotEmpty == true
          ? dotenv.env['GROQ_API_URL']!.trim()
          : kDefaultGroqApiBase);
  var base = raw.replaceAll(RegExp(r'/+$'), '');
  if (base.endsWith('/chat/completions')) return base;
  return '$base/chat/completions';
}

bool get isGroqConfigured => resolveGroqApiKey().isNotEmpty;
