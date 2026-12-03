import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../domain/print_imposition_math.dart';
import '../../domain/review_studio_models.dart';

/// Vector Print-Ready PDF engine supporting exact physical millimeter sizing
/// (optional 3mm Bleed & 0.25pt corner Crop Marks + 2-sided NFC CR80) AND
/// automated 2D multi-sticker A4 / A3+ imposition packing.
class ReviewCardPdfExporter {
  ReviewCardPdfExporter._();

  static final PdfColor _gBlue = PdfColor.fromHex('#4285F4');
  static final PdfColor _gRed = PdfColor.fromHex('#EA4335');
  static final PdfColor _gYellow = PdfColor.fromHex('#FBBC05');
  static final PdfColor _gGreen = PdfColor.fromHex('#34A853');
  static final PdfColor _darkRoast = PdfColor.fromHex('#16120F');
  static final PdfColor _espresso = PdfColor.fromHex('#4A2E1B');
  static final PdfColor _creamBg = PdfColor.fromHex('#FAF6F0');
  static final PdfColor _cutGuideGrey = PdfColor.fromHex('#B0A79F');

  static Future<Uint8List> buildSingleExactSizePdf(
    ReviewStudioCardConfig config, {
    bool includeBleedAndCropMarks = true,
    bool includeBackSideIfNfc = true,
  }) async {
    final doc = pw.Document(
      title: 'Google Review QR - ${config.cafeDisplayName}',
      creator: 'Coffee Labs Review Studio',
    );

    final trimW = PrintImpositionMath.mmToPdfPoints(config.widthMm);
    final trimH = PrintImpositionMath.mmToPdfPoints(config.heightMm);
    final bleedPt = includeBleedAndCropMarks
        ? PrintImpositionMath.mmToPdfPoints(PrintImpositionMath.defaultBleedMm)
        : 0.0;
    final cropMarginPt = includeBleedAndCropMarks
        ? PrintImpositionMath.mmToPdfPoints(
            PrintImpositionMath.defaultCropMarginMm,
          )
        : 0.0;

    final pageW = trimW + (cropMarginPt * 2);
    final pageH = trimH + (cropMarginPt * 2);
    final format = PdfPageFormat(pageW, pageH, marginAll: 0);

    final sides = <ReviewCardSide>[
      ReviewCardSide.front,
      if (includeBackSideIfNfc &&
          config.templateKind == ReviewCardTemplateKind.minimalistNfcCard)
        ReviewCardSide.back,
    ];

    for (final side in sides) {
      doc.addPage(
        pw.Page(
          pageFormat: format,
          build: (_) {
            final artW = trimW + (bleedPt * 2);
            final artH = trimH + (bleedPt * 2);
            final card = _buildVectorCard(
              config,
              widthPt: trimW,
              heightPt: trimH,
              bleedExtendPt: bleedPt,
              side: side,
            );

            if (!includeBleedAndCropMarks) {
              return card;
            }

            return pw.Stack(
              children: [
                pw.Positioned(
                  left: cropMarginPt - bleedPt,
                  top: cropMarginPt - bleedPt,
                  child: pw.SizedBox(width: artW, height: artH, child: card),
                ),
                pw.CustomPaint(
                  size: PdfPoint(pageW, pageH),
                  painter: (canvas, size) {
                    _paintTrimMarks(
                      canvas,
                      left: cropMarginPt,
                      bottom: cropMarginPt,
                      trimW: trimW,
                      trimH: trimH,
                    );
                  },
                ),
              ],
            );
          },
        ),
      );
    }

    return doc.save();
  }

