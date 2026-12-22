import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../theme/business_theme.dart';
import '../models/business_enterprise_models.dart';

/// Koleksi ikon vektor kustom bertema Specialty Coffee Minimalist-Modern
/// untuk seluruh 10 modul di Mode Bisnis Caffee Labs.
///
/// Seluruh ikon digambar di grid koordinat 24x24 yang seragam dengan
/// proporsi garis, radius sudut, dan gaya duotone yang konsisten.
class BusinessModuleCustomIcon extends StatelessWidget {
  final String moduleId;
  final Color accentColor;
  final BusinessIconStyle style;
  final double size;
  final double badgeRadius;

  const BusinessModuleCustomIcon({
    super.key,
    required this.moduleId,
    required this.accentColor,
    this.style = BusinessIconStyle.duotoneWarm,
    this.size = 40,
    this.badgeRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final BoxDecoration badgeDecoration;
    final Color primaryStroke;
    final Color secondaryFill;

    switch (style) {
      case BusinessIconStyle.duotoneWarm:
        badgeDecoration = BoxDecoration(
          color: accentColor.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(badgeRadius),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.24),
            width: 1,
          ),
        );
        primaryStroke = accentColor;
        secondaryFill = accentColor.withValues(alpha: 0.20);
      case BusinessIconStyle.monoEspresso:
        badgeDecoration = BoxDecoration(
          color: const Color(0xFFF3ECE2),
          borderRadius: BorderRadius.circular(badgeRadius),
          border: Border.all(
            color: const Color(0xFFE0D4C3),
            width: 1,
          ),
        );
        primaryStroke = BusinessTheme.espressoPrimary;
        secondaryFill = BusinessTheme.goldAccent.withValues(alpha: 0.22);
      case BusinessIconStyle.vibrantPro:
        badgeDecoration = BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accentColor,
              Color.lerp(accentColor, BusinessTheme.espressoPrimary, 0.28) ??
                  accentColor,
            ],
          ),
          borderRadius: BorderRadius.circular(badgeRadius),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.22),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        );
        primaryStroke = Colors.white;
        secondaryFill = Colors.white.withValues(alpha: 0.24);
    }

    final glyphSize = size * 0.56;

    return Container(
      key: Key('biz_custom_icon_${moduleId}_${style.name}'),
      width: size,
      height: size,
      decoration: badgeDecoration,
      alignment: Alignment.center,
      child: CustomPaint(
        size: Size.square(glyphSize),
        painter: _BusinessModuleGlyphPainter(
          moduleId: moduleId,
          strokeColor: primaryStroke,
          fillColor: secondaryFill,
        ),
      ),
    );
  }
}

class _BusinessModuleGlyphPainter extends CustomPainter {
  final String moduleId;
  final Color strokeColor;
  final Color fillColor;

