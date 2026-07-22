import 'dart:math' as math;
import 'package:flutter/material.dart';

class CustomLoadingWidget extends StatefulWidget {
  const CustomLoadingWidget({
    super.key,
    this.message = 'جاري تحميل المواد القانونية...',
  });

  final String message;

  @override
  State<CustomLoadingWidget> createState() => _CustomLoadingWidgetState();
}

class _CustomLoadingWidgetState extends State<CustomLoadingWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final bob = Curves.easeInOut.transform(_controller.value);
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.translate(
                  offset: Offset(0, -6 + bob * 12),
                  child: CustomPaint(
                    size: const Size(170, 160),
                    painter: _ScalesOfJusticePainter(progress: _controller.value),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ScalesOfJusticePainter extends CustomPainter {
  _ScalesOfJusticePainter({required this.progress});

  final double progress;
  static const Color copper = Color(0xFFC5A059);
  static const Color dark = Color(0xFF111111);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final beamHalf = size.width * 0.28;
    final swing = math.sin(progress * 2 * math.pi) * 0.07; // وقور وبطيء

    final polePaint = Paint()
      ..color = dark
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final accentPaint = Paint()
      ..color = copper
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final fillPaint = Paint()..color = copper.withValues(alpha: 0.16);

    // Base
    final baseRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.92),
        width: size.width * 0.55,
        height: 18,
      ),
      const Radius.circular(9),
    );
    canvas.drawRRect(baseRect, fillPaint);
    canvas.drawRRect(baseRect, accentPaint);

    // Pole + top ring
    canvas.drawLine(
      Offset(size.width / 2, size.height * 0.23),
      Offset(size.width / 2, size.height * 0.84),
      polePaint,
    );
    canvas.drawCircle(Offset(size.width / 2, size.height * 0.16), 10, accentPaint);

    // Beam
    final leftBeam = Offset(center.dx - beamHalf, center.dy + swing * 30);
    final rightBeam = Offset(center.dx + beamHalf, center.dy - swing * 30);
    canvas.drawLine(leftBeam, rightBeam, polePaint);
    canvas.drawLine(leftBeam, rightBeam, accentPaint);

    // Chains + bowls
    _drawPan(canvas, leftBeam, side: -1, tilt: swing, accentPaint: accentPaint, fillPaint: fillPaint);
    _drawPan(canvas, rightBeam, side: 1, tilt: swing, accentPaint: accentPaint, fillPaint: fillPaint);
  }

  void _drawPan(
    Canvas canvas,
    Offset anchor, {
    required int side,
    required double tilt,
    required Paint accentPaint,
    required Paint fillPaint,
  }) {
    final chainLen = 34.0 + (side * tilt * 22);
    final panCenter = Offset(anchor.dx, anchor.dy + chainLen);
    canvas.drawLine(anchor, panCenter, accentPaint);
    final rect = Rect.fromCenter(center: panCenter, width: 42, height: 18);
    final pan = RRect.fromRectAndRadius(rect, const Radius.circular(9));
    canvas.drawRRect(pan, fillPaint);
    canvas.drawRRect(pan, accentPaint);
  }

  @override
  bool shouldRepaint(covariant _ScalesOfJusticePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
