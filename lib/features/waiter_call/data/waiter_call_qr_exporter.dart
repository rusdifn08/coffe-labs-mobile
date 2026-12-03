import 'dart:math' as math;
import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/qr_export/unified_qr_export_service.dart';
import '../../../core/qr_export/unified_qr_print_models.dart';
import '../domain/waiter_call_models.dart';

class WaiterCallStickerWidget extends StatelessWidget {
  final String cafeName;
  final String seatLabel;
  final String zoneArea;
  final String callUrl;
  final WaiterStickerTemplate template;
  final Color? customBgColor;
  final Color? customAccentColor;
  final Color? customFgColor;
  final IconData headerIcon;
  final String headlineText;
  final String subtitleText;
  final bool showZoneBadge;
  final bool roundedQrModules;
  final double cardRadius;
  final bool showAccentFrame;
  final double widthMm;
  final double heightMm;

  const WaiterCallStickerWidget({
    super.key,
    required this.cafeName,
    required this.seatLabel,
    required this.zoneArea,
    required this.callUrl,
    required this.template,
    this.customBgColor,
    this.customAccentColor,
    this.customFgColor,
    this.headerIcon = Icons.notifications_active_rounded,
    this.headlineText = 'BUTUH WAITERS?',
    this.subtitleText = 'Scan QR untuk panggil barista / pelayan',
    this.showZoneBadge = true,
    this.roundedQrModules = false,
    this.cardRadius = 20,
    this.showAccentFrame = false,
    this.widthMm = 105.0,
    this.heightMm = 148.0,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = customBgColor ?? template.bgColor;
    final accentColor = customAccentColor ?? template.accentColor;
    final fgColor = customFgColor ?? template.fgColor;
    final badgeTextColor = accentColor.computeLuminance() > 0.55
        ? const Color(0xFF16120F)
        : Colors.white;
    final ratio = math.max(35.0, widthMm) / math.max(35.0, heightMm);
    final isLandscape = widthMm > heightMm * 1.12;
    final isSquare = (widthMm - heightMm).abs() / math.max(widthMm, heightMm) < 0.1;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: isLandscape ? 360.0 : 280.0,
      ),
      child: AspectRatio(
        aspectRatio: ratio,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cardW = constraints.maxWidth;
            final cardH = constraints.maxHeight;
            final unit = math.min(cardW, cardH);
            final pad = (unit * 0.072).clamp(10.0, 22.0);
            final radiusScale = (unit / 240.0).clamp(0.55, 1.35);
            final resolvedRadius = cardRadius * radiusScale;
            final seatBadgeText = showZoneBadge && zoneArea.trim().isNotEmpty
                ? '${seatLabel.toUpperCase()} • ${zoneArea.toUpperCase()}'
                : seatLabel.toUpperCase();

            Widget brandPill({double fontSize = 9.5}) {
              return Container(
                padding: EdgeInsets.symmetric(
                  horizontal: pad * 0.65,
                  vertical: pad * 0.25,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(headerIcon, size: fontSize + 2.5, color: accentColor),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        cafeName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: fontSize,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            Widget seatBadge({double fontSize = 10.5}) {
              return Container(
                padding: EdgeInsets.symmetric(
                  horizontal: pad * 0.85,
                  vertical: pad * 0.36,
                ),
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(8 * radiusScale),
                ),
                child: Text(
                  seatBadgeText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    color: badgeTextColor,
                  ),
                ),
              );
            }

            Widget qrBox(double qrSize) {
              final safeQr = qrSize.clamp(36.0, 220.0);
              return Container(
                padding: EdgeInsets.all((safeQr * 0.06).clamp(3.0, 10.0)),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12 * radiusScale),
                  border: showAccentFrame
                      ? Border.all(
                          color: accentColor.withValues(alpha: 0.4),
                          width: 1.2,
                        )
                      : null,
                ),
                child: QrImageView(
                  data: callUrl,
                  version: QrVersions.auto,
                  size: safeQr,
                  gapless: false,
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                  eyeStyle: QrEyeStyle(
                    eyeShape: roundedQrModules
                        ? QrEyeShape.circle
                        : QrEyeShape.square,
                    color: const Color(0xFF16120F),
                  ),
                  dataModuleStyle: QrDataModuleStyle(
                    dataModuleShape: roundedQrModules
                        ? QrDataModuleShape.circle
                        : QrDataModuleShape.square,
                    color: const Color(0xFF16120F),
                  ),
                ),
              );
            }

            Widget adaptiveQrArea({double maxTarget = 165.0}) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: pad * 0.28),
                  child: LayoutBuilder(
                    builder: (_, box) {
                      final side = math.min(
                        maxTarget,
                        math.max(36.0, math.min(box.maxWidth, box.maxHeight) - pad * 0.75),
                      );
                      return Center(child: qrBox(side));
                    },
                  ),
                ),
              );
            }

            return Container(
              padding: EdgeInsets.all(pad),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(resolvedRadius),
                border: Border.all(
                  color: accentColor.withValues(
                    alpha: showAccentFrame ? 0.85 : 0.45,
                  ),
                  width: showAccentFrame ? 2.2 : 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: isLandscape
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 11,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              brandPill(
                                fontSize: (unit * 0.052).clamp(8.0, 11.0),
                              ),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      headlineText,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: (unit * 0.092).clamp(11.5, 18.0),
                                        fontWeight: FontWeight.w900,
                                        height: 1.08,
                                        color: fgColor,
                                      ),
                                    ),
                                    SizedBox(height: pad * 0.16),
                                    Text(
                                      subtitleText,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: (unit * 0.052).clamp(8.0, 11.5),
                                        fontWeight: FontWeight.w600,
                                        color: fgColor.withValues(alpha: 0.78),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  seatBadge(
                                    fontSize: (unit * 0.054).clamp(8.5, 11.5),
                                  ),
                                  SizedBox(height: pad * 0.2),
                                  Text(
                                    'Coffee Labs Instant Concierge',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: (unit * 0.042).clamp(7.5, 9.5),
                                      fontWeight: FontWeight.w600,
                                      color: fgColor.withValues(alpha: 0.55),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: pad * 0.65),
                        Center(
                          child: LayoutBuilder(
                            builder: (_, _) => qrBox(
                              (unit * 0.60).clamp(64.0, 160.0),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            brandPill(
                              fontSize: (unit * 0.043).clamp(7.5, 10.5),
                            ),
                            SizedBox(height: pad * 0.3),
                            Text(
                              headlineText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: (unit * 0.07).clamp(11.0, 17.5),
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.3,
                                color: fgColor,
                              ),
                            ),
                            if (!isSquare) ...[
                              SizedBox(height: pad * 0.12),
                              Text(
                                subtitleText,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: (unit * 0.042).clamp(8.0, 10.5),
                                  fontWeight: FontWeight.w600,
                                  color: fgColor.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ],
                        ),
                        adaptiveQrArea(maxTarget: 160.0),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            seatBadge(
                              fontSize: (unit * 0.045).clamp(8.5, 11.5),
                            ),
                            SizedBox(height: pad * 0.18),
                            Text(
                              'Coffee Labs Instant Concierge',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: (unit * 0.035).clamp(7.0, 9.0),
                                fontWeight: FontWeight.w600,
                                color: fgColor.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }
}

class WaiterCallQrExporter {
  WaiterCallQrExporter._();

  static Future<String> saveStickerPngFromKey(
    GlobalKey repaintKey,
    String seatSlug, {
    UnifiedQrPrintConfig printConfig = const UnifiedQrPrintConfig(),
  }) async {
    final capture = await UnifiedQrExportService.captureExact300DpiPngFromKey(
      repaintKey,
      config: printConfig,
    );
    if (capture == null) {
      throw StateError('Pratinjau stiker belum siap.');
    }
    final safeSlug = seatSlug.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
    final saved = await UnifiedQrExportService.savePngBytes(
      bytes: capture.bytes,
      pixelWidth: capture.pixelWidth,
      pixelHeight: capture.pixelHeight,
      fileName: 'CoffeeLabs_PanggilWaiters_$safeSlug',
      albumName: 'Coffee Labs Studio',
    );
    if (saved.savedToGallery) {
      return 'PNG 300 DPI (${capture.pixelWidth}×${capture.pixelHeight} px) disimpan ke Galeri!';
    }
    if (saved.savedPath != null) {
      return 'PNG 300 DPI disimpan: ${saved.savedPath}';
    }
    await UnifiedQrExportService.sharePngBytes(
      bytes: capture.bytes,
      fileName: 'waiter_sticker_$safeSlug',
      text: 'Stiker QR Panggil Waiters (${printConfig.formattedDimensionsCm})',
    );
    return 'PNG 300 DPI siap dibagikan/dicetak!';
  }

  static Future<void> shareStickerPngFromKey(
    GlobalKey repaintKey,
    String seatSlug, {
    UnifiedQrPrintConfig printConfig = const UnifiedQrPrintConfig(),
  }) async {
    final capture = await UnifiedQrExportService.captureExact300DpiPngFromKey(
      repaintKey,
      config: printConfig,
    );
    if (capture == null) {
      throw StateError('Pratinjau stiker belum siap.');
    }
    final safeSlug = seatSlug.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
    await UnifiedQrExportService.sharePngBytes(
      bytes: capture.bytes,
      fileName: 'waiter_sticker_$safeSlug',
      subject: 'Stiker QR Panggil Waiters • ${printConfig.formattedDimensionsCm}',
      text:
          'PNG 300 DPI (${capture.pixelWidth}×${capture.pixelHeight} px) siap cetak.',
    );
  }

  static PdfColor _toPdfColor(Color color) {
    final hex = (color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return PdfColor.fromHex('#$hex');
  }

  static Future<Uint8List> buildWaiterStickerPdfBytes({
    required String cafeName,
    required List<WaiterStickerPrintSpec> seats,
    required WaiterStickerTemplate template,
    Color? customBgColor,
    Color? customFgColor,
    Color? customAccentColor,
    String headlineText = 'BUTUH WAITERS?',
    String subtitleText = 'Scan QR untuk panggil barista / pelayan',
    bool showZoneBadge = true,
    double cardRadius = 18.0,
    bool showAccentFrame = false,
    bool bulkGridA4 = false,
    SheetPaperFormat? sheetPaper,
    UnifiedQrPrintConfig printConfig = const UnifiedQrPrintConfig(),
  }) async {
    final specs = seats.isEmpty
        ? [
            const WaiterStickerPrintSpec(
              seatLabel: 'Meja 01',
              zoneArea: 'Indoor',
              callUrl: 'https://brewingcoffee.vercel.app/call/coffee-labs/meja-01',
            ),
          ]
        : specsFrom(seats);

    final resolvedBg = customBgColor ?? template.bgColor;
    final resolvedBleedPdf = _toPdfColor(resolvedBg);
    final effectiveSheet = sheetPaper ?? (bulkGridA4 ? SheetPaperFormat.a4 : null);

    if (effectiveSheet != null) {
      return UnifiedQrExportService.buildVectorImpositionSheetPdf<WaiterStickerPrintSpec>(
        config: printConfig,
        sheet: effectiveSheet,
        items: specs,
        headerTitle: 'QR Waiters Call - $cafeName',
        bleedColor: resolvedBleedPdf,
        repeatSingleItemToFillSheet: specs.length == 1,
        cardBuilder: (spec, trimW, trimH) => _buildPdfStickerCard(
          cafeName: cafeName,
          spec: spec,
          template: template,
          trimW: trimW,
          trimH: trimH,
          customBgColor: customBgColor,
          customFgColor: customFgColor,
          customAccentColor: customAccentColor,
          headlineText: headlineText,
          subtitleText: subtitleText,
          showZoneBadge: showZoneBadge,
          cardRadius: cardRadius,
          showAccentFrame: showAccentFrame,
        ),
      );
    }

    return UnifiedQrExportService.buildVectorBatchPdf<WaiterStickerPrintSpec>(
      config: printConfig,
      items: specs,
      bleedColor: resolvedBleedPdf,
      cardBuilder: (spec, trimW, trimH) => _buildPdfStickerCard(
        cafeName: cafeName,
        spec: spec,
        template: template,
        trimW: trimW,
        trimH: trimH,
        customBgColor: customBgColor,
        customFgColor: customFgColor,
        customAccentColor: customAccentColor,
        headlineText: headlineText,
        subtitleText: subtitleText,
        showZoneBadge: showZoneBadge,
        cardRadius: cardRadius,
        showAccentFrame: showAccentFrame,
      ),
    );
  }

  static List<WaiterStickerPrintSpec> specsFrom(
    List<WaiterStickerPrintSpec> seats,
  ) =>
      seats;

  static pw.Widget _buildPdfStickerCard({
    required String cafeName,
    required WaiterStickerPrintSpec spec,
    required WaiterStickerTemplate template,
    required double trimW,
    required double trimH,
    Color? customBgColor,
    Color? customFgColor,
    Color? customAccentColor,
    String headlineText = 'BUTUH WAITERS?',
    String subtitleText = 'Scan QR untuk panggil barista / pelayan',
    bool showZoneBadge = true,
    double cardRadius = 18.0,
    bool showAccentFrame = false,
  }) {
    final resolvedBg = customBgColor ?? template.bgColor;
    final resolvedFg = customFgColor ?? template.fgColor;
    final resolvedAccent = customAccentColor ?? template.accentColor;
    final pdfBg = _toPdfColor(resolvedBg);
    final pdfFg = _toPdfColor(resolvedFg);
    final pdfAccent = _toPdfColor(resolvedAccent);
    final badgeText = resolvedAccent.computeLuminance() > 0.55
        ? PdfColor.fromHex('#16120F')
        : PdfColors.white;

    final unit = math.min(trimW, trimH);
    final pad = (unit * 0.072).clamp(8.0, 22.0);
    final radiusScale = (unit / 240.0).clamp(0.5, 1.35);
    final pdfRadius = cardRadius * radiusScale * 0.72;
    final isLandscape = trimW > trimH * 1.12;
    final isSquare = (trimW - trimH).abs() / math.max(trimW, trimH) < 0.1;
    final seatBadgeText = showZoneBadge && spec.zoneArea.trim().isNotEmpty
        ? '${spec.seatLabel.toUpperCase()} - ${spec.zoneArea.toUpperCase()}'
        : spec.seatLabel.toUpperCase();

    pw.Widget qrBox(double qrPt) {
      return pw.Container(
        padding: pw.EdgeInsets.all((qrPt * 0.065).clamp(4.0, 10.0)),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.circular(10 * radiusScale),
        ),
        child: pw.BarcodeWidget(
          barcode: pw.Barcode.qrCode(
            errorCorrectLevel: pw.BarcodeQRCorrectionLevel.high,
          ),
          data: spec.callUrl,
          width: qrPt,
          height: qrPt,
          color: PdfColors.black,
        ),
      );
    }

    return pw.Container(
      width: trimW,
      height: trimH,
      padding: pw.EdgeInsets.all(pad),
      decoration: pw.BoxDecoration(
        color: pdfBg,
        borderRadius: pw.BorderRadius.circular(pdfRadius),
        border: pw.Border.all(
          color: pdfAccent,
          width: showAccentFrame ? 1.8 : 1.2,
        ),
      ),
      child: isLandscape
          ? pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        cafeName.toUpperCase(),
                        maxLines: 1,
                        style: pw.TextStyle(
                          fontSize: (unit * 0.052).clamp(6.5, 10.5),
                          fontWeight: pw.FontWeight.bold,
                          color: pdfAccent,
                        ),
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            headlineText,
                            maxLines: 2,
                            style: pw.TextStyle(
                              fontSize: (unit * 0.095).clamp(9.5, 16.5),
                              fontWeight: pw.FontWeight.bold,
                              color: pdfFg,
                            ),
                          ),
                          pw.SizedBox(height: pad * 0.2),
                          pw.Text(
                            subtitleText,
                            maxLines: 2,
                            style: pw.TextStyle(
                              fontSize: (unit * 0.052).clamp(6.5, 10.5),
                              color: pdfFg,
                            ),
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Container(
                            padding: pw.EdgeInsets.symmetric(
                              horizontal: pad * 0.75,
                              vertical: pad * 0.3,
                            ),
                            decoration: pw.BoxDecoration(
                              color: pdfAccent,
                              borderRadius: pw.BorderRadius.circular(6),
                            ),
                            child: pw.Text(
                              seatBadgeText,
                              style: pw.TextStyle(
                                fontSize: (unit * 0.054).clamp(7.0, 10.5),
                                fontWeight: pw.FontWeight.bold,
                                color: badgeText,
                              ),
                            ),
                          ),
                          pw.SizedBox(height: pad * 0.2),
                          pw.Text(
                            'Coffee Labs Instant Concierge',
                            style: pw.TextStyle(
                              fontSize: (unit * 0.042).clamp(6.0, 8.5),
                              color: pdfFg,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: pad * 0.7),
                qrBox((unit * 0.62).clamp(58.0, 160.0)),
              ],
            )
          : pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  children: [
                    pw.Text(
                      cafeName.toUpperCase(),
                      maxLines: 1,
                      style: pw.TextStyle(
                        fontSize: (unit * 0.044).clamp(6.5, 10.0),
                        fontWeight: pw.FontWeight.bold,
                        color: pdfAccent,
                      ),
                    ),
                    pw.SizedBox(height: pad * 0.3),
                    pw.Text(
                      headlineText,
                      maxLines: 1,
                      style: pw.TextStyle(
                        fontSize: (unit * 0.072).clamp(9.5, 16.0),
                        fontWeight: pw.FontWeight.bold,
                        color: pdfFg,
                      ),
                    ),
                    if (!isSquare) ...[
                      pw.SizedBox(height: pad * 0.14),
                      pw.Text(
                        subtitleText,
                        maxLines: 2,
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          fontSize: (unit * 0.042).clamp(6.5, 9.5),
                          color: pdfFg,
                        ),
                      ),
                    ],
                  ],
                ),
                qrBox((unit * (isSquare ? 0.44 : 0.48)).clamp(56.0, 150.0)),
                pw.Column(
                  children: [
                    pw.Container(
                      padding: pw.EdgeInsets.symmetric(
                        horizontal: pad * 0.8,
                        vertical: pad * 0.34,
                      ),
                      decoration: pw.BoxDecoration(
                        color: pdfAccent,
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Text(
                        seatBadgeText,
                        style: pw.TextStyle(
                          fontSize: (unit * 0.046).clamp(7.0, 10.5),
                          fontWeight: pw.FontWeight.bold,
                          color: badgeText,
                        ),
                      ),
                    ),
                    pw.SizedBox(height: pad * 0.2),
                    pw.Text(
                      'Coffee Labs Instant Concierge',
                      style: pw.TextStyle(
                        fontSize: (unit * 0.036).clamp(6.0, 8.5),
                        color: pdfFg,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  static Future<void> printPdf({
    required String cafeName,
    required List<WaiterStickerPrintSpec> seats,
    required WaiterStickerTemplate template,
    Color? customBgColor,
    Color? customFgColor,
    Color? customAccentColor,
    String headlineText = 'BUTUH WAITERS?',
    String subtitleText = 'Scan QR untuk panggil barista / pelayan',
    bool showZoneBadge = true,
    double cardRadius = 18.0,
    bool showAccentFrame = false,
    bool bulkGridA4 = false,
    SheetPaperFormat? sheetPaper,
    UnifiedQrPrintConfig printConfig = const UnifiedQrPrintConfig(),
  }) async {
    final bytes = await buildWaiterStickerPdfBytes(
      cafeName: cafeName,
      seats: seats,
      template: template,
      customBgColor: customBgColor,
      customFgColor: customFgColor,
      customAccentColor: customAccentColor,
      headlineText: headlineText,
      subtitleText: subtitleText,
      showZoneBadge: showZoneBadge,
      cardRadius: cardRadius,
      showAccentFrame: showAccentFrame,
      bulkGridA4: bulkGridA4,
      sheetPaper: sheetPaper,
      printConfig: printConfig,
    );
    await UnifiedQrExportService.printPdfBytes(
      bytes: bytes,
      jobName: 'CoffeeLabs_PanggilWaiters_$cafeName',
    );
  }

  static Future<void> sharePdf({
    required String cafeName,
    required List<WaiterStickerPrintSpec> seats,
    required WaiterStickerTemplate template,
    Color? customBgColor,
    Color? customFgColor,
    Color? customAccentColor,
    String headlineText = 'BUTUH WAITERS?',
    String subtitleText = 'Scan QR untuk panggil barista / pelayan',
    bool showZoneBadge = true,
    double cardRadius = 18.0,
    bool showAccentFrame = false,
    bool bulkGridA4 = false,
    SheetPaperFormat? sheetPaper,
    UnifiedQrPrintConfig printConfig = const UnifiedQrPrintConfig(),
  }) async {
    final bytes = await buildWaiterStickerPdfBytes(
      cafeName: cafeName,
      seats: seats,
      template: template,
      customBgColor: customBgColor,
      customFgColor: customFgColor,
      customAccentColor: customAccentColor,
      headlineText: headlineText,
      subtitleText: subtitleText,
      showZoneBadge: showZoneBadge,
      cardRadius: cardRadius,
      showAccentFrame: showAccentFrame,
      bulkGridA4: bulkGridA4,
      sheetPaper: sheetPaper,
      printConfig: printConfig,
    );
    await UnifiedQrExportService.sharePdfBytes(
      bytes: bytes,
      fileName: 'CoffeeLabs_PanggilWaiters_$cafeName',
    );
  }

  static Future<bool> printThermalQrSlip({
    required String macAddress,
    required String cafeName,
    required String seatLabel,
    required String callUrl,
    bool paper80mm = false,
  }) async {
    final connected =
        await PrintBluetoothThermal.connect(macPrinterAddress: macAddress);
    if (!connected) return false;
    final profile = await CapabilityProfile.load();
    final generator =
        Generator(paper80mm ? PaperSize.mm80 : PaperSize.mm58, profile);

    final bytes = <int>[];
    bytes.addAll(generator.text(
      cafeName.toUpperCase(),
      styles: const PosStyles(align: PosAlign.center, bold: true),
    ));
    bytes.addAll(generator.text(
      'BUTUH WAITERS?',
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size1,
      ),
    ));
    bytes.addAll(generator.text(
      'SCAN QR UNTUK PANGGIL BARISTA',
      styles: const PosStyles(align: PosAlign.center),
    ));
    bytes.addAll(generator.feed(1));
    bytes.addAll(generator.qrcode(
      callUrl,
      align: PosAlign.center,
      size: paper80mm ? QRSize.size7 : QRSize.size6,
      cor: QRCorrection.H,
    ));
    bytes.addAll(generator.feed(1));
    bytes.addAll(generator.text(
      seatLabel.toUpperCase(),
      styles: const PosStyles(align: PosAlign.center, bold: true),
    ));
    bytes.addAll(generator.feed(2));
    bytes.addAll(generator.cut());
    return PrintBluetoothThermal.writeBytes(bytes);
  }
}