  const _BusinessModuleGlyphPainter({
    required this.moduleId,
    required this.strokeColor,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24.0;
    final sy = size.height / 24.0;
    canvas.save();
    canvas.scale(sx, sy);

    final stroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.85
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final thinStroke = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.45
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    final solid = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.fill;

    switch (moduleId) {
      case 'pos_kasir':
        // Minimalist POS terminal with emerging receipt & keypad dots
        final receipt = RRect.fromRectAndRadius(
          const Rect.fromLTWH(7.2, 2.2, 9.6, 6.2),
          const Radius.circular(1.4),
        );
        canvas.drawRRect(receipt, fill);
        canvas.drawRRect(receipt, stroke);
        canvas.drawLine(const Offset(9.5, 4.6), const Offset(14.5, 4.6), thinStroke);

        final body = RRect.fromRectAndRadius(
          const Rect.fromLTWH(4.0, 8.4, 16.0, 12.6),
          const Radius.circular(2.6),
        );
        canvas.drawRRect(body, fill);
        canvas.drawRRect(body, stroke);

        final screen = RRect.fromRectAndRadius(
          const Rect.fromLTWH(6.5, 10.7, 11.0, 3.6),
          const Radius.circular(1.0),
        );
        canvas.drawRRect(screen, thinStroke);

        // Keypad micro dots
        for (final dx in [7.8, 12.0, 16.2]) {
          canvas.drawCircle(Offset(dx, 17.3), 1.0, solid);
        }

      case 'live_brew':
        // V60 dripper silhouette + coffee droplet + live broadcast arcs
        final cone = Path()
          ..moveTo(4.5, 7.2)
          ..lineTo(15.5, 7.2)
          ..lineTo(11.6, 15.2)
          ..lineTo(8.4, 15.2)
          ..close();
        canvas.drawPath(cone, fill);
        canvas.drawPath(cone, stroke);
        canvas.drawLine(const Offset(6.5, 15.2), const Offset(13.5, 15.2), stroke);

        // Coffee drop below dripper
        final drop = Path()
          ..moveTo(10.0, 17.0)
          ..quadraticBezierTo(12.2, 19.6, 10.0, 21.3)
          ..quadraticBezierTo(7.8, 19.6, 10.0, 17.0)
          ..close();
        canvas.drawPath(drop, solid);

        // Live broadcast waves
        canvas.drawArc(
          const Rect.fromLTWH(13.8, 3.8, 5.2, 5.2),
          -math.pi / 2.4,
          math.pi / 1.9,
          false,
          thinStroke,
        );
        canvas.drawArc(
          const Rect.fromLTWH(14.5, 2.0, 8.0, 8.0),
          -math.pi / 2.4,
          math.pi / 1.9,
          false,
          thinStroke,
        );

      case 'waiter_call':
        // Counter service bell dome + top plunger + sound ring waves
        final dome = Path()
          ..moveTo(4.2, 16.5)
          ..arcToPoint(
            const Offset(19.8, 16.5),
            radius: const Radius.circular(7.8),
            clockwise: true,
          )
          ..close();
        canvas.drawPath(dome, fill);
        canvas.drawPath(dome, stroke);

        // Base bar
        canvas.drawLine(const Offset(3.0, 19.4), const Offset(21.0, 19.4), stroke);
        // Plunger stem & cap
        canvas.drawLine(const Offset(12.0, 8.7), const Offset(12.0, 5.8), stroke);
        canvas.drawLine(const Offset(9.5, 5.8), const Offset(14.5, 5.8), stroke);

        // Ring waves on top left & top right
        canvas.drawArc(
          const Rect.fromLTWH(3.2, 3.6, 5.0, 5.0),
          math.pi * 0.85,
          math.pi * 0.55,
          false,
          thinStroke,
        );
        canvas.drawArc(
          const Rect.fromLTWH(15.8, 3.6, 5.0, 5.0),
          -math.pi * 0.40,
          math.pi * 0.55,
          false,
          thinStroke,
        );

      case 'radar_system':
        // Concentric radar rings + sweep wedge + location pin center
        canvas.drawCircle(const Offset(12, 12), 9.2, thinStroke);
        canvas.drawCircle(const Offset(12, 12), 5.6, fill);
        canvas.drawCircle(const Offset(12, 12), 5.6, stroke);

        // Sweep wedge
        final sweep = Path()
          ..moveTo(12, 12)
          ..lineTo(18.6, 5.4)
          ..arcToPoint(
            const Offset(21.2, 12.0),
            radius: const Radius.circular(9.2),
            clockwise: true,
          )
          ..close();
        canvas.drawPath(sweep, fill);
        canvas.drawLine(const Offset(12, 12), const Offset(18.6, 5.4), stroke);
        canvas.drawCircle(const Offset(12, 12), 1.9, solid);
        canvas.drawCircle(const Offset(16.8, 9.2), 1.2, solid);

      case 'finance_report':
        // 3 rising revenue bars + smooth upward profit trend arrow
        final b1 = RRect.fromRectAndRadius(
          const Rect.fromLTWH(3.4, 14.5, 4.0, 6.3),
          const Radius.circular(1.2),
        );
        final b2 = RRect.fromRectAndRadius(
          const Rect.fromLTWH(10.0, 11.2, 4.0, 9.6),
          const Radius.circular(1.2),
        );
        final b3 = RRect.fromRectAndRadius(
          const Rect.fromLTWH(16.6, 7.6, 4.0, 13.2),
          const Radius.circular(1.2),
        );
        canvas.drawRRect(b1, fill);
        canvas.drawRRect(b2, fill);
        canvas.drawRRect(b3, fill);
        canvas.drawRRect(b1, stroke);
        canvas.drawRRect(b2, stroke);
        canvas.drawRRect(b3, stroke);

        // Trend line & arrow tip
        final trend = Path()
          ..moveTo(4.0, 9.8)
          ..lineTo(10.2, 6.4)
          ..lineTo(14.0, 7.5)
          ..lineTo(20.2, 3.0);
        canvas.drawPath(trend, thinStroke);
        canvas.drawLine(const Offset(17.2, 3.0), const Offset(20.2, 3.0), thinStroke);
        canvas.drawLine(const Offset(20.2, 3.0), const Offset(20.2, 6.0), thinStroke);

      case 'stock_opname':
        // Precision cube box + check shield badge
        final box = RRect.fromRectAndRadius(
          const Rect.fromLTWH(3.4, 4.2, 14.2, 15.6),
          const Radius.circular(2.6),
        );
        canvas.drawRRect(box, fill);
        canvas.drawRRect(box, stroke);
        canvas.drawLine(const Offset(3.6, 8.8), const Offset(17.4, 8.8), stroke);
        canvas.drawLine(const Offset(8.5, 4.4), const Offset(8.5, 8.8), thinStroke);
        canvas.drawLine(const Offset(6.5, 13.0), const Offset(11.2, 13.0), thinStroke);

        // Verified check badge overlapping bottom-right
        canvas.drawCircle(const Offset(17.6, 17.4), 4.2, fill);
        canvas.drawCircle(const Offset(17.6, 17.4), 4.2, stroke);
        final chk = Path()
          ..moveTo(15.7, 17.5)
          ..lineTo(17.0, 18.8)
          ..lineTo(19.6, 16.0);
        canvas.drawPath(chk, thinStroke);

      case 'display_kiosk':
        // Countertop OLED Kiosk display screen + stand base + menu card tiles
        final screen = RRect.fromRectAndRadius(
          const Rect.fromLTWH(3.0, 4.0, 18.0, 12.2),
          const Radius.circular(2.6),
        );
        canvas.drawRRect(screen, fill);
        canvas.drawRRect(screen, stroke);

        // Mini menu tiles inside screen
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(5.4, 6.4, 5.6, 7.2),
            const Radius.circular(1.0),
          ),
          thinStroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(13.0, 6.4, 5.6, 3.0),
            const Radius.circular(0.8),
          ),
          thinStroke,
        );
        canvas.drawLine(const Offset(13.0, 11.4), const Offset(18.5, 11.4), thinStroke);
        canvas.drawLine(const Offset(13.0, 13.6), const Offset(16.8, 13.6), thinStroke);

