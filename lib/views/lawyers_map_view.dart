import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../layouts/main_layout.dart';
import '../models/lawyer.dart';
import '../services/lawyer_service.dart';
import '../theme/app_theme.dart';

/// صورة الشعار المصغرة لعلامات الخريطة (نفس الأصل المستخدم للـ Splash).
const String _kLawyerMapMarkerAsset = 'assets/images/splash_logo.png';

class LawyersMapView extends StatefulWidget {
  const LawyersMapView({
    super.key,
    this.initialSpecialization,
  });

  final String? initialSpecialization;

  @override
  State<LawyersMapView> createState() => _LawyersMapViewState();
}

class _LawyersMapViewState extends State<LawyersMapView> {
  static const LatLng _khartoumCenter = LatLng(15.5007, 32.5599);
  final MapController _mapController = MapController();
  final LawyerService _lawyerService = const LawyerService();

  bool _loading = true;
  bool _connectionFailed = false;
  List<Lawyer> _lawyers = const [];
  Lawyer? _selectedLawyer;

  @override
  void initState() {
    super.initState();
    _loadLawyers();
  }

  Future<void> _loadLawyers() async {
    setState(() {
      _loading = true;
      _connectionFailed = false;
    });

    final result = await _lawyerService.getLawyers(
      specialization: widget.initialSpecialization,
    );

    if (!mounted) return;
    setState(() {
      _lawyers = result.lawyers;
      _connectionFailed = result.connectionFailed;
      _selectedLawyer = result.lawyers.isNotEmpty ? result.lawyers.first : null;
      _loading = false;
    });

    if (_selectedLawyer != null) {
      _mapController.move(
        LatLng(_selectedLawyer!.lat, _selectedLawyer!.lng),
        12.8,
      );
    }
  }

  Future<void> _jumpToCurrentLocation() async {
    final allowed = await _ensureLocationPermission();
    if (!allowed) return;

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );
      if (!mounted) return;
      _mapController.move(LatLng(position.latitude, position.longitude), 13.6);
    } catch (_) {
      _showInfoSnackBar('تعذر تحديد موقعك حالياً، حاول مرة أخرى');
    }
  }

  Future<bool> _ensureLocationPermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showInfoSnackBar('فعّل خدمة الموقع أولاً ثم حاول مجدداً');
        return false;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        _showInfoSnackBar('يلزم منح إذن الموقع لعرض موقعك الحالي');
        return false;
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('إذن الموقع مرفوض نهائياً. فعّله من الإعدادات'),
            action: SnackBarAction(
              label: 'الإعدادات',
              onPressed: Geolocator.openAppSettings,
            ),
          ),
        );
        return false;
      }

      return true;
    } catch (_) {
      _showInfoSnackBar('تعذر التحقق من أذونات الموقع');
      return false;
    }
  }

  void _showInfoSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openPhone(String phone) async {
    final uri = Uri.parse('tel:$phone');
    try {
      final canLaunch = await canLaunchUrl(uri);
      if (!canLaunch) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('عذراً، تعذر فتح تطبيق الاتصال')),
        );
        return;
      }

      final opened = await launchUrl(uri);
      if (!opened) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('عذراً، تعذر فتح تطبيق الاتصال')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('عذراً، تعذر فتح تطبيق الاتصال')),
      );
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('https://wa.me/${clean.replaceAll('+', '')}');
    try {
      final canLaunch = await canLaunchUrl(uri);
      if (!canLaunch) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('يبدو إنك ما منزل واتساب، جرب اتصل بيهو مكالمة'),
          ),
        );
        return;
      }

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('يبدو إنك ما منزل واتساب، جرب اتصل بيهو مكالمة'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يبدو إنك ما منزل واتساب، جرب اتصل بيهو مكالمة'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.initialSpecialization == null
                ? 'خريطة المحامين'
                : 'محامون: ${widget.initialSpecialization}',
          ),
          actions: [
            IconButton(
              tooltip: 'موقعي الحالي',
              onPressed: _jumpToCurrentLocation,
              icon: const Icon(Icons.my_location_rounded),
            ),
          ],
        ),
        body: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _khartoumCenter,
                initialZoom: 11.7,
                onTap: (_, __) {
                  if (_selectedLawyer != null) {
                    setState(() => _selectedLawyer = null);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.nextgen.a3rafqanoonak',
                ),
                MarkerLayer(
                  markers: _lawyers
                      .map(
                        (l) => Marker(
                          point: LatLng(l.lat, l.lng),
                          width: _LawyerBrandMarker.kSize,
                          height: _LawyerBrandMarker.kSize,
                          alignment: Alignment.center,
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedLawyer = l),
                            child: _LawyerBrandMarker(
                              selected: _selectedLawyer?.id == l.id,
                            ),
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ),
            if (_loading) const _LawyersShimmerLoading(),
            if (!_loading && _connectionFailed && _lawyers.isEmpty)
              const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'تأكد من الاتصال لرؤية المحامين',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            if (!_loading && !_connectionFailed && _lawyers.isEmpty)
              const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text('لا توجد بيانات محامين حسب الفلتر الحالي.'),
                  ),
                ),
              ),
            if (_selectedLawyer != null) _LawyerBottomCard(
              lawyer: _selectedLawyer!,
              onCallTap: _openPhone,
              onWhatsappTap: _openWhatsApp,
            ),
          ],
        ),
      ),
    );
  }
}

