import 'package:flutter/material.dart';
import 'package:safeshield/core/constants/app_colors.dart';

/// Original geometric vector SafeShield logo emblem.
class SafeShieldLogo extends StatelessWidget {
  const SafeShieldLogo({
    super.key,
    this.size = 40,
    this.isProtected = true,
  });

  final double size;
  final bool isProtected;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SafeShieldPainter(isProtected: isProtected),
    );
  }
}

class _SafeShieldPainter extends CustomPainter {
  const _SafeShieldPainter({required this.isProtected});
  final bool isProtected;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final outerPath = Path()
      ..moveTo(w * 0.50, h * 0.06)
      ..lineTo(w * 0.13, h * 0.21)
      ..lineTo(w * 0.13, h * 0.50)
      ..cubicTo(w * 0.13, h * 0.74, w * 0.29, h * 0.90, w * 0.50, h * 0.96)
      ..cubicTo(w * 0.71, h * 0.90, w * 0.87, h * 0.74, w * 0.87, h * 0.50)
      ..lineTo(w * 0.87, h * 0.21)
      ..close();

    final outerPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isProtected
            ? const [AppColors.electricBlueBright, AppColors.electricBlue]
            : const [AppColors.slateGrey, Color(0xFF475569)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(outerPath, outerPaint);

    final innerPath = Path()
      ..moveTo(w * 0.50, h * 0.14)
      ..lineTo(w * 0.21, h * 0.26)
      ..lineTo(w * 0.21, h * 0.50)
      ..cubicTo(w * 0.21, h * 0.69, w * 0.34, h * 0.82, w * 0.50, h * 0.87)
      ..cubicTo(w * 0.66, h * 0.82, w * 0.79, h * 0.69, w * 0.79, h * 0.50)
      ..lineTo(w * 0.79, h * 0.26)
      ..close();

    final innerPaint = Paint()
      ..color = AppColors.deepNavy.withValues(alpha: 0.30);
    canvas.drawPath(innerPath, innerPaint);

    final checkPath = Path()
      ..moveTo(w * 0.34, h * 0.52)
      ..lineTo(w * 0.45, h * 0.63)
      ..lineTo(w * 0.67, h * 0.40);

    final checkPaint = Paint()
      ..color = isProtected ? AppColors.emeraldGreen : AppColors.softWhite
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(checkPath, checkPaint);
  }

  @override
  bool shouldRepaint(covariant _SafeShieldPainter oldDelegate) =>
      oldDelegate.isProtected != isProtected;
}
