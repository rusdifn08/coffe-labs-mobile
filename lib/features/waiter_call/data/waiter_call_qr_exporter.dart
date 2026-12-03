import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../review_studio/domain/print_imposition_math.dart';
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
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = customBgColor ?? template.bgColor;
    final accentColor = customAccentColor ?? template.accentColor;
    final fgColor = customFgColor ?? template.fgColor;
    final badgeTextColor = accentColor.computeLuminance() > 0.55
        ? const Color(0xFF16120F)
        : Colors.white;

    return Container(
      width: 264,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(cardRadius),
        border: Border.all(
          color: accentColor.withValues(alpha: showAccentFrame ? 0.85 : 0.45),
          width: showAccentFrame ? 2.4 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(headerIcon, size: 13, color: accentColor),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    cafeName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            headlineText,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
              color: fgColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitleText,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: fgColor.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: showAccentFrame
                  ? Border.all(
                      color: accentColor.withValues(alpha: 0.35),
                      width: 1.2,
                    )
                  : null,
            ),
            child: QrImageView(
              data: callUrl,
              version: QrVersions.auto,
              size: 146,
              errorCorrectionLevel: QrErrorCorrectLevel.H,
              eyeStyle: QrEyeStyle(
                eyeShape:
                    roundedQrModules ? QrEyeShape.circle : QrEyeShape.square,
                color: const Color(0xFF16120F),
              ),
              dataModuleStyle: QrDataModuleStyle(
                dataModuleShape: roundedQrModules
                    ? QrDataModuleShape.circle
                    : QrDataModuleShape.square,
                color: const Color(0xFF16120F),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              showZoneBadge && zoneArea.trim().isNotEmpty
                  ? '${seatLabel.toUpperCase()} • ${zoneArea.toUpperCase()}'
                  : seatLabel.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: badgeTextColor,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Coffee Labs Instant Concierge',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: fgColor.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}

class WaiterCallQrExporter {
  WaiterCallQrExporter._();

  static Future<String> saveStickerPngFromKey(
    GlobalKey repaintKey,
    String seatSlug,
  ) async {
    final boundary = repaintKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) {
      throw StateError('Pratinjau stiker belum siap.');
    }
    final image = await boundary.toImage(pixelRatio: 4.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) throw StateError('Gagal merender gambar stiker PNG.');
    final bytes = byteData.buffer.asUint8List();

    final safeSlug = seatSlug.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');
    try {
      await Gal.putImageBytes(
        bytes,
        album: 'Coffee Labs Studio',
        name: 'CoffeeLabs_PanggilWaiters_$safeSlug',
      );
      return 'Stiker QR 300 DPI disimpan ke Galeri!';
    } catch (_) {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/waiter_sticker_$safeSlug.png');
      await f.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(f.path)], text: 'Stiker QR Panggil Waiters'),
      );
      return 'Stiker QR siap dibagikan/dicetak!';
    }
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
    bool bulkGridA4 = false,
  }) async {
    final specs = seats.isEmpty
        ? [
            const WaiterStickerPrintSpec(
              seatLabel: 'Meja 01',
              zoneArea: 'Indoor',
              callUrl: 'https://brewingcoffee.vercel.app/call/coffee-labs/meja-01',
            ),
          ]
        : seats;

    final doc = pw.Document(
      title: 'QR Panggil Waiters - $cafeName',
      creator: 'Coffee Labs Waiter Call Studio',
    );

    if (!bulkGridA4) {
      for (final s in specs) {
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a6,
            margin: const pw.EdgeInsets.all(16),
            build: (_) => pw.Center(
              child: _buildPdfStickerCard(
                cafeName: cafeName,
                spec: s,
                template: template,
                customBgColor: customBgColor,
                customFgColor: customFgColor,
                customAccentColor: customAccentColor,
              ),
            ),
          ),
        );
      }
      return doc.save();
    }

    // Auto-imposition 2x2 per A4 sheet for crisp cutting
    final itemW = PrintImpositionMath.mmToPdfPoints(90);
    final itemH = PrintImpositionMath.mmToPdfPoints(128);
    for (var i = 0; i < specs.length; i += 4) {
      final chunk = specs.sublist(i, (i + 4 > specs.length) ? specs.length : i + 4);
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (_) => pw.Wrap(
            spacing: 18,
            runSpacing: 18,
            children: chunk
                .map(
                  (s) => pw.SizedBox(
                    width: itemW,
                    height: itemH,
                    child: _buildPdfStickerCard(
                      cafeName: cafeName,
                      spec: s,
                      template: template,
                      customBgColor: customBgColor,
                      customFgColor: customFgColor,
                      customAccentColor: customAccentColor,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      );
    }
    return doc.save();
  }

  static pw.Widget _buildPdfStickerCard({
    required String cafeName,
    required WaiterStickerPrintSpec spec,
    required WaiterStickerTemplate template,
    Color? customBgColor,
    Color? customFgColor,
    Color? customAccentColor,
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

    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: pdfBg,
        borderRadius: pw.BorderRadius.circular(14),
        border: pw.Border.all(color: pdfAccent, width: 1.4),
      ),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            children: [
              pw.Text(
                cafeName.toUpperCase(),
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: pdfAccent,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                'BUTUH WAITERS?',
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  color: pdfFg,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Scan QR untuk memanggil staf meja',
                style: pw.TextStyle(
                  fontSize: 8.5,
                  color: pdfFg,
                ),
              ),
            ],
          ),
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(
                errorCorrectLevel: pw.BarcodeQRCorrectionLevel.high,
              ),
              data: spec.callUrl,
              width: 118,
              height: 118,
              color: PdfColors.black,
            ),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: pw.BoxDecoration(
              color: pdfAccent,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Text(
              '${spec.seatLabel.toUpperCase()} - ${spec.zoneArea.toUpperCase()}',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: badgeText,
              ),
            ),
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
    bool bulkGridA4 = false,
  }) async {
    final bytes = await buildWaiterStickerPdfBytes(
      cafeName: cafeName,
      seats: seats,
      template: template,
      customBgColor: customBgColor,
      customFgColor: customFgColor,
      customAccentColor: customAccentColor,
      bulkGridA4: bulkGridA4,
    );
    await Printing.layoutPdf(
      name: 'CoffeeLabs_PanggilWaiters_${cafeName.replaceAll(' ', '_')}.pdf',
      onLayout: (_) async => bytes,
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
