import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../../../core/qr_export/unified_qr_export_service.dart';
import '../../domain/print_imposition_math.dart';
import '../../domain/review_studio_models.dart';
import '../../presentation/painters/google_review_card_painter.dart';

class ReviewImageExportResult {
  final int pixelWidth;
  final int pixelHeight;
  final int savedCount;
  final String summaryMessage;

  const ReviewImageExportResult({
    required this.pixelWidth,
    required this.pixelHeight,
    required this.savedCount,
    required this.summaryMessage,
  });
}

/// Renders true 300 DPI offscreen images (`ui.PictureRecorder` + `Canvas`)
/// directly from exact millimeter dimensions and saves them to the phone
/// gallery (`Coffee Labs Studio` album) / local file or shares them to a print shop.
class ReviewCardImageExporter {
  ReviewCardImageExporter._();

  static Future<Uint8List> renderPngAt300Dpi(
    ReviewStudioCardConfig config, {
    ReviewCardSide side = ReviewCardSide.front,
  }) async {
    final pxW = PrintImpositionMath.mmToPixels300Dpi(config.widthMm);
    final pxH = PrintImpositionMath.mmToPixels300Dpi(config.heightMm);
    final size = ui.Size(pxW.toDouble(), pxH.toDouble());

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & size);
    GoogleReviewCardPainter(config: config, side: side).paint(canvas, size);

    final picture = recorder.endRecording();
    final image = await picture.toImage(pxW, pxH);
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Gagal mengodekan gambar PNG 300 DPI.');
      }
      return byteData.buffer.asUint8List();
    } finally {
      image.dispose();
      picture.dispose();
    }
  }

  static Future<ReviewImageExportResult> save300DpiToGallery(
    ReviewStudioCardConfig config, {
    bool includeBothSidesForNfc = true,
  }) async {
    final sides = <ReviewCardSide>[
      ReviewCardSide.front,
      if (includeBothSidesForNfc &&
          config.templateKind == ReviewCardTemplateKind.minimalistNfcCard)
        ReviewCardSide.back,
    ];

    final slug = _safeFileSlug(config.cafeDisplayName);
    final pxW = config.pixelWidth300Dpi;
    final pxH = config.pixelHeight300Dpi;

    String? lastSavedPath;
    var anySavedToGallery = false;
    for (final side in sides) {
      final bytes = await renderPngAt300Dpi(config, side: side);
      final sideTag = side == ReviewCardSide.front ? 'depan' : 'belakang';
      final saved = await UnifiedQrExportService.savePngBytes(
        bytes: bytes,
        pixelWidth: pxW,
        pixelHeight: pxH,
        albumName: 'Coffee Labs Studio',
        fileName: 'CoffeeLabs_GoogleReview_${slug}_$sideTag',
      );
      anySavedToGallery = anySavedToGallery || saved.savedToGallery;
      lastSavedPath = saved.savedPath ?? lastSavedPath;
    }

    final summary = anySavedToGallery
        ? (sides.length > 1
            ? '2 sisi kartu NFC ($pxW × $pxH px • 300 DPI) disimpan ke Galeri!'
            : 'Gambar ultra-tajam $pxW × $pxH px (300 DPI) disimpan ke Galeri!')
        : (lastSavedPath != null
            ? 'PNG 300 DPI ($pxW × $pxH px) disimpan: $lastSavedPath'
            : 'PNG 300 DPI ($pxW × $pxH px) siap dicetak!');

    return ReviewImageExportResult(
      pixelWidth: pxW,
      pixelHeight: pxH,
      savedCount: sides.length,
      summaryMessage: summary,
    );
  }

  static Future<void> share300DpiPng(
    ReviewStudioCardConfig config, {
    ReviewCardSide side = ReviewCardSide.front,
  }) async {
    final bytes = await renderPngAt300Dpi(config, side: side);
    final slug = _safeFileSlug(config.cafeDisplayName);
    await UnifiedQrExportService.sharePngBytes(
      bytes: bytes,
      fileName: 'GoogleReview_${slug}_300dpi',
      subject: 'QR Google Review ${config.cafeDisplayName} • 300 DPI',
      text:
          'Stiker QR Google Review (${config.cafeDisplayName}) • ${config.pixelWidth300Dpi}×${config.pixelHeight300Dpi} px (300 DPI)',
    );
  }

  static String _safeFileSlug(String raw) {
    final cleaned =
        raw.trim().replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_').toLowerCase();
    return cleaned.isEmpty ? 'cafe' : cleaned;
  }
}
