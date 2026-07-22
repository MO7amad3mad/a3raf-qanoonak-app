import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_env.dart';
import '../models/lawyer.dart';
import 'search_service.dart';

class LawyerFetchResult {
  const LawyerFetchResult({
    required this.lawyers,
    this.connectionFailed = false,
  });

  final List<Lawyer> lawyers;

  /// `true` عند تعذّر الوصول للسيرفر (غير متصل، انتهاء مهلة، Supabase غير مهيّأ، خطأ شبكة، إلخ).
  final bool connectionFailed;
}

class LawyerService {
  const LawyerService();

  static const Duration _fetchTimeout = Duration(seconds: 20);

  /// يجلب صفوف جدول `lawyers` عبر [Supabase.instance.client].
  ///
  /// المشروع والمفتاح يُقرآن من [resolveSupabaseCredentials] عبر `Supabase.initialize`
  /// في `main.dart`؛ إن كانت [isPlaceholderSupabaseConfig] تمنع التهيئة، يفشل الوصول برفق.
  ///
  /// عند تمرير [specialization] (غير فارغ)، تُصفّى القائمة حسب التخصص
  /// بفلترة محلّية بسيطة (تطبيع عربي مثل بحث القوانين).
  Future<LawyerFetchResult> getLawyers({String? specialization}) async {
    final SupabaseClient client;
    try {
      client = Supabase.instance.client;
    } catch (_) {
      return const LawyerFetchResult(lawyers: [], connectionFailed: true);
    }

    final dynamic rows;
    try {
      rows = await client
          .from('lawyers')
          .select('id,name,specialization,phone,bio,lat,lng,rating')
          .timeout(_fetchTimeout);
    } on TimeoutException {
      return const LawyerFetchResult(lawyers: [], connectionFailed: true);
    } catch (_) {
      return const LawyerFetchResult(lawyers: [], connectionFailed: true);
    }

    try {
      final rowsList = List<Map<String, dynamic>>.from(rows as List);
      var lawyers = rowsList.map(Lawyer.fromJson).toList(growable: false);

      final spec = specialization?.trim();
      if (spec != null && spec.isNotEmpty) {
        lawyers = lawyers
            .where(
              (l) => SearchService.containsNormalized(l.specialization, spec),
            )
            .toList(growable: false);
      }

      return LawyerFetchResult(lawyers: lawyers, connectionFailed: false);
    } catch (_) {
      return const LawyerFetchResult(lawyers: [], connectionFailed: true);
    }
  }
}
