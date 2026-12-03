import 'dart:io' show Directory, File, Platform;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'unified_qr_print_models.dart';

class UnifiedPngExportResult {
  final Uint8List bytes;
  final int pixelWidth;
  final int pixelHeight;
  final String? savedPath;
  final bool savedToGallery;

  const UnifiedPngExportResult({
    required this.bytes,
    required this.pixelWidth,
    required this.pixelHeight,
    this.savedPath,
    this.savedToGallery = false,
  });
}

typedef PdfCardBuilder<T> = pw.Widget Function(
  T item,
  double trimWidthPt,
  double trimHeightPt,
);

/// Shared PNG 300 DPI capture, save/share, and vector PDF imposition engine
/// used by Live Brew, Waiters Call, Google Review, and 3-in-1 QR studios.
class UnifiedQrExportService {
  const UnifiedQrExportService._();

  /// Computes a bounded pixel ratio that achieves true 300 DPI width while
  /// keeping raster texture allocation safe across Android & Windows GPUs.
  static double computePixelRatioForBoundary({
    required double boundaryWidthLogicalPx,
    required UnifiedQrPrintConfig config,
  }) {
    final safeBoundaryW = math.max(1.0, boundaryWidthLogicalPx);
    final idealRatio = config.pixelWidth300Dpi / safeBoundaryW;
    return idealRatio.clamp(1.5, 10.0).toDouble();
  }

  /// Captures a [RepaintBoundary] as a sharp PNG matching [config.aspectRatio]
  /// and resampled cleanly to exact [config.pixelWidth300Dpi] ×
  /// [config.pixelHeight300Dpi] when texture clamping is hit or subpixel
  /// rounding differs.
  static Future<UnifiedPngExportResult?> captureExact300DpiPngFromKey(
    GlobalKey boundaryKey, {
    required UnifiedQrPrintConfig config,
  }) async {
    final renderObj = boundaryKey.currentContext?.findRenderObject();
    if (renderObj is! RenderRepaintBoundary) return null;

    await Future<void>.delayed(const Duration(milliseconds: 24));
    if (renderObj.debugNeedsPaint) {
      await Future<void>.delayed(const Duration(milliseconds: 24));
    }

    final logicalSize = renderObj.size;
    final pixelRatio = computePixelRatioForBoundary(
      boundaryWidthLogicalPx: logicalSize.width,
      config: config,
    );

    final uiImage = await renderObj.toImage(pixelRatio: pixelRatio);
    final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
    uiImage.dispose();
    if (byteData == null) return null;

    var pngBytes = byteData.buffer.asUint8List();
    var outW = (logicalSize.width * pixelRatio).round();
    var outH = (logicalSize.height * pixelRatio).round();

    final targetW = config.pixelWidth300Dpi;
    final targetH = config.pixelHeight300Dpi;
    // Normalize exact 300 DPI pixel grid if clamped or off by rounding.
    if (targetW > 0 &&
        targetH > 0 &&
        targetW <= 3600 &&
        targetH <= 3600 &&
        ((outW - targetW).abs() > 2 || (outH - targetH).abs() > 2)) {
      final decoded = img.decodePng(pngBytes);
      if (decoded != null) {
        final resized = img.copyResize(
          decoded,
          width: targetW,
          height: targetH,
          interpolation: img.Interpolation.cubic,
        );
        pngBytes = Uint8List.fromList(img.encodePng(resized));
        outW = targetW;
        outH = targetH;
      }
    }

    return UnifiedPngExportResult(
      bytes: pngBytes,
      pixelWidth: outW,
      pixelHeight: outH,
    );
  }

