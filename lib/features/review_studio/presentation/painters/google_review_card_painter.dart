import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../domain/review_studio_models.dart';

/// Unified 60fps & 300 DPI custom vector painter for all 4 Google Review Card
/// & Sticker templates (`GOOGLE_QUAD_FRAME`, `MINIMALIST_NFC_CARD` Front/Back,
/// `ESPRESSO_LUXURY_DARK`, and `CAFE_TABLE_COMBO`).
class GoogleReviewCardPainter extends CustomPainter {
  final ReviewStudioCardConfig config;
  final ReviewCardSide side;

  const GoogleReviewCardPainter({
    required this.config,
    this.side = ReviewCardSide.front,
  });

  static const Color gBlue = Color(0xFF4285F4);
  static const Color gRed = Color(0xFFEA4335);
  static const Color gYellow = Color(0xFFFBBC05);
  static const Color gGreen = Color(0xFF34A853);
  static const Color starGold = Color(0xFFFBBC05);

  @override
  void paint(Canvas canvas, Size size) {
    switch (config.templateKind) {
      case ReviewCardTemplateKind.googleQuadFrame:
        _paintGoogleQuadFrame(canvas, size);
      case ReviewCardTemplateKind.minimalistNfcCard:
        if (side == ReviewCardSide.front) {
          _paintNfcFront(canvas, size);
        } else {
          _paintNfcBack(canvas, size);
        }
      case ReviewCardTemplateKind.espressoLuxuryDark:
        _paintEditorialTheme(
          canvas,
          size,
          bgColor: const Color(0xFF16120F),
          accentColor: config.accentColor,
          titleColor: config.accentColor,
          subtitleColor: Colors.white,
          ctaColor: config.accentColor,
          serialColor: Colors.white.withValues(alpha: 0.65),
          drawQrFrameBorder: false,
        );
      case ReviewCardTemplateKind.matchaEditorial:
        _paintEditorialTheme(
          canvas,
          size,
          bgColor: const Color(0xFFF1F7F2),
          accentColor: const Color(0xFF2D6A4F),
          titleColor: const Color(0xFF1B4332),
          subtitleColor: const Color(0xFF2D221B),
          ctaColor: const Color(0xFF2D6A4F),
          serialColor: const Color(0xFF52796F),
          drawQrFrameBorder: true,
        );
      case ReviewCardTemplateKind.royalNavyGold:
        _paintEditorialTheme(
          canvas,
          size,
          bgColor: const Color(0xFF0F172A),
          accentColor: const Color(0xFFF59E0B),
          titleColor: const Color(0xFFFBBF24),
          subtitleColor: const Color(0xFFF8FAFC),
          ctaColor: const Color(0xFFFBBF24),
          serialColor: const Color(0xFF94A3B8),
          drawQrFrameBorder: false,
        );
      case ReviewCardTemplateKind.terracottaRoastery:
        _paintEditorialTheme(
          canvas,
          size,
          bgColor: const Color(0xFFFCF3EC),
          accentColor: const Color(0xFFC2410C),
          titleColor: const Color(0xFF9A3412),
          subtitleColor: const Color(0xFF3E1F13),
          ctaColor: const Color(0xFFC2410C),
          serialColor: const Color(0xFF8C5A46),
          drawQrFrameBorder: true,
        );
      case ReviewCardTemplateKind.cafeTableCombo:
        _paintCafeTableCombo(canvas, size);
    }
  }

