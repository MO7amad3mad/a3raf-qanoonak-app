import 'package:flutter_dotenv/flutter_dotenv.dart';

/// يعتمد التطبيق على [flutter_dotenv] + `--dart-define`؛ لا توجد مفاتيح وهمية مدمجة في الكود.
typedef SupabaseCredentialPair = ({String url, String anonKey});

bool isPlaceholderSupabaseConfig(String url, String anonKey) {
  final u = url.trim();
  final k = anonKey.trim();
  if (u.isEmpty || k.isEmpty) return true;
  final lu = u.toLowerCase();
  final lk = k.toLowerCase();
  if (lu.contains('your-project-id')) return true;
  if (lu.contains('placeholder')) return true;
  if (lk == 'your-anon-key' || lk.contains('your_anon')) return true;
  if (!u.startsWith('https://')) return true;
  if (!(lu.contains('.supabase.co') || lu.contains('supabase.com'))) {
    return true;
  }
  return false;
}

/// أولوية القراءة: `--dart-define` ثم متغيرات البيئة المحمّلة.
SupabaseCredentialPair resolveSupabaseCredentials() {
  const fromDefineUrl = String.fromEnvironment('SUPABASE_URL');
  const fromDefineKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  final fromEnvUrl = dotenv.env['SUPABASE_URL']?.trim() ?? '';
  final fromEnvKey = dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';

  final url =
      fromDefineUrl.isNotEmpty ? fromDefineUrl.trim() : fromEnvUrl;
  final anonKey =
      fromDefineKey.isNotEmpty ? fromDefineKey.trim() : fromEnvKey;

  return (url: url, anonKey: anonKey);
}