  /// Saves PNG bytes into the device photo gallery on Android/iOS (and fallback
  /// local file on Desktop / Windows) and returns destination path/status.
  static Future<UnifiedPngExportResult> savePngBytes({
    required Uint8List bytes,
    required int pixelWidth,
    required int pixelHeight,
    required String fileName,
    String albumName = 'Coffee Labs QR Studio',
  }) async {
    var savedToGallery = false;
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await Gal.putImageBytes(bytes, album: albumName, name: fileName);
        savedToGallery = true;
      } catch (_) {
        savedToGallery = false;
      }
    }

    String? savedPath;
    try {
      final dir = await _resolveOutputDirectory();
      final sanitized = _sanitizeFileName(fileName, '.png');
      final file = File('${dir.path}${Platform.pathSeparator}$sanitized');
      await file.writeAsBytes(bytes, flush: true);
      savedPath = file.path;
    } catch (_) {
      savedPath = null;
    }

    return UnifiedPngExportResult(
      bytes: bytes,
      pixelWidth: pixelWidth,
      pixelHeight: pixelHeight,
      savedPath: savedPath,
      savedToGallery: savedToGallery,
    );
  }

  /// Shares PNG bytes via system share sheet.
  static Future<void> sharePngBytes({
    required Uint8List bytes,
    required String fileName,
    String? subject,
    String? text,
  }) async {
    final sanitized = _sanitizeFileName(fileName, '.png');
    if (kIsWeb) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'image/png', name: sanitized)],
          subject: subject,
          text: text,
        ),
      );
      return;
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$sanitized');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png', name: sanitized)],
        subject: subject,
        text: text,
      ),
    );
  }

  /// Builds a single-page exact-size vector PDF centered cleanly on the trim
  /// box (plus optional 3mm bleed & 7mm crop mark margin).
  static Future<Uint8List> buildVectorSinglePdf<T>({
    required UnifiedQrPrintConfig config,
    required T item,
    required PdfCardBuilder<T> cardBuilder,
    PdfColor? bleedColor,
  }) {
    return buildVectorBatchPdf<T>(
      config: config,
      items: [item],
      cardBuilder: cardBuilder,
      bleedColor: bleedColor,
    );
  }

  /// Builds a multi-page exact-size vector PDF (1 item per page) where every
  /// page matches [config.widthMm] × [config.heightMm] without stretching.
  static Future<Uint8List> buildVectorBatchPdf<T>({
    required UnifiedQrPrintConfig config,
    required List<T> items,
    required PdfCardBuilder<T> cardBuilder,
    PdfColor? bleedColor,
  }) async {
    final doc = pw.Document();
    final trimW = PrintImpositionMath.mmToPdfPoints(config.widthMm);
    final trimH = PrintImpositionMath.mmToPdfPoints(config.heightMm);
    final bleed = config.includeBleedAndCropMarks
        ? PrintImpositionMath.mmToPdfPoints(PrintImpositionMath.defaultBleedMm)
        : 0.0;
    final cropMargin = config.includeBleedAndCropMarks
        ? PrintImpositionMath.mmToPdfPoints(
            PrintImpositionMath.defaultCropMarginMm,
          )
        : 0.0;

    final pageFormat = PdfPageFormat(
      trimW + (cropMargin * 2),
      trimH + (cropMargin * 2),
      marginAll: 0,
    );

    for (final item in items) {
      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          margin: pw.EdgeInsets.zero,
          build: (_) {
            final children = <pw.Widget>[];

            if (config.includeBleedAndCropMarks) {
              children.add(
                pw.Positioned(
                  left: cropMargin - bleed,
                  top: cropMargin - bleed,
                  child: pw.Container(
                    width: trimW + (bleed * 2),
                    height: trimH + (bleed * 2),
                    color: bleedColor ?? PdfColors.white,
                  ),
                ),
              );
            }

            children.add(
              pw.Positioned(
                left: cropMargin,
                top: cropMargin,
                child: pw.SizedBox(
                  width: trimW,
                  height: trimH,
                  child: cardBuilder(item, trimW, trimH),
                ),
              ),
            );

            if (config.includeBleedAndCropMarks) {
              children.add(
                pw.Positioned.fill(
                  child: pw.CustomPaint(
                    painter: (canvas, size) {
                      paintTrimMarks(
                        canvas: canvas,
                        size: size,
                        left: cropMargin,
                        top: cropMargin,
                        trimW: trimW,
                        trimH: trimH,
                      );
                    },
                  ),
                ),
              );
            }

            return pw.SizedBox(
              width: pageFormat.width,
              height: pageFormat.height,
              child: pw.Stack(children: children),
            );
          },
        ),
      );
    }

    return doc.save();
  }

  /// Builds an A4 or A3+ multi-up imposition sheet PDF centering as many
  /// cards as fit cleanly with cut guidelines. Handles both repeating 1 card or
  /// packing N distinct seat cards across multiple sheets automatically.
  static Future<Uint8List> buildVectorImpositionSheetPdf<T>({
    required UnifiedQrPrintConfig config,
    required SheetPaperFormat sheet,
    required List<T> items,
    required PdfCardBuilder<T> cardBuilder,
    String? headerTitle,
    PdfColor? bleedColor,
    bool repeatSingleItemToFillSheet = true,
  }) async {
    final doc = pw.Document();
    final plan = config.impositionPlan(sheet);
    final pageFormat = sheet == SheetPaperFormat.a3Plus
        ? const PdfPageFormat(
            329.0 * PdfPageFormat.mm,
            483.0 * PdfPageFormat.mm,
            marginAll: 0,
          )
        : PdfPageFormat.a4;

    final trimW = PrintImpositionMath.mmToPdfPoints(config.widthMm);
    final trimH = PrintImpositionMath.mmToPdfPoints(config.heightMm);
    final bleed = config.includeBleedAndCropMarks
        ? PrintImpositionMath.mmToPdfPoints(PrintImpositionMath.defaultBleedMm)
        : 0.0;
    final slotW = PrintImpositionMath.mmToPdfPoints(plan.cellWidthMm);
    final slotH = PrintImpositionMath.mmToPdfPoints(plan.cellHeightMm);
    final gapPt = PrintImpositionMath.mmToPdfPoints(plan.gutterMm);

    final totalSheetW =
        (plan.columns * slotW) + ((plan.columns - 1) * gapPt);
    final totalSheetH = (plan.rows * slotH) + ((plan.rows - 1) * gapPt);
    final startX = (pageFormat.width - totalSheetW) / 2;
    final startY = (pageFormat.height - totalSheetH) / 2;

    final int perSheet = math.max(1, plan.totalCount);
    final effectiveItems = <T>[
      if (items.length == 1 && repeatSingleItemToFillSheet)
        for (int i = 0; i < perSheet; i++) items.first
      else
        ...items,
    ];

    final int pageCount =
        ((effectiveItems.length + perSheet - 1) ~/ perSheet).clamp(1, 200);
    for (int pageIdx = 0; pageIdx < pageCount; pageIdx++) {
      final pageSlice = effectiveItems
          .skip(pageIdx * perSheet)
          .take(perSheet)
          .toList(growable: false);

      doc.addPage(
        pw.Page(
          pageFormat: pageFormat,
          margin: pw.EdgeInsets.zero,
          build: (_) {
            final children = <pw.Widget>[
              pw.Positioned(
                left: 16,
                right: 16,
                top: 10,
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '${headerTitle ?? 'Coffee Labs QR Studio'} | ${sheet.label} '
                      '(${plan.columns}x${plan.rows}${plan.rotated ? ' | Rotasi 90°' : ''})',
                      style: const pw.TextStyle(
                        fontSize: 7.5,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.Text(
                      '${config.formattedDimensionsCm.replaceAll('×', 'x')}'
                      '${config.includeBleedAndCropMarks ? ' + 3mm Bleed' : ''}'
                      '${pageCount > 1 ? ' | Hal ${pageIdx + 1}/$pageCount' : ''}',
                      style: const pw.TextStyle(
                        fontSize: 7.5,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),
            ];

            final colsSafe = math.max(1, plan.columns);
            for (int idx = 0; idx < pageSlice.length; idx++) {
              final r = idx ~/ colsSafe;
              final c = idx % colsSafe;
              final x = startX + c * (slotW + gapPt);
              final y = startY + r * (slotH + gapPt);

              final rawCard = pw.SizedBox(
                width: trimW,
                height: trimH,
                child: cardBuilder(pageSlice[idx], trimW, trimH),
              );

              if (config.includeBleedAndCropMarks) {
                children.add(
                  pw.Positioned(
                    left: x - bleed,
                    top: y - bleed,
                    child: pw.Container(
                      width: slotW + bleed * 2,
                      height: slotH + bleed * 2,
                      color: bleedColor ?? PdfColors.white,
                    ),
                  ),
                );
              }

              final placedCard = plan.rotated
                  ? pw.Transform.rotateBox(
                      angle: math.pi / 2,
                      child: rawCard,
                    )
                  : rawCard;

              children.add(
                pw.Positioned(
                  left: x,
                  top: y,
                  child: pw.Container(
                    width: slotW,
                    height: slotH,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                        color: PdfColors.grey400,
                        width: 0.4,
                      ),
                    ),
                    child: pw.FittedBox(
                      fit: pw.BoxFit.contain,
                      child: placedCard,
                    ),
                  ),
                ),
              );
            }

            return pw.SizedBox(
              width: pageFormat.width,
              height: pageFormat.height,
              child: pw.Stack(children: children),
            );
          },
        ),
      );
    }

    return doc.save();
  }

  /// Draws sharp registration crop marks at all 4 trim corners without adding
  /// extra PDF height or distorting aspect ratio.
  static void paintTrimMarks({
    required PdfGraphics canvas,
    required PdfPoint size,
    required double left,
    required double top,
    required double trimW,
    required double trimH,
  }) {
    final bottom = size.y - top;
    final topY = size.y - (top + trimH);
    final rightX = left + trimW;
    const markLen = 11.0;
    const gap = 3.0;

    canvas
      ..setStrokeColor(PdfColors.grey800)
      ..setLineWidth(0.5);

    // Top-left
    canvas
      ..moveTo(left - gap - markLen, bottom)
      ..lineTo(left - gap, bottom)
      ..moveTo(left, bottom + gap)
      ..lineTo(left, bottom + gap + markLen)
      // Top-right
      ..moveTo(rightX + gap, bottom)
      ..lineTo(rightX + gap + markLen, bottom)
      ..moveTo(rightX, bottom + gap)
      ..lineTo(rightX, bottom + gap + markLen)
      // Bottom-left
      ..moveTo(left - gap - markLen, topY)
      ..lineTo(left - gap, topY)
      ..moveTo(left, topY - gap - markLen)
      ..lineTo(left, topY - gap)
      // Bottom-right
      ..moveTo(rightX + gap, topY)
      ..lineTo(rightX + gap + markLen, topY)
      ..moveTo(rightX, topY - gap - markLen)
      ..lineTo(rightX, topY - gap)
      ..strokePath();
  }

  static Future<void> printPdfBytes({
    required Uint8List bytes,
    required String jobName,
  }) async {
    await Printing.layoutPdf(
      name: _sanitizeFileName(jobName, '.pdf'),
      onLayout: (_) async => bytes,
    );
  }

  static Future<void> sharePdfBytes({
    required Uint8List bytes,
    required String fileName,
  }) async {
    await Printing.sharePdf(
      bytes: bytes,
      filename: _sanitizeFileName(fileName, '.pdf'),
    );
  }

  static Future<Directory> _resolveOutputDirectory() async {
    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      try {
        final dl = await getDownloadsDirectory();
        if (dl != null) return dl;
      } catch (_) {}
      try {
        return await getApplicationDocumentsDirectory();
      } catch (_) {}
    }
    return getTemporaryDirectory();
  }

  static String _sanitizeFileName(String raw, String extension) {
    final cleaned = raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\-_]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final base = cleaned.isEmpty ? 'coffee_labs_qr' : cleaned;
    return base.endsWith(extension) ? base : '$base$extension';
  }
}
