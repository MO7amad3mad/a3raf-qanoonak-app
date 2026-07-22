import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/merge_project_root_env.dart';
import 'config/supabase_env.dart';
import 'providers/law_provider.dart';
import 'theme/app_theme.dart';
import 'views/home_view.dart';
import 'views/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _loadDotEnv();
  await _initSupabase();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LawProvider()..loadLaws()),
      ],
      child: const A3rafQanoonakApp(),
    ),
  );
}

Future<void> _loadDotEnv() async {
  try {
    await dotenv.load(fileName: 'assets/env/app.env');
  } catch (e, st) {
    if (kDebugMode) {
      debugPrint('تعذّر تحميل assets/env/app.env — يُستخدم dart-define أو القيم الافتراضية: $e');
      debugPrint('$st');
    }
  }
  // على الويب لا يُستخدم؛ على الهاتف غالباً ما يوجد الملف — على سطح المكتب يغطي جذر `.env`.
  mergeProjectRootEnvIntoDotenv();
}

Future<void> _initSupabase() async {
  final (:url, :anonKey) = resolveSupabaseCredentials();

  if (isPlaceholderSupabaseConfig(url, anonKey)) {
    if (kDebugMode) {
      debugPrint(
        'Supabase: لم تُهيَّأ — عنوان المشروع أو مفتاح anon غير صالحين أو ما زالوا قيمًا وهمية.',
      );
    }
    return;
  }

  try {
    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
    );
  } catch (e, st) {
    if (kDebugMode) {
      debugPrint('Supabase.initialize تعذّر: $e');
      debugPrint('$st');
    }
  }
}

class A3rafQanoonakApp extends StatelessWidget {
  const A3rafQanoonakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'اعرف قانونك',
      theme: AppTheme.light(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: SplashScreen.routeName,
      routes: {
        SplashScreen.routeName: (_) => const SplashScreen(),
        '/home': (_) => const HomeView(),
      },
    );
  }
}