  void _paintGoogleQuadFrame(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final outerRect = Offset.zero & size;
    final outerRadius = Radius.circular(s * 0.08);
    final outerRRect = RRect.fromRectAndRadius(outerRect, outerRadius);

    // Base white sheet
    canvas.drawRect(outerRect, Paint()..color = Colors.white);

    // Quad-color outer frame bands clipped neatly inside outer radius
    canvas.save();
    canvas.clipRRect(outerRRect);
    final midX = size.width * 0.5;
    final midY = size.height * 0.52;
    canvas.drawRect(Rect.fromLTRB(0, 0, midX, midY), Paint()..color = gRed);
    canvas.drawRect(
        Rect.fromLTRB(midX, 0, size.width, midY), Paint()..color = gBlue);
    canvas.drawRect(
        Rect.fromLTRB(0, midY, midX, size.height), Paint()..color = gYellow);
    canvas.drawRect(Rect.fromLTRB(midX, midY, size.width, size.height),
        Paint()..color = gGreen);
    canvas.restore();

    // Inner clean white card surface leaving colored border perimeter
    final border = s * 0.055;
    final topPad = s * 0.085;
    final innerRect = Rect.fromLTRB(
      border,
      topPad,
      size.width - border,
      size.height - border,
    );
    final innerRRect =
        RRect.fromRectAndRadius(innerRect, Radius.circular(s * 0.06));
    canvas.drawRRect(innerRRect, Paint()..color = Colors.white);

    // Circular white badge at top with multicolor G mark
    final badgeR = s * 0.075;
    final badgeCenter = Offset(size.width * 0.5, topPad);
    canvas.drawCircle(badgeCenter, badgeR * 1.15, Paint()..color = Colors.white);
    canvas.drawCircle(
      badgeCenter,
      badgeR * 1.05,
      Paint()
        ..color = const Color(0xFFE8EAED)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008,
    );
    _drawGoogleGMark(canvas, badgeCenter, badgeR * 0.65);

    // Cafe Name Pill
    final pillW = innerRect.width * 0.80;
    final pillH = size.height * 0.07;
    final pillTop = topPad + badgeR * 1.18;
    final pillRect = Rect.fromCenter(
      center: Offset(size.width * 0.5, pillTop + pillH * 0.5),
      width: pillW,
      height: pillH,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pillRect, Radius.circular(pillH * 0.5)),
      Paint()..color = const Color(0xFFF6F2ED),
    );
    _drawCenteredText(
      canvas,
      config.cafeDisplayName,
      Offset(size.width * 0.5, pillRect.center.dy),
      maxWidth: pillW * 0.88,
      style: TextStyle(
        color: const Color(0xFF2D221B),
        fontSize: s * 0.046,
        fontWeight: FontWeight.w800,
      ),
    );

    // Headline + Bold "Google Review"
    final isEn = config.languageCode == 'en';
    final headline = config.headlineText.trim().isNotEmpty
        ? config.headlineText
        : (isEn ? 'Help Us With A' : 'Bantu Kami Dengan');
    _drawCenteredText(
      canvas,
      headline,
      Offset(size.width * 0.5, pillRect.bottom + size.height * 0.042),
      maxWidth: innerRect.width * 0.86,
      style: TextStyle(
        color: const Color(0xFF4E433C),
        fontSize: s * 0.044,
        fontWeight: FontWeight.w600,
      ),
    );
    _drawCenteredText(
      canvas,
      'Google Review',
      Offset(size.width * 0.5, pillRect.bottom + size.height * 0.10),
      maxWidth: innerRect.width * 0.88,
      style: TextStyle(
        color: const Color(0xFF1F1B18),
        fontSize: s * 0.088,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.4,
      ),
    );

    // 5 Gold Stars
    final starsY = pillRect.bottom + size.height * 0.165;
    _drawFiveStars(canvas, Offset(size.width * 0.5, starsY), s * 0.056);

