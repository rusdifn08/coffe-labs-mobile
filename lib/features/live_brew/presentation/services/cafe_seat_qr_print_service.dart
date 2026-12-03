import 'dart:math' as math;
import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/qr_export/unified_qr_export_service.dart';
import '../../../../core/qr_export/unified_qr_print_models.dart';
import '../../domain/live_brew_mirror_models.dart';

enum SeatQrPrintLayout {
  tableTentA6('Table Tent A6 (105x148mm)'),
  seatSticker60mm('Stiker Kursi / Bar (60x60mm)'),
  a4MultiGrid('Sheet A4 Cetak Massal (6/Lembar)');

  final String label;
  const SeatQrPrintLayout(this.label);
}

/// Proportional 1:1 Flutter preview & 300 DPI PNG rasterizer widget matching
/// [CafeSeatQrPrintService]'s vector PDF output across all physical ratios.
class LiveBrewPrintableSeatCard extends StatelessWidget {
  final BusinessBrandingModel branding;
  final CafeSeatModel seat;
  final UnifiedQrPrintConfig config;

  const LiveBrewPrintableSeatCard({
    super.key,
    required this.branding,
    required this.seat,
    this.config = const UnifiedQrPrintConfig(),
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4A373);
    const dark = Color(0xFF12100E);
    const cream = Color(0xFFF9F5EE);

    final ratio = config.aspectRatio;
    final isLandscape = config.widthMm > config.heightMm * 1.12;
    final isSquare = config.isSquare;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: isLandscape ? 350.0 : 270.0,
      ),
      child: AspectRatio(
        aspectRatio: ratio,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final unit = math.min(constraints.maxWidth, constraints.maxHeight);
            final pad = (unit * 0.068).clamp(8.0, 18.0);
            final radius = (unit * 0.055).clamp(8.0, 16.0);
            final urlLabel = seat.brandedUrl.replaceFirst('https://', '');

            Widget headerBadge({bool fullWidth = true}) {
              return Container(
                width: fullWidth ? double.infinity : null,
                padding: EdgeInsets.symmetric(
                  horizontal: pad * 0.75,
                  vertical: pad * 0.45,
                ),
                decoration: BoxDecoration(
                  color: dark,
                  borderRadius: BorderRadius.circular(radius * 0.75),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: fullWidth
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    Text(
                      branding.cafeDisplayName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: gold,
                        fontSize: (unit * 0.044).clamp(7.5, 11.0),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    SizedBox(height: pad * 0.14),
                    Text(
                      seat.seatLabel.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: (unit * 0.082).clamp(11.0, 20.0),
                        fontWeight: FontWeight.w900,
                        height: 1.08,
                      ),
                    ),
                  ],
                ),
              );
            }

