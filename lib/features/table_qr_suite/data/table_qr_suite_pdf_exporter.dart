import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/qr_export/unified_qr_export_service.dart';
import '../../../core/qr_export/unified_qr_print_models.dart';
import '../domain/table_qr_suite_models.dart';

/// Vector PDF + High-DPI PNG exporter for the 3-in-1 Table QR Suite.
/// Uses crisp vector `pw.BarcodeWidget(Barcode.qrCode())` with white quiet zones,
/// optional 3mm print bleed + crop marks, multi-seat batch PDFs, and A4/A3+ auto-imposition sheets.
class TableQrSuitePdfExporter {
  TableQrSuitePdfExporter._();

  static const _cutGuideGrey = PdfColor.fromInt(0xFF9CA3AF);

  /// Builds an exact-physical-size vector PDF containing either only the active seat
  /// or all batch seats (`seatsToExport`) on consecutive pages.
  static Future<Uint8List> buildExactSizePdf(
    TableQrSuiteConfig config, {
    List<TableQrSeatItem>? seatsToExport,
  }) async {
    final doc = pw.Document(
      title: 'Coffee Labs 3-in-1 Table QR (${config.cafeDisplayName})',
      author: 'Coffee Labs Business Studio',
    );

    final targetSeats =
        (seatsToExport != null && seatsToExport.isNotEmpty)
            ? seatsToExport
            : <TableQrSeatItem>[config.activeSeat];

    final trimW = PrintImpositionMath.mmToPdfPoints(config.widthMm);
    final trimH = PrintImpositionMath.mmToPdfPoints(config.heightMm);
    final bleedPt = config.includeBleedCropMarks
        ? PrintImpositionMath.mmToPdfPoints(PrintImpositionMath.defaultBleedMm)
        : 0.0;
    final cropMarginPt = config.includeBleedCropMarks
        ? PrintImpositionMath.mmToPdfPoints(
            PrintImpositionMath.defaultCropMarginMm,
          )
        : 0.0;

    final pageW = trimW + cropMarginPt * 2;
    final pageH = trimH + cropMarginPt * 2;
    final logoBytes = _decodeLogoBytes(config.logoBase64);

    for (final seat in targetSeats) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(pageW, pageH, marginAll: 0),
          build: (context) {
            final card = _buildVectorCard(
              config,
              seat: seat,
              widthPt: trimW,
              heightPt: trimH,
              bleedExtendPt: bleedPt,
              logoBytes: logoBytes,
            );
            if (!config.includeBleedCropMarks) {
              return card;
            }
            return pw.Stack(
              children: [
                pw.Positioned(
                  left: cropMarginPt - bleedPt,
                  top: cropMarginPt - bleedPt,
                  child: pw.SizedBox(
                    width: trimW + bleedPt * 2,
                    height: trimH + bleedPt * 2,
                    child: card,
                  ),
                ),
                pw.Positioned.fill(
                  child: pw.CustomPaint(
                    painter: (canvas, size) => _paintTrimMarks(
                      canvas,
                      left: cropMarginPt,
                      bottom: cropMarginPt,
                      trimW: trimW,
                      trimH: trimH,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    return doc.save();
  }

  /// Packs as many table QR cards as fit cleanly on A4 or A3+ sheets with dashed cut guides.
  static Future<Uint8List> buildAutoImpositionSheetPdf(
    TableQrSuiteConfig config, {
    required SheetPaperFormat sheetFormat,
    List<TableQrSeatItem>? seatsToPack,
  }) async {
    final doc = pw.Document(
      title:
          'Coffee Labs 3-in-1 ${sheetFormat.label} (${config.cafeDisplayName})',
      author: 'Coffee Labs Business Studio',
    );

    final plan = PrintImpositionMath.computeAutoImposition(
      itemWidthMm: config.widthMm,
      itemHeightMm: config.heightMm,
      sheetWidthMm: sheetFormat.widthMm,
      sheetHeightMm: sheetFormat.heightMm,
    );

    final sheetFormatPdf = PdfPageFormat(
      PrintImpositionMath.mmToPdfPoints(sheetFormat.widthMm),
      PrintImpositionMath.mmToPdfPoints(sheetFormat.heightMm),
      marginAll: 0,
    );

    final itemW = PrintImpositionMath.mmToPdfPoints(config.widthMm);
    final itemH = PrintImpositionMath.mmToPdfPoints(config.heightMm);
    final logoBytes = _decodeLogoBytes(config.logoBase64);

    final queue = (seatsToPack != null && seatsToPack.isNotEmpty)
        ? seatsToPack
        : <TableQrSeatItem>[config.activeSeat];

    final perPage = math.max(1, plan.totalCount);
    final colsSafe = math.max(1, plan.columns);
    final pageCount = math.max(1, (queue.length / perPage).ceil());

    for (var pageIdx = 0; pageIdx < pageCount; pageIdx++) {
      doc.addPage(
        pw.Page(
          pageFormat: sheetFormatPdf,
          build: (context) {
            final positioned = <pw.Widget>[];
            for (var slot = 0; slot < perPage; slot++) {
              final r = slot ~/ colsSafe;
              final c = slot % colsSafe;
              final seatIdx = pageIdx * perPage + slot;
              final seat = (seatsToPack != null && seatsToPack.isNotEmpty)
                  ? (seatIdx < queue.length ? queue[seatIdx] : null)
                  : queue.first;
              if (seat == null) continue;

              final xMm = plan.startXMm + c * (plan.cellWidthMm + plan.gutterMm);
              final yMm =
                  plan.startYMm + r * (plan.cellHeightMm + plan.gutterMm);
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
                  seat: seat,
                  widthPt: itemW,
                  heightPt: itemH,
                  bleedExtendPt: 0,
                  logoBytes: logoBytes,
                ),
              );

              final placedCard = plan.rotated
                  ? pw.Transform.rotateBox(
                      angle: math.pi / 2,
                      child: cardWidget,
                    )
                  : cardWidget;

              positioned.add(
                pw.Positioned(
                  left: leftPt,
                  top: topPt,
                  child: pw.SizedBox(
                    width: cellW,
                    height: cellH,
                    child: pw.FittedBox(
                      fit: pw.BoxFit.contain,
                      child: placedCard,
                    ),
                  ),
                ),
              );
            }
            return pw.Stack(children: positioned);
          },
        ),
      );
    }

    return doc.save();
  }

  static Future<void> printPdf(Uint8List bytes, String jobName) async {
    await Printing.layoutPdf(name: jobName, onLayout: (_) async => bytes);
  }

  static Future<void> sharePdf(Uint8List bytes, String filename) async {
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }

  static Future<Uint8List> captureBoundaryPng(
    GlobalKey boundaryKey, {
    double pixelRatio = 3.5,
  }) async {
    final boundary =
        boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      throw StateError('Pratinjau kartu belum siap untuk diekspor.');
    }
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Gagal mengodekan PNG pratinjau.');
      }
      return byteData.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  static Future<String> savePreviewPngToGallery(
    GlobalKey boundaryKey,
    TableQrSuiteConfig config,
  ) async {
    final printConfig = UnifiedQrPrintConfig(
      widthMm: config.widthMm,
      heightMm: config.heightMm,
      includeBleedAndCropMarks: config.includeBleedCropMarks,
    );
    final capture = await UnifiedQrExportService.captureExact300DpiPngFromKey(
      boundaryKey,
      config: printConfig,
    );
    if (capture == null) {
      throw StateError('Pratinjau kartu belum siap untuk diekspor.');
    }
    final slug = sanitizeTableSlug('${config.cafeSlug}_${config.activeSeat.seatSlug}');
    final saved = await UnifiedQrExportService.savePngBytes(
      bytes: capture.bytes,
      pixelWidth: capture.pixelWidth,
      pixelHeight: capture.pixelHeight,
      albumName: 'Coffee Labs Studio',
      fileName: 'CoffeeLabs_3in1_QR_$slug',
    );
    if (saved.savedToGallery) {
      return 'PNG 300 DPI (${capture.pixelWidth}×${capture.pixelHeight} px) disimpan ke Galeri!';
    }
    if (saved.savedPath != null) {
      return 'PNG 300 DPI disimpan: ${saved.savedPath}';
    }
    await UnifiedQrExportService.sharePngBytes(
      bytes: capture.bytes,
      fileName: 'CoffeeLabs_3in1_$slug',
      text: 'Kartu QR Meja 3-in-1 ${config.cafeDisplayName} (${config.activeSeat.seatLabel})',
    );
    return 'PNG 300 DPI siap dibagikan!';
  }

  static Future<void> sharePreviewPng(
    GlobalKey boundaryKey,
    TableQrSuiteConfig config,
  ) async {
    final printConfig = UnifiedQrPrintConfig(
      widthMm: config.widthMm,
      heightMm: config.heightMm,
      includeBleedAndCropMarks: config.includeBleedCropMarks,
    );
    final capture = await UnifiedQrExportService.captureExact300DpiPngFromKey(
      boundaryKey,
      config: printConfig,
    );
    if (capture == null) {
      throw StateError('Pratinjau kartu belum siap untuk diekspor.');
    }
    final slug = sanitizeTableSlug('${config.cafeSlug}_${config.activeSeat.seatSlug}');
    await UnifiedQrExportService.sharePngBytes(
      bytes: capture.bytes,
      fileName: 'CoffeeLabs_3in1_$slug',
      subject: 'Kartu QR Meja 3-in-1 ${config.cafeDisplayName}',
      text:
          'Kartu QR Meja 3-in-1 ${config.cafeDisplayName} (${config.activeSeat.seatLabel}) • ${capture.pixelWidth}×${capture.pixelHeight} px (300 DPI)',
    );
  }

  static Uint8List? _decodeLogoBytes(String? logoBase64) {
    final raw = logoBase64?.trim() ?? '';
    if (raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  static pw.Widget _buildVectorCard(
    TableQrSuiteConfig config, {
    required TableQrSeatItem seat,
    required double widthPt,
    required double heightPt,
    required double bleedExtendPt,
    required Uint8List? logoBytes,
  }) {
    final t = config.theme;
    final bg = PdfColor.fromInt(t.bgColorHex);
    final surface = PdfColor.fromInt(t.surfaceColorHex);
    final accent = PdfColor.fromInt(config.effectiveAccentColorValue);
    final textPrimary = PdfColor.fromInt(t.textColorHex);
    final textMuted = PdfColor.fromInt(t.mutedColorHex);
    final border = PdfColor.fromInt(t.borderColorHex);

    final s = math.min(widthPt, heightPt);
    final totalW = widthPt + bleedExtendPt * 2;
    final totalH = heightPt + bleedExtendPt * 2;
    final activeQrs = config.activeQrs;

    return pw.Container(
      width: totalW,
      height: totalH,
      color: bg,
      padding: pw.EdgeInsets.fromLTRB(
        bleedExtendPt + s * 0.055,
        bleedExtendPt + s * 0.05,
        bleedExtendPt + s * 0.055,
        bleedExtendPt + s * 0.045,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // Top Accent Bar
          pw.Container(
            height: math.max(2.0, s * 0.018),
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: pw.BorderRadius.circular(4),
            ),
          ),
          pw.SizedBox(height: s * 0.032),
          // Header: Cafe Logo + Cafe Name + Seat Pill
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              if (logoBytes != null) ...[
                pw.Container(
                  width: s * 0.14,
                  height: s * 0.14,
                  decoration: pw.BoxDecoration(
                    shape: pw.BoxShape.circle,
                    border: pw.Border.all(color: accent, width: 1.0),
                    image: pw.DecorationImage(
                      image: pw.MemoryImage(logoBytes),
                      fit: pw.BoxFit.cover,
                    ),
                  ),
                ),
                pw.SizedBox(width: s * 0.03),
              ],
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      config.tagline.toUpperCase(),
                      maxLines: 1,
                      style: pw.TextStyle(
                        fontSize: s * 0.028,
                        fontWeight: pw.FontWeight.bold,
                        color: accent,
                        letterSpacing: 0.7,
                      ),
                    ),
                    pw.SizedBox(height: s * 0.006),
                    pw.Text(
                      config.cafeDisplayName,
                      maxLines: 1,
                      style: pw.TextStyle(
                        fontSize: s * 0.056,
                        fontWeight: pw.FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: s * 0.025),
              pw.Container(
                padding: pw.EdgeInsets.symmetric(
                  horizontal: s * 0.04,
                  vertical: s * 0.018,
                ),
                decoration: pw.BoxDecoration(
                  color: accent,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      seat.seatLabel.toUpperCase(),
                      style: pw.TextStyle(
                        fontSize: s * 0.042,
                        fontWeight: pw.FontWeight.bold,
                        color: t.isDark
                            ? const PdfColor.fromInt(0xFF171311)
                            : PdfColors.white,
                      ),
                    ),
                    if (config.showZoneBadge && seat.zoneArea.isNotEmpty)
                      pw.Text(
                        seat.zoneArea,
                        style: pw.TextStyle(
                          fontSize: s * 0.025,
                          fontWeight: pw.FontWeight.bold,
                          color: t.isDark
                              ? const PdfColor.fromInt(0xFF2C1810)
                              : const PdfColor.fromInt(0xFFF3F4F6),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: s * 0.018),
          pw.Text(
            config.headlineText,
            maxLines: 1,
            style: pw.TextStyle(
              fontSize: s * 0.036,
              fontWeight: pw.FontWeight.normal,
              color: textMuted,
            ),
          ),
          pw.SizedBox(height: s * 0.028),
          // Body: 3 QR Modules Area
          pw.Expanded(
            child: _buildPdfArrangementBody(
              config,
              seat: seat,
              activeQrs: activeQrs,
              surface: surface,
              border: border,
              textPrimary: textPrimary,
              textMuted: textMuted,
              accent: accent,
              isDark: t.isDark,
              unitSize: s,
            ),
          ),
          pw.SizedBox(height: s * 0.025),
          // Footer: Wi-Fi + Instagram / Footer Branding
          _buildPdfFooter(
            config,
            seat: seat,
            surface: surface,
            border: border,
            accent: accent,
            textPrimary: textPrimary,
            textMuted: textMuted,
            unitSize: s,
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPdfArrangementBody(
    TableQrSuiteConfig config, {
    required TableQrSeatItem seat,
    required List<TableQrKind> activeQrs,
    required PdfColor surface,
    required PdfColor border,
    required PdfColor textPrimary,
    required PdfColor textMuted,
    required PdfColor accent,
    required bool isDark,
    required double unitSize,
  }) {
    if (activeQrs.length == 1) {
      final only = activeQrs.first;
      if (config.widthMm > config.heightMm * 1.12) {
        return _buildPdfHorizontalTile(
          config,
          kind: only,
          seat: seat,
          surface: surface,
          border: border,
          textPrimary: textPrimary,
          textMuted: textMuted,
          unitSize: unitSize,
          isFeatured: true,
          accent: accent,
        );
      }
      return _buildPdfVerticalTile(
        config,
        kind: only,
        seat: seat,
        surface: surface,
        border: border,
        textPrimary: textPrimary,
        textMuted: textMuted,
        unitSize: unitSize,
      );
    }

    if (activeQrs.length == 2) {
      final useVerticalStack =
          config.arrangement == TableQrLayoutArrangement.verticalCompactStack ||
              (config.arrangement ==
                      TableQrLayoutArrangement.oneFeaturedTwoSecondary &&
                  config.heightMm >= config.widthMm);
      if (useVerticalStack) {
        return pw.Column(
          children: [
            pw.Expanded(
              child: _buildPdfHorizontalTile(
                config,
                kind: activeQrs[0],
                seat: seat,
                surface: surface,
                border: border,
                textPrimary: textPrimary,
                textMuted: textMuted,
                unitSize: unitSize,
              ),
            ),
            pw.SizedBox(height: unitSize * 0.024),
            pw.Expanded(
              child: _buildPdfHorizontalTile(
                config,
                kind: activeQrs[1],
                seat: seat,
                surface: surface,
                border: border,
                textPrimary: textPrimary,
                textMuted: textMuted,
                unitSize: unitSize,
              ),
            ),
          ],
        );
      }
      return pw.Row(
        children: [
          pw.Expanded(
            child: _buildPdfVerticalTile(
              config,
              kind: activeQrs[0],
              seat: seat,
              surface: surface,
              border: border,
              textPrimary: textPrimary,
              textMuted: textMuted,
              unitSize: unitSize,
            ),
          ),
          pw.SizedBox(width: unitSize * 0.024),
          pw.Expanded(
            child: _buildPdfVerticalTile(
              config,
              kind: activeQrs[1],
              seat: seat,
              surface: surface,
              border: border,
              textPrimary: textPrimary,
              textMuted: textMuted,
              unitSize: unitSize,
            ),
          ),
        ],
      );
    }

    if (config.arrangement == TableQrLayoutArrangement.verticalCompactStack) {
      return pw.Column(
        children: [
          for (var i = 0; i < activeQrs.length; i++) ...[
            if (i > 0) pw.SizedBox(height: unitSize * 0.024),
            pw.Expanded(
              child: _buildPdfHorizontalTile(
                config,
                kind: activeQrs[i],
                seat: seat,
                surface: surface,
                border: border,
                textPrimary: textPrimary,
                textMuted: textMuted,
                unitSize: unitSize,
              ),
            ),
          ],
        ],
      );
    }

    if (config.arrangement ==
            TableQrLayoutArrangement.oneFeaturedTwoSecondary &&
        activeQrs.length >= 3) {
      final featured = activeQrs.contains(config.featuredQr)
          ? config.featuredQr
          : activeQrs.first;
      final secondary = activeQrs.where((e) => e != featured).toList();
      return pw.Column(
        children: [
          pw.Expanded(
            flex: 11,
            child: _buildPdfHorizontalTile(
              config,
              kind: featured,
              seat: seat,
              surface: surface,
              border: border,
              textPrimary: textPrimary,
              textMuted: textMuted,
              unitSize: unitSize,
              isFeatured: true,
              accent: accent,
            ),
          ),
          pw.SizedBox(height: unitSize * 0.024),
          pw.Expanded(
            flex: 10,
            child: pw.Row(
              children: [
                for (var i = 0; i < secondary.length; i++) ...[
                  if (i > 0) pw.SizedBox(width: unitSize * 0.024),
                  pw.Expanded(
                    child: _buildPdfVerticalTile(
                      config,
                      kind: secondary[i],
                      seat: seat,
                      surface: surface,
                      border: border,
                      textPrimary: textPrimary,
                      textMuted: textMuted,
                      unitSize: unitSize,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    // Default: 3 Columns Horizontal (also works cleanly for 1 or 2 QRs)
    return pw.Row(
      children: [
        for (var i = 0; i < activeQrs.length; i++) ...[
          if (i > 0) pw.SizedBox(width: unitSize * 0.024),
          pw.Expanded(
            child: _buildPdfVerticalTile(
              config,
              kind: activeQrs[i],
              seat: seat,
              surface: surface,
              border: border,
              textPrimary: textPrimary,
              textMuted: textMuted,
              unitSize: unitSize,
            ),
          ),
        ],
      ],
    );
  }

  static pw.Widget _buildPdfVerticalTile(
    TableQrSuiteConfig config, {
    required TableQrKind kind,
    required TableQrSeatItem seat,
    required PdfColor surface,
    required PdfColor border,
    required PdfColor textPrimary,
    required PdfColor textMuted,
    required double unitSize,
  }) {
    final pillColor = PdfColor.fromInt(kind.defaultColorHex);
    final qrData = config.urlFor(kind, seat: seat);

    return pw.Container(
      padding: pw.EdgeInsets.all(unitSize * 0.026),
      decoration: pw.BoxDecoration(
        color: surface,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: border, width: 0.75),
      ),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Container(
            padding: pw.EdgeInsets.symmetric(
              horizontal: unitSize * 0.028,
              vertical: unitSize * 0.009,
            ),
            decoration: pw.BoxDecoration(
              color: pillColor,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Text(
              kind.badgeText,
              maxLines: 1,
              style: pw.TextStyle(
                fontSize: unitSize * 0.024,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
          pw.SizedBox(height: unitSize * 0.015),
          pw.Expanded(
            child: pw.Center(
              child: pw.AspectRatio(
                aspectRatio: 1,
                child: pw.Container(
                  padding: pw.EdgeInsets.all(unitSize * 0.018),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(7),
                  ),
                  child: pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(
                      errorCorrectLevel: pw.BarcodeQRCorrectionLevel.medium,
                    ),
                    data: qrData,
                    color: const PdfColor.fromInt(0xFF111827),
                    backgroundColor: PdfColors.white,
                  ),
                ),
              ),
            ),
          ),
          pw.SizedBox(height: unitSize * 0.016),
          pw.Text(
            config.titleFor(kind),
            maxLines: 1,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: unitSize * 0.036,
              fontWeight: pw.FontWeight.bold,
              color: textPrimary,
            ),
          ),
          pw.SizedBox(height: unitSize * 0.004),
          pw.Text(
            config.captionFor(kind),
            maxLines: 2,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: unitSize * 0.024,
              color: textMuted,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPdfHorizontalTile(
    TableQrSuiteConfig config, {
    required TableQrKind kind,
    required TableQrSeatItem seat,
    required PdfColor surface,
    required PdfColor border,
    required PdfColor textPrimary,
    required PdfColor textMuted,
    required double unitSize,
    bool isFeatured = false,
    PdfColor? accent,
  }) {
    final pillColor = PdfColor.fromInt(kind.defaultColorHex);
    final qrData = config.urlFor(kind, seat: seat);

    return pw.Container(
      padding: pw.EdgeInsets.all(unitSize * 0.028),
      decoration: pw.BoxDecoration(
        color: surface,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(
          color: isFeatured && accent != null ? accent : border,
          width: isFeatured ? 1.2 : 0.75,
        ),
      ),
      child: pw.Row(
        children: [
          pw.AspectRatio(
            aspectRatio: 1,
            child: pw.Container(
              padding: pw.EdgeInsets.all(unitSize * 0.018),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                borderRadius: pw.BorderRadius.circular(7),
              ),
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(
                  errorCorrectLevel: pw.BarcodeQRCorrectionLevel.medium,
                ),
                data: qrData,
                color: const PdfColor.fromInt(0xFF111827),
                backgroundColor: PdfColors.white,
              ),
            ),
          ),
          pw.SizedBox(width: unitSize * 0.03),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Container(
                  padding: pw.EdgeInsets.symmetric(
                    horizontal: unitSize * 0.028,
                    vertical: unitSize * 0.008,
                  ),
                  decoration: pw.BoxDecoration(
                    color: pillColor,
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Text(
                    kind.badgeText,
                    style: pw.TextStyle(
                      fontSize: unitSize * 0.024,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ),
                pw.SizedBox(height: unitSize * 0.016),
                pw.Text(
                  config.titleFor(kind),
                  maxLines: 1,
                  style: pw.TextStyle(
                    fontSize: unitSize * (isFeatured ? 0.048 : 0.038),
                    fontWeight: pw.FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                pw.SizedBox(height: unitSize * 0.008),
                pw.Text(
                  config.captionFor(kind),
                  maxLines: 2,
                  style: pw.TextStyle(
                    fontSize: unitSize * 0.028,
                    color: textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPdfFooter(
    TableQrSuiteConfig config, {
    required TableQrSeatItem seat,
    required PdfColor surface,
    required PdfColor border,
    required PdfColor accent,
    required PdfColor textPrimary,
    required PdfColor textMuted,
    required double unitSize,
  }) {
    final hasWifi =
        config.showWifiStrip && config.wifiSsid.trim().isNotEmpty;

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        if (hasWifi)
          pw.Container(
            padding: pw.EdgeInsets.symmetric(
              horizontal: unitSize * 0.026,
              vertical: unitSize * 0.01,
            ),
            decoration: pw.BoxDecoration(
              color: surface,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: border, width: 0.6),
            ),
            child: pw.Text(
              config.wifiPassword.trim().isNotEmpty
                  ? 'Wi-Fi: ${config.wifiSsid.trim()} | Pass: ${config.wifiPassword.trim()}'
                  : 'Wi-Fi: ${config.wifiSsid.trim()}',
              style: pw.TextStyle(
                fontSize: unitSize * 0.025,
                fontWeight: pw.FontWeight.bold,
                color: textPrimary,
              ),
            ),
          )
        else
          pw.Expanded(
            child: pw.Text(
              config.footerNote,
              maxLines: 1,
              style: pw.TextStyle(
                fontSize: unitSize * 0.025,
                color: textMuted,
              ),
            ),
          ),
        pw.SizedBox(width: unitSize * 0.025),
        if (config.showFooterBranding)
          pw.Text(
            config.instagramHandle.trim().isNotEmpty
                ? '${config.instagramHandle.trim()} | Coffee Labs'
                : 'Coffee Labs Smart Table',
            style: pw.TextStyle(
              fontSize: unitSize * 0.025,
              fontWeight: pw.FontWeight.bold,
              color: accent,
            ),
          ),
      ],
    );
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

    canvas.drawLine(left - gap - len, bottom, left - gap, bottom);
    canvas.drawLine(left, bottom - gap - len, left, bottom - gap);
    canvas.drawLine(right + gap, bottom, right + gap + len, bottom);
    canvas.drawLine(right, bottom - gap - len, right, bottom - gap);
    canvas.drawLine(left - gap - len, top, left - gap, top);
    canvas.drawLine(left, top + gap, left, top + gap + len);
    canvas.drawLine(right + gap, top, right + gap + len, top);
    canvas.drawLine(right, top + gap, right, top + gap + len);
    canvas.strokePath();
  }
}