    // Framed QR Zone (>= 4 module quiet zone)
    final qrBoxSize = (s * 0.44).clamp(20.0, innerRect.width * 0.72);
    final qrCenter = Offset(size.width * 0.5, starsY + size.height * 0.05 + qrBoxSize * 0.5);
    final qrFrame = Rect.fromCenter(
      center: qrCenter,
      width: qrBoxSize * 1.12,
      height: qrBoxSize * 1.12,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(qrFrame, Radius.circular(s * 0.04)),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(qrFrame, Radius.circular(s * 0.04)),
      Paint()
        ..color = const Color(0xFFDCD3C8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008,
    );
    _drawVectorQr(
      canvas,
      Rect.fromCenter(center: qrCenter, width: qrBoxSize, height: qrBoxSize),
      config.activeQrUrl,
      moduleColor: Colors.black,
    );

    // "SCAN QR" + instruction + Serial Number
    _drawCenteredText(
      canvas,
      config.ctaScanText.isEmpty ? 'SCAN QR' : config.ctaScanText,
      Offset(size.width * 0.5, qrFrame.bottom + size.height * 0.045),
      maxWidth: innerRect.width * 0.82,
      style: TextStyle(
        color: gBlue,
        fontSize: s * 0.052,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.1,
      ),
    );

    final bottomAnchor = innerRect.bottom - s * 0.045;
    if (config.showSerialNumber) {
      _drawCenteredText(
        canvas,
        config.serialNumber,
        Offset(size.width * 0.5, bottomAnchor),
        maxWidth: innerRect.width * 0.84,
        style: TextStyle(
          color: const Color(0xFF7B7068),
          fontSize: s * 0.032,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      );
    }
    _drawCenteredText(
      canvas,
      config.subtitleText,
      Offset(size.width * 0.5, qrFrame.bottom + size.height * 0.095),
      maxWidth: innerRect.width * 0.84,
      maxLines: 2,
      style: TextStyle(
        color: const Color(0xFF5D534C),
        fontSize: s * 0.032,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  void _paintNfcFront(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = Colors.white);

    // Subtle crisp border for PVC card preview
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(s * 0.025), Radius.circular(s * 0.07)),
      Paint()
        ..color = const Color(0xFFE5DDD3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.01,
    );

    if (config.showNfcBadge) {
      _drawNfcWaves(
        canvas,
        Offset(size.width - s * 0.14, s * 0.14),
        s * 0.085,
        const Color(0xFF332B25),
      );
    }

    _drawGoogleGMark(
      canvas,
      Offset(size.width * 0.5, size.height * 0.28),
      s * 0.16,
    );

    final isEn = config.languageCode == 'en';
    _drawCenteredText(
      canvas,
      isEn ? 'Review us on' : 'Ulas kami di',
      Offset(size.width * 0.5, size.height * 0.48),
      maxWidth: size.width * 0.84,
      style: TextStyle(
        color: const Color(0xFF3C4043),
        fontSize: s * 0.072,
        fontWeight: FontWeight.w700,
      ),
    );
    _drawCenteredText(
      canvas,
      'Google',
      Offset(size.width * 0.5, size.height * 0.58),
      maxWidth: size.width * 0.84,
      style: TextStyle(
        color: const Color(0xFF202124),
        fontSize: s * 0.13,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.6,
      ),
    );

    _drawFiveStars(canvas, Offset(size.width * 0.5, size.height * 0.72), s * 0.078);

    _drawCenteredText(
      canvas,
      config.cafeDisplayName,
      Offset(size.width * 0.5, size.height * 0.86),
      maxWidth: size.width * 0.82,
      style: TextStyle(
        color: const Color(0xFF6B4423),
        fontSize: s * 0.052,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  void _paintNfcBack(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = Colors.white);

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(s * 0.025), Radius.circular(s * 0.07)),
      Paint()
        ..color = const Color(0xFFE5DDD3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.01,
    );

    if (config.showNfcBadge) {
      _drawNfcWaves(
        canvas,
        Offset(size.width * 0.5, size.height * 0.13),
        s * 0.085,
        gBlue,
      );
    }

    final qrWidth = (s * 0.56).clamp(20.0, size.width * 0.72);
    final qrRect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.43),
      width: qrWidth,
      height: qrWidth,
    );
    _drawVectorQr(canvas, qrRect, config.activeQrUrl, moduleColor: Colors.black);
    _drawViewfinderBrackets(canvas, qrRect.inflate(s * 0.035), s * 0.06, gBlue);

    _drawFiveStars(canvas, Offset(size.width * 0.5, size.height * 0.71), s * 0.068);

    final isEn = config.languageCode == 'en';
    _drawCenteredText(
      canvas,
      isEn
          ? 'Tap NFC or Scan QR to review us'
          : 'Tempel NFC atau Scan QR untuk ulasan',
      Offset(size.width * 0.5, size.height * 0.81),
      maxWidth: size.width * 0.84,
      maxLines: 2,
      style: TextStyle(
        color: const Color(0xFF2D221B),
        fontSize: s * 0.048,
        fontWeight: FontWeight.w700,
      ),
    );

    _drawCenteredText(
      canvas,
      '${config.cafeDisplayName}${config.showSerialNumber ? ' • ${config.serialNumber}' : ''}',
      Offset(size.width * 0.5, size.height * 0.91),
      maxWidth: size.width * 0.84,
      style: TextStyle(
        color: const Color(0xFF7B7068),
        fontSize: s * 0.036,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  void _paintEditorialTheme(
    Canvas canvas,
    Size size, {
    required Color bgColor,
    required Color accentColor,
    required Color titleColor,
    required Color subtitleColor,
    required Color ctaColor,
    required Color serialColor,
    required bool drawQrFrameBorder,
  }) {
    final s = size.shortestSide;
    final rect = Offset.zero & size;

    canvas.drawRect(rect, Paint()..color = bgColor);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(s * 0.04), Radius.circular(s * 0.06)),
      Paint()
        ..color = accentColor.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.012,
    );

    _drawGoogleGMark(canvas, Offset(size.width * 0.5, size.height * 0.12), s * 0.075);

    _drawCenteredText(
      canvas,
      config.cafeDisplayName.toUpperCase(),
      Offset(size.width * 0.5, size.height * 0.21),
      maxWidth: size.width * 0.82,
      style: TextStyle(
        color: titleColor,
        fontSize: s * 0.056,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
      ),
    );
    _drawCenteredText(
      canvas,
      config.languageCode == 'en'
          ? 'Share Your Experience'
          : 'Bagikan Pengalaman Anda',
      Offset(size.width * 0.5, size.height * 0.275),
      maxWidth: size.width * 0.82,
      style: TextStyle(
        color: subtitleColor,
        fontSize: s * 0.052,
        fontWeight: FontWeight.w700,
      ),
    );

    _drawFiveStars(canvas, Offset(size.width * 0.5, size.height * 0.345), s * 0.055);

    // Pure white quiet-zone container so dark standee scans in 0.2s in dim lighting
    final qrBox = (s * 0.44).clamp(20.0, size.width * 0.70);
    final whiteWrap = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.58),
      width: qrBox * 1.18,
      height: qrBox * 1.18,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(whiteWrap, Radius.circular(s * 0.045)),
      Paint()..color = Colors.white,
    );
    if (drawQrFrameBorder) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(whiteWrap, Radius.circular(s * 0.045)),
        Paint()
          ..color = accentColor.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.008,
      );
    }
    _drawVectorQr(
      canvas,
      Rect.fromCenter(center: whiteWrap.center, width: qrBox, height: qrBox),
      config.activeQrUrl,
      moduleColor: const Color(0xFF16120F),
    );

    _drawCenteredText(
      canvas,
      config.ctaScanText.isEmpty ? 'SCAN GOOGLE REVIEW' : config.ctaScanText,
      Offset(size.width * 0.5, whiteWrap.bottom + size.height * 0.055),
      maxWidth: size.width * 0.82,
      style: TextStyle(
        color: ctaColor,
        fontSize: s * 0.046,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    );
    if (config.showSerialNumber) {
      _drawCenteredText(
        canvas,
        config.serialNumber,
        Offset(size.width * 0.5, size.height * 0.90),
        maxWidth: size.width * 0.80,
        style: TextStyle(
          color: serialColor,
          fontSize: s * 0.032,
          fontWeight: FontWeight.w500,
        ),
      );
    }
  }

  void _paintCafeTableCombo(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFFFAF6F0));

    // Top Espresso Accent Header
    final headerRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.17);
    canvas.drawRect(headerRect, Paint()..color = const Color(0xFF4A2E1B));
    _drawCenteredText(
      canvas,
      config.cafeDisplayName,
      headerRect.center,
      maxWidth: size.width * 0.86,
      style: TextStyle(
        color: Colors.white,
        fontSize: s * 0.062,
        fontWeight: FontWeight.w800,
      ),
    );

    _drawCenteredText(
      canvas,
      config.languageCode == 'en' ? 'Rate Us On Google' : 'Beri Bintang 5 di Google',
      Offset(size.width * 0.5, size.height * 0.23),
      maxWidth: size.width * 0.86,
      style: TextStyle(
        color: const Color(0xFF2D221B),
        fontSize: s * 0.052,
        fontWeight: FontWeight.w800,
      ),
    );
    _drawFiveStars(canvas, Offset(size.width * 0.5, size.height * 0.295), s * 0.052);

    final qrSize = (s * 0.42).clamp(20.0, size.width * 0.68);
    final qrWrap = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.51),
      width: qrSize * 1.14,
      height: qrSize * 1.14,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(qrWrap, Radius.circular(s * 0.04)),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(qrWrap, Radius.circular(s * 0.04)),
      Paint()
        ..color = const Color(0xFFE0D5C8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008,
    );
    _drawVectorQr(
      canvas,
      Rect.fromCenter(center: qrWrap.center, width: qrSize, height: qrSize),
      config.activeQrUrl,
      moduleColor: Colors.black,
    );

    // Bottom Table Wi-Fi & Instagram Panel
    final infoBox = Rect.fromLTRB(
      s * 0.07,
      size.height * 0.74,
      size.width - s * 0.07,
      size.height * 0.93,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(infoBox, Radius.circular(s * 0.04)),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(infoBox, Radius.circular(s * 0.04)),
      Paint()
        ..color = const Color(0xFFE0D5C8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.007,
    );

    final wifiLine = config.wifiSsid.trim().isNotEmpty
        ? 'Wi-Fi: ${config.wifiSsid.trim()}  •  Pass: ${config.wifiPassword.trim().isEmpty ? 'Tanya Barista' : config.wifiPassword.trim()}'
        : 'Free Wi-Fi Ready at Table';
    _drawCenteredText(
      canvas,
      wifiLine,
      Offset(size.width * 0.5, infoBox.top + infoBox.height * 0.34),
      maxWidth: infoBox.width * 0.90,
      style: TextStyle(
        color: const Color(0xFF4A2E1B),
        fontSize: s * 0.036,
        fontWeight: FontWeight.w700,
      ),
    );
    _drawCenteredText(
      canvas,
      'IG: ${config.instagramHandle.isEmpty ? '@coffeelabs.id' : config.instagramHandle}',
      Offset(size.width * 0.5, infoBox.top + infoBox.height * 0.70),
      maxWidth: infoBox.width * 0.88,
      style: TextStyle(
        color: const Color(0xFF7B7068),
        fontSize: s * 0.033,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  void _drawVectorQr(
    Canvas canvas,
    Rect targetRect,
    String data, {
    required Color moduleColor,
  }) {
    final safeData = data.trim().isEmpty
        ? 'https://search.google.com/local/writereview?placeid=ChIJN1t_tDeuEmsRUsoyG83frY4'
        : data.trim();
    final qrCode = QrCode.fromData(
      data: safeData,
      errorCorrectLevel: QrErrorCorrectLevel.H,
    );
    final qrImage = QrImage(qrCode);
    final count = qrImage.moduleCount;
    const quietModules = 4;
    final totalModules = count + (quietModules * 2);
    final modSize = targetRect.width / totalModules;

    canvas.drawRect(targetRect, Paint()..color = Colors.white);
    final paint = Paint()
      ..color = moduleColor
      ..style = PaintingStyle.fill;

    for (var y = 0; y < count; y++) {
      for (var x = 0; x < count; x++) {
        if (qrImage.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH(
              targetRect.left + (x + quietModules) * modSize,
              targetRect.top + (y + quietModules) * modSize,
              modSize + 0.15,
              modSize + 0.15,
            ),
            paint,
          );
        }
      }
    }
  }

  void _drawGoogleGMark(Canvas canvas, Offset center, double radius) {
    final strokeW = radius * 0.42;
    final arcRect = Rect.fromCircle(center: center, radius: radius * 0.78);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.butt;

    paint.color = gRed;
    canvas.drawArc(arcRect, -2.35, 1.5, false, paint);
    paint.color = gYellow;
    canvas.drawArc(arcRect, 2.35, 1.58, false, paint);
    paint.color = gGreen;
    canvas.drawArc(arcRect, 0.75, 1.6, false, paint);
    paint.color = gBlue;
    canvas.drawArc(arcRect, -0.05, 0.85, false, paint);

    // Horizontal crossbar of G
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + radius * 0.96, center.dy),
      Paint()
        ..color = gBlue
        ..strokeWidth = strokeW * 0.85
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawFiveStars(Canvas canvas, Offset center, double spacing) {
    final starRadius = spacing * 0.40;
    for (var i = 0; i < 5; i++) {
      final dx = (i - 2) * spacing;
      _drawStar(canvas, Offset(center.dx + dx, center.dy), starRadius);
    }
  }

  void _drawStar(Canvas canvas, Offset c, double r) {
    final path = ui.Path();
    final inner = r * 0.44;
    for (var i = 0; i < 10; i++) {
      final rad = (i * 36.0 - 90.0) * 3.14159265 / 180.0;
      final dist = i.isEven ? r : inner;
      final x = c.dx + dist * _cos(rad);
      final y = c.dy + dist * _sin(rad);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = starGold);
  }

  void _drawNfcWaves(Canvas canvas, Offset center, double r, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.14
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(center.dx - r * 0.35, center.dy), r * 0.12,
        Paint()..color = color);
    for (final scale in [0.45, 0.72, 1.0]) {
      canvas.drawArc(
        Rect.fromCircle(
            center: Offset(center.dx - r * 0.35, center.dy), radius: r * scale),
        -0.75,
        1.5,
        false,
        p,
      );
    }
  }

  void _drawViewfinderBrackets(
    Canvas canvas,
    Rect rect,
    double len,
    Color color,
  ) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = len * 0.24
      ..strokeCap = StrokeCap.round;

    // Top-left
    canvas.drawLine(rect.topLeft, Offset(rect.left + len, rect.top), p);
    canvas.drawLine(rect.topLeft, Offset(rect.left, rect.top + len), p);
    // Top-right
    canvas.drawLine(rect.topRight, Offset(rect.right - len, rect.top), p);
    canvas.drawLine(rect.topRight, Offset(rect.right, rect.top + len), p);
    // Bottom-left
    canvas.drawLine(rect.bottomLeft, Offset(rect.left + len, rect.bottom), p);
    canvas.drawLine(rect.bottomLeft, Offset(rect.left, rect.bottom - len), p);
    // Bottom-right
    canvas.drawLine(rect.bottomRight, Offset(rect.right - len, rect.bottom), p);
    canvas.drawLine(rect.bottomRight, Offset(rect.right, rect.bottom - len), p);
  }

  void _drawCenteredText(
    Canvas canvas,
    String text,
    Offset center, {
    required double maxWidth,
    required TextStyle style,
    int maxLines = 1,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: '...',
    )..layout(maxWidth: maxWidth);
    tp.paint(
      canvas,
      Offset(center.dx - tp.width * 0.5, center.dy - tp.height * 0.5),
    );
  }

  double _cos(double rad) {
    // Taylor-free standard dart math
    return ui.Offset.fromDirection(rad, 1.0).dx;
  }

  double _sin(double rad) {
    return ui.Offset.fromDirection(rad, 1.0).dy;
  }

  @override
  bool shouldRepaint(covariant GoogleReviewCardPainter oldDelegate) {
    return oldDelegate.config != config || oldDelegate.side != side;
  }
}