            Widget qrBox(double qrSize) {
              final safeQr = qrSize.clamp(36.0, 210.0);
              return Container(
                padding: EdgeInsets.all((safeQr * 0.06).clamp(3.0, 9.0)),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(radius * 0.75),
                  border: Border.all(color: gold, width: 1.1),
                ),
                child: QrImageView(
                  data: seat.brandedUrl,
                  version: QrVersions.auto,
                  size: safeQr,
                  gapless: false,
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: dark,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: dark,
                  ),
                ),
              );
            }

            Widget adaptiveQrArea({double maxTarget = 160.0}) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: pad * 0.25),
                  child: LayoutBuilder(
                    builder: (_, box) {
                      final side = math.min(
                        maxTarget,
                        math.max(
                          36.0,
                          math.min(box.maxWidth, box.maxHeight) - pad * 0.7,
                        ),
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
                color: cream,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: gold, width: 1.6),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: isLandscape
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              headerBadge(fullWidth: false),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Scan untuk Live Brew 1:1 & Status Pesanan',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: dark,
                                        fontSize:
                                            (unit * 0.05).clamp(8.0, 11.0),
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    SizedBox(height: pad * 0.18),
                                    Text(
                                      urlLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize:
                                            (unit * 0.041).clamp(7.0, 9.5),
                                      ),
                                    ),
                                    Text(
                                      '${seat.zoneArea} • Kode: ${seat.numericFallbackCode}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize:
                                            (unit * 0.039).clamp(6.8, 9.0),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: pad * 0.65),
                        Center(
                          child: qrBox((unit * 0.60).clamp(64.0, 155.0)),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        headerBadge(fullWidth: true),
                        adaptiveQrArea(maxTarget: 155.0),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!isSquare)
                              Text(
                                'Scan untuk Pantau Progress Pesanan & Live Brew',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: dark,
                                  fontSize: (unit * 0.038).clamp(7.0, 9.5),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            SizedBox(height: pad * 0.14),
                            Text(
                              urlLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: (unit * 0.033).clamp(6.5, 8.5),
                              ),
                            ),
                            Text(
                              '${seat.zoneArea} | Kode: ${seat.numericFallbackCode}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: (unit * 0.031).clamp(6.2, 8.0),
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

class CafeSeatQrPrintService {
  CafeSeatQrPrintService._();

  /// Captures [LiveBrewPrintableSeatCard] at exact 300 DPI matching [config]
  /// aspect ratio and saves into Gallery / File.
  static Future<String> saveSeatPng300Dpi({
    required GlobalKey boundaryKey,
    required BusinessBrandingModel branding,
    required CafeSeatModel seat,
    UnifiedQrPrintConfig config = const UnifiedQrPrintConfig(),
  }) async {
    final capture = await UnifiedQrExportService.captureExact300DpiPngFromKey(
      boundaryKey,
      config: config,
    );
    if (capture == null) {
      throw StateError('Pratinjau QR meja belum siap.');
    }
    final safeSlug = '${branding.cafeSlug}_${seat.seatSlug}'
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
    final saved = await UnifiedQrExportService.savePngBytes(
      bytes: capture.bytes,
      pixelWidth: capture.pixelWidth,
      pixelHeight: capture.pixelHeight,
      fileName: 'CoffeeLabs_LiveBrew_$safeSlug',
      albumName: 'Coffee Labs Live Brew',
    );
    if (saved.savedToGallery) {
      return 'PNG 300 DPI (${capture.pixelWidth}×${capture.pixelHeight} px) disimpan ke Galeri!';
    }
    if (saved.savedPath != null) {
      return 'PNG 300 DPI disimpan: ${saved.savedPath}';
    }
    await UnifiedQrExportService.sharePngBytes(
      bytes: capture.bytes,
      fileName: 'livebrew_$safeSlug',
      text: 'QR Live Brew ${seat.seatLabel} (${config.formattedDimensionsCm})',
    );
    return 'PNG 300 DPI siap dibagikan/dicetak!';
  }

  /// Shares [LiveBrewPrintableSeatCard] PNG at exact 300 DPI resolution.
  static Future<void> shareSeatPng300Dpi({
    required GlobalKey boundaryKey,
    required BusinessBrandingModel branding,
    required CafeSeatModel seat,
    UnifiedQrPrintConfig config = const UnifiedQrPrintConfig(),
  }) async {
    final capture = await UnifiedQrExportService.captureExact300DpiPngFromKey(
      boundaryKey,
      config: config,
    );
    if (capture == null) {
      throw StateError('Pratinjau QR meja belum siap.');
    }
    final safeSlug = '${branding.cafeSlug}_${seat.seatSlug}'
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
    await UnifiedQrExportService.sharePngBytes(
      bytes: capture.bytes,
      fileName: 'livebrew_$safeSlug',
      subject: 'QR Live Brew ${seat.seatLabel} • ${config.formattedDimensionsCm}',
      text: 'PNG 300 DPI (${capture.pixelWidth}×${capture.pixelHeight} px)',
    );
  }

  /// Membangun PDF Vektor 300 DPI siap cetak untuk 1 atau banyak meja/kursi sekaligus.
  /// Preserves legacy [SeatQrPrintLayout] while delegating to the unified
  /// exact-aspect-ratio PDF imposition engine.
  static Future<Uint8List> buildSeatQrPdfBytes({
    required BusinessBrandingModel branding,
    required List<CafeSeatModel> seats,
    required SeatQrPrintLayout layout,
    UnifiedQrPrintConfig? printConfig,
  }) async {
    if (printConfig != null) {
      return buildUnifiedPdfBytes(
        branding: branding,
        seats: seats,
        printConfig: printConfig,
        sheetPaper:
            layout == SeatQrPrintLayout.a4MultiGrid ? SheetPaperFormat.a4 : null,
      );
    }
    switch (layout) {
      case SeatQrPrintLayout.tableTentA6:
        return buildUnifiedPdfBytes(
          branding: branding,
          seats: seats,
          printConfig: const UnifiedQrPrintConfig(
            sizePreset: UnifiedQrSizePreset.tentA6,
            widthMm: 105.0,
            heightMm: 148.0,
            includeBleedAndCropMarks: false,
          ),
        );
      case SeatQrPrintLayout.seatSticker60mm:
        return buildUnifiedPdfBytes(
          branding: branding,
          seats: seats,
          printConfig: const UnifiedQrPrintConfig(
            sizePreset: UnifiedQrSizePreset.custom,
            widthMm: 60.0,
            heightMm: 60.0,
            includeBleedAndCropMarks: false,
          ),
        );
      case SeatQrPrintLayout.a4MultiGrid:
        return buildUnifiedPdfBytes(
          branding: branding,
          seats: seats,
          printConfig: const UnifiedQrPrintConfig(
            sizePreset: UnifiedQrSizePreset.tentA6,
            widthMm: 92.0,
            heightMm: 120.0,
            includeBleedAndCropMarks: false,
          ),
          sheetPaper: SheetPaperFormat.a4,
        );
    }
  }

  /// Builds a unified vector PDF (Exact Single/Batch OR A4/A3+ Imposition Sheet)
  /// matching [printConfig] aspect ratio 1:1.
  static Future<Uint8List> buildUnifiedPdfBytes({
    required BusinessBrandingModel branding,
    required List<CafeSeatModel> seats,
    required UnifiedQrPrintConfig printConfig,
    SheetPaperFormat? sheetPaper,
  }) async {
    final creamBleed = PdfColor.fromHex('#F9F5EE');
    final safeSeats = seats.isEmpty
        ? [
            CafeSeatModel(
              id: 'preview-meja-01',
              storeId: branding.cafeSlug,
              seatKind: CafeSeatKind.meja,
              seatLabel: 'Meja 01',
              seatSlug: 'meja-01',
              zoneArea: 'Slow Bar',
              capacityPersons: 2,
              numericFallbackCode: '000001',
              brandedUrl: 'https://brewingcoffee.vercel.app/b/${branding.cafeSlug}/meja-01',
              deepLinkUrl: 'coffeelabs://livebrew/${branding.cafeSlug}/meja-01',
            ),
          ]
        : seats;

    if (sheetPaper != null) {
      return UnifiedQrExportService.buildVectorImpositionSheetPdf<CafeSeatModel>(
        config: printConfig,
        sheet: sheetPaper,
        items: safeSeats,
        headerTitle: 'Live Brew QR - ${branding.cafeDisplayName}',
        bleedColor: creamBleed,
        repeatSingleItemToFillSheet: safeSeats.length == 1,
        cardBuilder: (seat, trimW, trimH) =>
            _buildProportionalSeatCard(branding, seat, trimW, trimH),
      );
    }

    return UnifiedQrExportService.buildVectorBatchPdf<CafeSeatModel>(
      config: printConfig,
      items: safeSeats,
      bleedColor: creamBleed,
      cardBuilder: (seat, trimW, trimH) =>
          _buildProportionalSeatCard(branding, seat, trimW, trimH),
    );
  }

  static pw.Widget _buildProportionalSeatCard(
    BusinessBrandingModel branding,
    CafeSeatModel seat,
    double trimW,
    double trimH,
  ) {
    final gold = PdfColor.fromHex('#D4A373');
    final dark = PdfColor.fromHex('#12100E');
    final cream = PdfColor.fromHex('#F9F5EE');

    final unit = math.min(trimW, trimH);
    final pad = (unit * 0.068).clamp(6.0, 18.0);
    final radius = (unit * 0.055).clamp(6.0, 14.0);
    final isLandscape = trimW > trimH * 1.12;
    final isSquare = (trimW - trimH).abs() / math.max(trimW, trimH) < 0.1;
    final urlLabel = seat.brandedUrl.replaceFirst('https://', '');

    pw.Widget headerBadge({bool fullWidth = true}) {
      return pw.Container(
        width: fullWidth ? double.infinity : null,
        padding: pw.EdgeInsets.symmetric(
          horizontal: pad * 0.75,
          vertical: pad * 0.42,
        ),
        decoration: pw.BoxDecoration(
          color: dark,
          borderRadius: pw.BorderRadius.all(pw.Radius.circular(radius * 0.75)),
        ),
        child: pw.Column(
          crossAxisAlignment: fullWidth
              ? pw.CrossAxisAlignment.center
              : pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              branding.cafeDisplayName.toUpperCase(),
              maxLines: 1,
              style: pw.TextStyle(
                color: gold,
                fontSize: (unit * 0.044).clamp(6.0, 10.5),
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
            pw.SizedBox(height: pad * 0.14),
            pw.Text(
              seat.seatLabel.toUpperCase(),
              maxLines: 1,
              style: pw.TextStyle(
                color: PdfColors.white,
                fontSize: (unit * 0.082).clamp(9.0, 19.0),
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    pw.Widget qrBox(double qrPt) {
      return pw.Container(
        padding: pw.EdgeInsets.all((qrPt * 0.06).clamp(3.5, 9.0)),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.all(pw.Radius.circular(radius * 0.75)),
          border: pw.Border.all(color: gold, width: 1.0),
        ),
        child: pw.BarcodeWidget(
          barcode: pw.Barcode.qrCode(
            errorCorrectLevel: pw.BarcodeQRCorrectionLevel.high,
          ),
          data: seat.brandedUrl,
          width: qrPt,
          height: qrPt,
          color: dark,
        ),
      );
    }

    return pw.Container(
      width: trimW,
      height: trimH,
      decoration: pw.BoxDecoration(
        color: cream,
        border: pw.Border.all(color: gold, width: 1.4),
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(radius)),
      ),
      padding: pw.EdgeInsets.all(pad),
      child: isLandscape
          ? pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      headerBadge(fullWidth: false),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'Scan untuk Live Brew 1:1 & Status Pesanan',
                            maxLines: 2,
                            style: pw.TextStyle(
                              color: dark,
                              fontSize: (unit * 0.052).clamp(6.5, 10.5),
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: pad * 0.18),
                          pw.Text(
                            urlLabel,
                            maxLines: 1,
                            style: pw.TextStyle(
                              color: PdfColors.grey700,
                              fontSize: (unit * 0.041).clamp(5.8, 9.0),
                            ),
                          ),
                          pw.Text(
                            '${seat.zoneArea} | Kode: ${seat.numericFallbackCode}',
                            maxLines: 1,
                            style: pw.TextStyle(
                              color: PdfColors.grey600,
                              fontSize: (unit * 0.038).clamp(5.5, 8.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: pad * 0.7),
                qrBox((unit * 0.62).clamp(52.0, 150.0)),
              ],
            )
          : pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                headerBadge(fullWidth: true),
                qrBox((unit * (isSquare ? 0.43 : 0.48)).clamp(52.0, 145.0)),
                pw.Column(
                  children: [
                    if (!isSquare)
                      pw.Text(
                        'Scan untuk Pantau Progress Pesanan & Live Brew',
                        textAlign: pw.TextAlign.center,
                        maxLines: 2,
                        style: pw.TextStyle(
                          color: dark,
                          fontSize: (unit * 0.039).clamp(6.0, 9.0),
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    pw.SizedBox(height: pad * 0.16),
                    pw.Text(
                      urlLabel,
                      textAlign: pw.TextAlign.center,
                      maxLines: 1,
                      style: pw.TextStyle(
                        color: PdfColors.grey700,
                        fontSize: (unit * 0.034).clamp(5.5, 8.0),
                      ),
                    ),
                    pw.Text(
                      '${seat.zoneArea} | Kode: ${seat.numericFallbackCode}',
                      maxLines: 1,
                      style: pw.TextStyle(
                        color: PdfColors.grey600,
                        fontSize: (unit * 0.032).clamp(5.2, 7.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  static Future<void> openNativePdfPrintDialog({
    required BusinessBrandingModel branding,
    required List<CafeSeatModel> seats,
    required SeatQrPrintLayout layout,
    UnifiedQrPrintConfig? printConfig,
    SheetPaperFormat? sheetPaper,
  }) async {
    final bytes = printConfig != null
        ? await buildUnifiedPdfBytes(
            branding: branding,
            seats: seats,
            printConfig: printConfig,
            sheetPaper: sheetPaper,
          )
        : await buildSeatQrPdfBytes(
            branding: branding,
            seats: seats,
            layout: layout,
          );
    await UnifiedQrExportService.printPdfBytes(
      bytes: bytes,
      jobName: '${branding.cafeSlug}_${layout.name}',
    );
  }

  static Future<void> sharePdfFile({
    required BusinessBrandingModel branding,
    required List<CafeSeatModel> seats,
    required SeatQrPrintLayout layout,
    UnifiedQrPrintConfig? printConfig,
    SheetPaperFormat? sheetPaper,
  }) async {
    final bytes = printConfig != null
        ? await buildUnifiedPdfBytes(
            branding: branding,
            seats: seats,
            printConfig: printConfig,
            sheetPaper: sheetPaper,
          )
        : await buildSeatQrPdfBytes(
            branding: branding,
            seats: seats,
            layout: layout,
          );
    await UnifiedQrExportService.sharePdfBytes(
      bytes: bytes,
      fileName: '${branding.cafeSlug}_livebrew_qr',
    );
  }

  /// Mode 2: Pindai printer Bluetooth thermal POS yang sudah ter-pair di perangkat.
  static Future<List<BluetoothInfo>> scanPairedThermalPrinters() async {
    try {
      final enabled = await PrintBluetoothThermal.bluetoothEnabled;
      if (!enabled) return const [];
      return await PrintBluetoothThermal.pairedBluetooths;
    } catch (_) {
      return const [];
    }
  }

  /// Cetak stiker/struk QR Code hardware ESC/POS langsung ke printer thermal 58mm / 80mm.
  static Future<bool> printSeatQrToThermalBluetooth({
    required String macAddress,
    required BusinessBrandingModel branding,
    required CafeSeatModel seat,
    bool paper80mm = false,
  }) async {
    final connected = await PrintBluetoothThermal.connect(
      macPrinterAddress: macAddress,
    );
    if (!connected) return false;

    final profile = await CapabilityProfile.load();
    final generator = Generator(
      paper80mm ? PaperSize.mm80 : PaperSize.mm58,
      profile,
    );
    final bytes = <int>[];
    bytes.addAll(generator.reset());
    bytes.addAll(
      generator.text(
        branding.cafeDisplayName.toUpperCase(),
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size1,
          width: PosTextSize.size1,
        ),
      ),
    );
    bytes.addAll(
      generator.text(
        seat.seatLabel.toUpperCase(),
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      ),
    );
    bytes.addAll(
      generator.text(
        seat.zoneArea,
        styles: const PosStyles(align: PosAlign.center),
      ),
    );
    bytes.addAll(generator.hr());
    bytes.addAll(
      generator.qrcode(
        seat.brandedUrl,
        align: PosAlign.center,
        size: QRSize.size6,
        cor: QRCorrection.H,
      ),
    );
    bytes.addAll(generator.feed(1));
    bytes.addAll(
      generator.text(
        'Scan untuk Live Brew 1:1 & Status Pesanan',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      ),
    );
    bytes.addAll(
      generator.text(
        seat.brandedUrl.replaceFirst('https://', ''),
        styles: const PosStyles(align: PosAlign.center),
      ),
    );
    bytes.addAll(
      generator.text(
        'Kode: ${seat.numericFallbackCode}',
        styles: const PosStyles(align: PosAlign.center),
      ),
    );
    bytes.addAll(generator.feed(2));
    bytes.addAll(generator.cut());

    return PrintBluetoothThermal.writeBytes(bytes);
  }
}