        // Pedestal stand
        canvas.drawLine(const Offset(12.0, 16.2), const Offset(12.0, 20.0), stroke);
        canvas.drawLine(const Offset(7.5, 20.0), const Offset(16.5, 20.0), stroke);

      case 'table_qr_suite':
        // Table tent frame with 3-block QR pattern & base
        final card = RRect.fromRectAndRadius(
          const Rect.fromLTWH(4.6, 3.2, 14.8, 15.2),
          const Radius.circular(2.4),
        );
        canvas.drawRRect(card, fill);
        canvas.drawRRect(card, stroke);

        // 3 crisp QR finder squares + bottom-right data dot
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(7.2, 5.8, 3.8, 3.8),
            const Radius.circular(0.7),
          ),
          thinStroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(13.0, 5.8, 3.8, 3.8),
            const Radius.circular(0.7),
          ),
          thinStroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(7.2, 11.6, 3.8, 3.8),
            const Radius.circular(0.7),
          ),
          thinStroke,
        );
        canvas.drawCircle(const Offset(14.0, 12.6), 0.9, solid);
        canvas.drawCircle(const Offset(16.0, 14.6), 0.9, solid);
        canvas.drawLine(const Offset(6.5, 21.0), const Offset(17.5, 21.0), stroke);

      case 'seller_hub':
        // Boutique roastery storefront awning + bean bag emblem
        final awning = Path()
          ..moveTo(3.2, 8.6)
          ..lineTo(5.0, 4.0)
          ..lineTo(19.0, 4.0)
          ..lineTo(20.8, 8.6)
          ..close();
        canvas.drawPath(awning, fill);
        canvas.drawPath(awning, stroke);

        // Scallop dividers
        canvas.drawLine(const Offset(9.0, 4.2), const Offset(8.5, 8.5), thinStroke);
        canvas.drawLine(const Offset(15.0, 4.2), const Offset(15.5, 8.5), thinStroke);

        // Shop front box & coffee bag
        final shop = RRect.fromRectAndRadius(
          const Rect.fromLTWH(4.6, 8.6, 14.8, 11.4),
          const Radius.circular(2.0),
        );
        canvas.drawRRect(shop, stroke);
        final door = RRect.fromRectAndRadius(
          const Rect.fromLTWH(9.6, 12.6, 4.8, 7.4),
          const Radius.circular(1.2),
        );
        canvas.drawRRect(door, fill);
        canvas.drawRRect(door, thinStroke);

      case 'social_coffee':
        // Feed speech bubble + verified check badge
        final bubble = RRect.fromRectAndRadius(
          const Rect.fromLTWH(3.4, 4.2, 15.2, 12.0),
          const Radius.circular(3.8),
        );
        canvas.drawRRect(bubble, fill);
        canvas.drawRRect(bubble, stroke);
        canvas.drawLine(const Offset(6.8, 8.8), const Offset(13.2, 8.8), thinStroke);
        canvas.drawLine(const Offset(6.8, 12.2), const Offset(11.0, 12.2), thinStroke);

        final tail = Path()
          ..moveTo(6.2, 16.2)
          ..lineTo(5.2, 20.0)
          ..lineTo(10.0, 16.2)
          ..close();
        canvas.drawPath(tail, fill);
        canvas.drawPath(tail, stroke);

        canvas.drawCircle(const Offset(17.8, 17.0), 4.0, fill);
        canvas.drawCircle(const Offset(17.8, 17.0), 4.0, stroke);
        final sealChk = Path()
          ..moveTo(16.0, 17.1)
          ..lineTo(17.2, 18.3)
          ..lineTo(19.6, 15.8);
        canvas.drawPath(sealChk, thinStroke);

      case 'google_review':
        // Google Review: Star badge + QR code pattern + speech bubble
        // Star outline
        final starPath = Path()
          ..moveTo(12, 3.5)
          ..lineTo(14, 8.5)
          ..lineTo(19, 8.5)
          ..lineTo(15, 11.5)
          ..lineTo(16.5, 16.5)
          ..lineTo(12, 13.5)
          ..lineTo(7.5, 16.5)
          ..lineTo(9, 11.5)
          ..lineTo(5, 8.5)
          ..lineTo(10, 8.5)
          ..close();
        canvas.drawPath(starPath, fill);
        canvas.drawPath(starPath, stroke);

        // QR finder squares (mini)
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4.5, 3.5, 3.5, 3.5),
            const Radius.circular(0.6),
          ),
          thinStroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(16, 3.5, 3.5, 3.5),
            const Radius.circular(0.6),
          ),
          thinStroke,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4.5, 17, 3.5, 3.5),
            const Radius.circular(0.6),
          ),
          thinStroke,
        );

        // Google "G" hint at bottom
        canvas.drawArc(
          const Rect.fromLTWH(9, 17.5, 6, 6),
          -math.pi * 0.1,
          math.pi * 1.8,
          false,
          thinStroke,
        );
        canvas.drawLine(const Offset(12.5, 21.5), const Offset(15.5, 21.5), thinStroke);

      case 'settings_staff':
      default:
        // Precision precision gear ring + control sliders dot
        const center = Offset(12, 12);
        canvas.drawCircle(center, 6.2, fill);
        canvas.drawCircle(center, 6.2, stroke);
        canvas.drawCircle(center, 2.4, stroke);

        for (int i = 0; i < 8; i++) {
          final a = (i * math.pi) / 4;
          final p1 = Offset(12 + 6.4 * math.cos(a), 12 + 6.4 * math.sin(a));
          final p2 = Offset(12 + 9.2 * math.cos(a), 12 + 9.2 * math.sin(a));
          canvas.drawLine(p1, p2, stroke);
        }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BusinessModuleGlyphPainter oldDelegate) {
    return oldDelegate.moduleId != moduleId ||
        oldDelegate.strokeColor != strokeColor ||
        oldDelegate.fillColor != fillColor;
  }
}