class _LawyerBottomCard extends StatelessWidget {
  const _LawyerBottomCard({
    required this.lawyer,
    required this.onCallTap,
    required this.onWhatsappTap,
  });

  final Lawyer lawyer;
  final Future<void> Function(String phone) onCallTap;
  final Future<void> Function(String phone) onWhatsappTap;

  @override
  Widget build(BuildContext context) {
    final cairo = GoogleFonts.cairoTextTheme(
      Theme.of(context).textTheme,
    );

    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 28,
                spreadRadius: -4,
                offset: const Offset(0, 14),
              ),
              BoxShadow(
                color: const Color(0xFFC5A059).withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    const Color(0xFFFFFBF7),
                    const Color(0xFFF7EFE6).withValues(alpha: 0.98),
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFFC5A059).withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    lawyer.name,
                    style: cairo.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF8B5A28),
                      height: 1.25,
                    ),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    lawyer.specialization,
                    style: cairo.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.darkWoodBrown.withValues(alpha: 0.88),
                    ),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      children: [
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(
                            Icons.star_rounded,
                            size: 20,
                            color: AppTheme.copperGold.withValues(alpha: 0.95),
                          ),
                        ),
                        const WidgetSpan(child: SizedBox(width: 6)),
                        TextSpan(
                          text: lawyer.rating.toStringAsFixed(1),
                          style: cairo.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkWoodBrown,
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.right,
                  ),
                  if (lawyer.bio.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      lawyer.bio,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: cairo.bodySmall?.copyWith(
                        height: 1.45,
                        color: AppTheme.darkWoodBrown.withValues(alpha: 0.78),
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => onCallTap(lawyer.phone),
                          icon: const Icon(Icons.call_outlined),
                          label: Text(
                            'اتصال مباشر',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            foregroundColor: const Color(0xFF8B5A28),
                            side: BorderSide(
                              color:
                                  AppTheme.copperGold.withValues(alpha: 0.65),
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => onWhatsappTap(lawyer.phone),
                          icon: const Icon(Icons.chat_bubble_outline_rounded),
                          label: Text(
                            'واتساب',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// دبّوس خريطة بشعار العلامة (مصغّر ومستدير)، بدلاً من أيقونة تقليدية.
class _LawyerBrandMarker extends StatelessWidget {
  const _LawyerBrandMarker({required this.selected});

  static const double kSize = 50;

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final blur = selected ? 16.0 : 10.0;
    final scale = selected ? 1.06 : 1.0;

    return AnimatedScale(
      scale: scale,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: Container(
        width: kSize,
        height: kSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: selected ? 0.35 : 0.26),
              blurRadius: blur,
              offset: Offset(0, selected ? 8 : 5),
            ),
            BoxShadow(
              color:
                  AppTheme.copperGold.withValues(alpha: selected ? 0.42 : 0.22),
              blurRadius: selected ? 14 : 10,
              spreadRadius: -2,
            ),
          ],
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color:
                  Color.lerp(AppTheme.copperGold, Colors.white, 0.12) ??
                      AppTheme.copperGold,
              width: selected ? 2.2 : 1.85,
            ),
            color: const Color(0xFF151515),
          ),
          child: ClipOval(
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Image.asset(
                _kLawyerMapMarkerAsset,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.balance_rounded,
                  size: selected ? 28 : 24,
                  color: AppTheme.copperGold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LawyersShimmerLoading extends StatelessWidget {
  const _LawyersShimmerLoading();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        color: Colors.black.withValues(alpha: 0.1),
        child: Shimmer.fromColors(
          period: const Duration(milliseconds: 1400),
          baseColor: const Color(0xFFD8CCBD),
          highlightColor: const Color(0xFFF5EEE4),
          child: Stack(
            children: [
              Align(
                alignment: const Alignment(-0.45, -0.15),
                child: _markerSkeleton(),
              ),
              Align(
                alignment: const Alignment(0.32, -0.05),
                child: _markerSkeleton(),
              ),
              Align(
                alignment: const Alignment(0.08, 0.25),
                child: _markerSkeleton(),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _line(width: 180, height: 14),
                      const SizedBox(height: 8),
                      _line(width: 120, height: 11),
                      const SizedBox(height: 6),
                      _line(width: 100, height: 11),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _line(width: 120, height: 38, radius: 10)),
                          const SizedBox(width: 8),
                          Expanded(child: _line(width: 120, height: 38, radius: 10)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _markerSkeleton() {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
    );
  }

  static Widget _line({
    required double width,
    required double height,
    double radius = 8,
  }) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
