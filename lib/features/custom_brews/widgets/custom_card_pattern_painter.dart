import 'dart:math' as math;
import 'package:flutter/material.dart';

class CustomCardPatternPainter extends CustomPainter {
  final String pattern;

  const CustomCardPatternPainter({required this.pattern});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    if (pattern == 'minimal') {
      final sheenPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.09)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(size.width * 0.88, size.height * 0.18),
        size.height * 0.55,
        sheenPaint,
      );
      return;
    }

    if (pattern == 'dots') {
      final dotPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..style = PaintingStyle.fill;
      for (double x = 14; x < size.width; x += 16) {
        for (double y = 10; y < size.height; y += 14) {
          canvas.drawCircle(Offset(x, y), 1.4, dotPaint);
        }
      }
      return;
    }

    if (pattern == 'rings') {
      final center = Offset(size.width * 0.86, size.height * 0.25);
      for (int i = 1; i <= 4; i++) {
        canvas.drawCircle(center, i * 15.0, paint);
      }
      return;
    }

    // Default: decorative dual wave
    for (int layer = 0; layer < 2; layer++) {
      final path = Path();
      final baseY = size.height * (0.42 + layer * 0.28);
      path.moveTo(0, baseY);
      for (double x = 0; x <= size.width; x += 8) {
        final y = baseY + math.sin((x / size.width) * math.pi * 2.2 + layer) * 6.0;
        path.lineTo(x, y);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomCardPatternPainter oldDelegate) {
    return oldDelegate.pattern != pattern;
  }
}
