import 'package:flutter/material.dart';

/// موجات ناعمة بلون الفرع تُرسم خلف رأس الصفحة، بدل البلوك المتدرّج الثقيل.
class SoftWavesBackground extends StatelessWidget {
  final Color color;
  final double height;

  const SoftWavesBackground({
    super.key,
    required this.color,
    this.height = 250,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _SoftWavesPainter(color)),
    );
  }
}

class _SoftWavesPainter extends CustomPainter {
  final Color color;

  _SoftWavesPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // موجة عريضة أعلى الصفحة
    paint.color = color.withValues(alpha: 0.10);
    final wide = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.52)
      ..quadraticBezierTo(
        size.width * 0.70,
        size.height * 0.82,
        size.width * 0.44,
        size.height * 0.52,
      )
      ..quadraticBezierTo(
        size.width * 0.18,
        size.height * 0.24,
        0,
        size.height * 0.46,
      )
      ..close();
    canvas.drawPath(wide, paint);

    // موجة أفتح فوقها لإحساس الطبقات
    paint.color = color.withValues(alpha: 0.06);
    final soft = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.26)
      ..quadraticBezierTo(
        size.width * 0.62,
        size.height * 0.58,
        size.width * 0.32,
        size.height * 0.30,
      )
      ..quadraticBezierTo(
        size.width * 0.12,
        size.height * 0.14,
        0,
        size.height * 0.24,
      )
      ..close();
    canvas.drawPath(soft, paint);
  }

  @override
  bool shouldRepaint(covariant _SoftWavesPainter oldDelegate) =>
      oldDelegate.color != color;
}