  static Future<Uint8List> buildAutoImpositionSheetPdf(
    ReviewStudioCardConfig config, {
    required SheetPaperFormat paper,
    ReviewCardSide side = ReviewCardSide.front,
  }) async {
    final doc = pw.Document(
      title: 'Sheet ${paper.id} - Google Review QR - ${config.cafeDisplayName}',
      creator: 'Coffee Labs Auto-Imposition Engine',
    );

    final plan = PrintImpositionMath.computeAutoImposition(
      itemWidthMm: config.widthMm,
      itemHeightMm: config.heightMm,
      sheetWidthMm: paper.widthMm,
      sheetHeightMm: paper.heightMm,
    );

    final pageW = PrintImpositionMath.mmToPdfPoints(paper.widthMm);
    final pageH = PrintImpositionMath.mmToPdfPoints(paper.heightMm);
    final itemW = PrintImpositionMath.mmToPdfPoints(config.widthMm);
    final itemH = PrintImpositionMath.mmToPdfPoints(config.heightMm);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(pageW, pageH, marginAll: 0),
        build: (_) {
          if (plan.totalCount == 0) {
            return pw.Center(
              child: pw.Text(
                'Ukuran melebihi kertas ${paper.label}. Gunakan mode Ukuran Tunggal.',
                style: pw.TextStyle(fontSize: 11, color: _espresso),
              ),
            );
          }

          final positionedCards = <pw.Widget>[];
          for (var r = 0; r < plan.rows; r++) {
            for (var c = 0; c < plan.columns; c++) {
              final xMm = plan.startXMm + c * (plan.cellWidthMm + plan.gutterMm);
              final yMm = plan.startYMm + r * (plan.cellHeightMm + plan.gutterMm);
              final leftPt = PrintImpositionMath.mmToPdfPoints(xMm);
              final topPt = PrintImpositionMath.mmToPdfPoints(yMm);
              final cellW = PrintImpositionMath.mmToPdfPoints(plan.cellWidthMm);
              final cellH = PrintImpositionMath.mmToPdfPoints(plan.cellHeightMm);

              final cardWidget = pw.Container(
                width: itemW,
                height: itemH,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(
                    color: _cutGuideGrey,
                    width: 0.35,
                    style: pw.BorderStyle.dashed,
                  ),
                ),
                child: _buildVectorCard(
                  config,
                  widthPt: itemW,
                  heightPt: itemH,
                  bleedExtendPt: 0,
                  side: side,
                ),
              );

              positionedCards.add(
                pw.Positioned(
                  left: leftPt,
                  top: topPt,
                  child: pw.SizedBox(
                    width: cellW,
                    height: cellH,
                    child: plan.rotated
                        ? pw.Transform.rotateBox(
                            angle: 1.5707963,
                            child: cardWidget,
                          )
                        : cardWidget,
                  ),
                ),
              );
            }
          }

          return pw.Stack(children: positionedCards);
        },
      ),
    );

    return doc.save();
  }

  static Future<void> printDirectPdf(Uint8List pdfBytes, String jobName) async {
    await Printing.layoutPdf(
      name: jobName,
      onLayout: (_) async => pdfBytes,
    );
  }

  static Future<void> sharePdfFile(Uint8List pdfBytes, String filename) async {
    await Printing.sharePdf(bytes: pdfBytes, filename: filename);
  }

  static void _paintTrimMarks(
    PdfGraphics canvas, {
    required double left,
    required double bottom,
    required double trimW,
    required double trimH,
  }) {
    const len = 10.0;
    const gap = 2.5;
    final right = left + trimW;
    final top = bottom + trimH;

    canvas
      ..setColor(PdfColors.black)
      ..setLineWidth(0.25);

    // Bottom-left
    canvas.drawLine(left - gap - len, bottom, left - gap, bottom);
    canvas.drawLine(left, bottom - gap - len, left, bottom - gap);
    // Bottom-right
    canvas.drawLine(right + gap, bottom, right + gap + len, bottom);
    canvas.drawLine(right, bottom - gap - len, right, bottom - gap);
    // Top-left
    canvas.drawLine(left - gap - len, top, left - gap, top);
    canvas.drawLine(left, top + gap, left, top + gap + len);
    // Top-right
    canvas.drawLine(right + gap, top, right + gap + len, top);
    canvas.drawLine(right, top + gap, right, top + gap + len);
    canvas.strokePath();
  }

  static pw.Widget _buildVectorCard(
    ReviewStudioCardConfig config, {
    required double widthPt,
    required double heightPt,
    required double bleedExtendPt,
    required ReviewCardSide side,
  }) {
    final s = widthPt < heightPt ? widthPt : heightPt;
    final qrData = config.activeQrUrl.isEmpty
        ? 'https://search.google.com/local/writereview?placeid=ChIJN1t_tDeuEmsRUsoyG83frY4'
        : config.activeQrUrl;
    final tpl = config.templateKind;
    final isDark = tpl == ReviewCardTemplateKind.espressoLuxuryDark ||
        tpl == ReviewCardTemplateKind.royalNavyGold;
    final bgColor = switch (tpl) {
      ReviewCardTemplateKind.espressoLuxuryDark => _darkRoast,
      ReviewCardTemplateKind.royalNavyGold => PdfColor.fromHex('#0F172A'),
      ReviewCardTemplateKind.matchaEditorial => PdfColor.fromHex('#F1F7F2'),
      ReviewCardTemplateKind.terracottaRoastery => PdfColor.fromHex('#FCF3EC'),
      ReviewCardTemplateKind.cafeTableCombo => _creamBg,
      _ => PdfColors.white,
    };

    final borderColor = switch (tpl) {
      ReviewCardTemplateKind.googleQuadFrame => _gBlue,
      ReviewCardTemplateKind.espressoLuxuryDark => PdfColor.fromHex(config.accentHex),
      ReviewCardTemplateKind.royalNavyGold => PdfColor.fromHex('#F59E0B'),
      ReviewCardTemplateKind.matchaEditorial => PdfColor.fromHex('#2D6A4F'),
      ReviewCardTemplateKind.terracottaRoastery => PdfColor.fromHex('#C2410C'),
      _ => PdfColor.fromHex('#E0D6CA'),
    };

    final qrSize = s * 0.44;
    final isNfcFront =
        config.templateKind == ReviewCardTemplateKind.minimalistNfcCard &&
            side == ReviewCardSide.front;

    return pw.Container(
      color: bgColor,
      padding: pw.EdgeInsets.all(bleedExtendPt + (s * 0.06)),
      child: pw.Container(
        decoration: pw.BoxDecoration(
          color: bgColor,
          borderRadius: pw.BorderRadius.circular(s * 0.05),
          border: pw.Border.all(
            color: borderColor,
            width: config.templateKind == ReviewCardTemplateKind.googleQuadFrame
                ? s * 0.045
                : s * 0.012,
          ),
        ),
        padding: pw.EdgeInsets.symmetric(
          horizontal: s * 0.05,
          vertical: s * 0.045,
        ),
        child: isNfcFront
            ? _buildNfcFrontVector(config, s, isDark)
            : _buildQrLayoutVector(
                config,
                s: s,
                qrData: qrData,
                qrSize: qrSize,
                isDark: isDark,
              ),
      ),
    );
  }

  static pw.Widget _buildNfcFrontVector(
    ReviewStudioCardConfig config,
    double s,
    bool isDark,
  ) {
    final isEn = config.languageCode == 'en';
    return pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        _buildFourColorBar(s * 0.45, s * 0.025),
        pw.SizedBox(height: s * 0.10),
        pw.Container(
          width: s * 0.24,
          height: s * 0.24,
          decoration: pw.BoxDecoration(
            shape: pw.BoxShape.circle,
            border: pw.Border.all(color: _gBlue, width: s * 0.03),
          ),
          alignment: pw.Alignment.center,
          child: pw.Text(
            'G',
            style: pw.TextStyle(
              fontSize: s * 0.14,
              fontWeight: pw.FontWeight.bold,
              color: _gBlue,
            ),
          ),
        ),
        pw.SizedBox(height: s * 0.08),
        pw.Text(
          isEn ? 'Review us on' : 'Ulas kami di',
          style: pw.TextStyle(
            fontSize: s * 0.068,
            color: PdfColors.grey800,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.Text(
          'Google',
          style: pw.TextStyle(
            fontSize: s * 0.125,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.black,
          ),
        ),
        pw.SizedBox(height: s * 0.05),
        _buildStarsRow(s * 0.065),
        pw.SizedBox(height: s * 0.08),
        pw.Text(
          config.cafeDisplayName,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: s * 0.052,
            fontWeight: pw.FontWeight.bold,
            color: _espresso,
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildQrLayoutVector(
    ReviewStudioCardConfig config, {
    required double s,
    required String qrData,
    required double qrSize,
    required bool isDark,
  }) {
    final textPrimary = isDark ? PdfColors.white : PdfColors.black;
    final textSecondary =
        isDark ? PdfColor.fromHex('#D4A373') : PdfColors.grey700;

    return pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        _buildFourColorBar(s * 0.72, s * 0.02),
        pw.Text(
          config.cafeDisplayName,
          textAlign: pw.TextAlign.center,
          maxLines: 1,
          style: pw.TextStyle(
            fontSize: s * 0.055,
            fontWeight: pw.FontWeight.bold,
            color: textSecondary,
          ),
        ),
        pw.Text(
          config.languageCode == 'en'
              ? 'Google Review'
              : 'Google Review',
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: s * 0.085,
            fontWeight: pw.FontWeight.bold,
            color: textPrimary,
          ),
        ),
        _buildStarsRow(s * 0.052),
        pw.Container(
          padding: pw.EdgeInsets.all(s * 0.032),
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            borderRadius: pw.BorderRadius.circular(s * 0.03),
          ),
          child: pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(
              errorCorrectLevel: pw.BarcodeQRCorrectionLevel.high,
            ),
            data: qrData,
            width: qrSize,
            height: qrSize,
            color: PdfColors.black,
            backgroundColor: PdfColors.white,
          ),
        ),
        pw.Text(
          config.ctaScanText.isEmpty ? 'SCAN QR' : config.ctaScanText,
          style: pw.TextStyle(
            fontSize: s * 0.05,
            fontWeight: pw.FontWeight.bold,
            color: isDark ? PdfColor.fromHex(config.accentHex) : _gBlue,
          ),
        ),
        if (config.templateKind == ReviewCardTemplateKind.cafeTableCombo &&
            config.wifiSsid.trim().isNotEmpty)
          pw.Text(
            'Wi-Fi: ${config.wifiSsid.trim()} • Pass: ${config.wifiPassword.trim().isEmpty ? 'Tanya Barista' : config.wifiPassword.trim()}',
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: s * 0.034,
              color: _espresso,
              fontWeight: pw.FontWeight.bold,
            ),
          )
        else if (config.showSerialNumber)
          pw.Text(
            config.serialNumber,
            style: pw.TextStyle(
              fontSize: s * 0.032,
              color: textSecondary,
            ),
          ),
      ],
    );
  }

  static pw.Widget _buildFourColorBar(double width, double height) {
    final segW = width / 4;
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.Container(width: segW, height: height, color: _gBlue),
        pw.Container(width: segW, height: height, color: _gRed),
        pw.Container(width: segW, height: height, color: _gYellow),
        pw.Container(width: segW, height: height, color: _gGreen),
      ],
    );
  }

  static pw.Widget _buildStarsRow(double size) {
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          pw.Padding(
            padding: pw.EdgeInsets.symmetric(horizontal: size * 0.10),
            child: pw.CustomPaint(
              size: PdfPoint(size, size),
              painter: (canvas, _) {
                final cx = size * 0.5;
                final cy = size * 0.5;
                final outer = size * 0.48;
                final inner = size * 0.21;
                canvas.setColor(_gYellow);
                for (var k = 0; k < 10; k++) {
                  final rad = (k * 36.0 - 90.0) * math.pi / 180.0;
                  final dist = k.isEven ? outer : inner;
                  final px = cx + dist * math.cos(rad);
                  final py = cy - dist * math.sin(rad);
                  if (k == 0) {
                    canvas.moveTo(px, py);
                  } else {
                    canvas.lineTo(px, py);
                  }
                }
                canvas
                  ..closePath()
                  ..fillPath();
              },
            ),
          ),
      ],
    );
  }
}
