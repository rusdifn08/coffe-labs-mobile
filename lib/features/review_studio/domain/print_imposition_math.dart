import 'dart:math' as math;

/// Supported sheet formats for 2D multi-sticker auto-imposition PDFs.
enum SheetPaperFormat {
  a4(
    id: 'A4',
    label: 'A4 (21.0 × 29.7 cm)',
    widthMm: 210.0,
    heightMm: 297.0,
  ),
  a3Plus(
    id: 'A3_PLUS',
    label: 'A3+ (32.9 × 48.3 cm)',
    widthMm: 329.0,
    heightMm: 483.0,
  );

  const SheetPaperFormat({
    required this.id,
    required this.label,
    required this.widthMm,
    required this.heightMm,
  });

  final String id;
  final String label;
  final double widthMm;
  final double heightMm;
}

/// Optimal 2D packing geometry computed for printing multiple stickers per sheet.
class GridImpositionPlan {
  final int columns;
  final int rows;
  final int totalCount;
  final bool rotated;
  final double sheetWidthMm;
  final double sheetHeightMm;
  final double itemWidthMm;
  final double itemHeightMm;
  final double marginMm;
  final double gutterMm;
  final double startXMm;
  final double startYMm;

  const GridImpositionPlan({
    required this.columns,
    required this.rows,
    required this.totalCount,
    required this.rotated,
    required this.sheetWidthMm,
    required this.sheetHeightMm,
    required this.itemWidthMm,
    required this.itemHeightMm,
    required this.marginMm,
    required this.gutterMm,
    required this.startXMm,
    required this.startYMm,
  });

  double get cellWidthMm => rotated ? itemHeightMm : itemWidthMm;
  double get cellHeightMm => rotated ? itemWidthMm : itemHeightMm;
}

/// Physical ISO 216 / PostScript print math and 300 DPI raster converters.
class PrintImpositionMath {
  PrintImpositionMath._();

  static const double mmPerInch = 25.4;
  static const double pointsPerInch = 72.0;
  static const double printDpi = 300.0;
  static const double defaultBleedMm = 3.0;
  static const double defaultCropMarginMm = 6.0;
  static const double minSafeQrWidthMm = 22.0;

  /// Converts physical millimeters to PostScript PDF points (`72 pt/in`).
  static double mmToPdfPoints(double mm) => (mm * pointsPerInch) / mmPerInch;

  /// Converts physical millimeters to 300 DPI offscreen canvas pixels.
  static int mmToPixels300Dpi(double mm) =>
      math.max(1, ((mm * printDpi) / mmPerInch).ceil());

  /// Estimates printed QR box width in millimeters based on shorter card edge.
  static double estimateQrPhysicalWidthMm({
    required double widthMm,
    required double heightMm,
    required bool isDoubleSidedMiniCard,
  }) {
    final shorter = math.min(widthMm, heightMm);
    final ratio = isDoubleSidedMiniCard ? 0.56 : 0.44;
    return shorter * ratio;
  }

  /// Warns if custom sticker dimensions produce a QR box narrower than 22 mm.
  static bool isBelowSafeScanSize({
    required double widthMm,
    required double heightMm,
    required bool isDoubleSidedMiniCard,
  }) {
    return estimateQrPhysicalWidthMm(
          widthMm: widthMm,
          heightMm: heightMm,
          isDoubleSidedMiniCard: isDoubleSidedMiniCard,
        ) <
        minSafeQrWidthMm;
  }

  /// Evaluates `0°` vs `90°` orientation and returns centered optimal packing.
  static GridImpositionPlan computeAutoImposition({
    required double itemWidthMm,
    required double itemHeightMm,
    required double sheetWidthMm,
    required double sheetHeightMm,
    double marginMm = 8.0,
    double gutterMm = 4.0,
  }) {
    final w = itemWidthMm.clamp(10.0, sheetWidthMm);
    final h = itemHeightMm.clamp(10.0, sheetHeightMm);

    final availW = math.max(0.0, sheetWidthMm - (2 * marginMm) + gutterMm);
    final availH = math.max(0.0, sheetHeightMm - (2 * marginMm) + gutterMm);

    final colsNormal = math.max(0, (availW / (w + gutterMm)).floor());
    final rowsNormal = math.max(0, (availH / (h + gutterMm)).floor());
    final countNormal = colsNormal * rowsNormal;

    final colsRot = math.max(0, (availW / (h + gutterMm)).floor());
    final rowsRot = math.max(0, (availH / (w + gutterMm)).floor());
    final countRot = colsRot * rowsRot;

    final useRotated = countRot > countNormal;
    var cols = useRotated ? colsRot : colsNormal;
    var rows = useRotated ? rowsRot : rowsNormal;
    var count = math.max(countNormal, countRot);

    var rotated = useRotated;
    if (count == 0) {
      // Card fills or matches sheet edges (e.g. A4 card on A4 sheet): pack 1 per sheet cleanly.
      final normalIsOrientationMatch =
          (sheetWidthMm >= sheetHeightMm) == (itemWidthMm >= itemHeightMm);
      rotated = !normalIsOrientationMatch &&
          itemHeightMm <= sheetWidthMm + 0.5 &&
          itemWidthMm <= sheetHeightMm + 0.5;
      cols = 1;
      rows = 1;
      count = 1;
    }

    final cellW = rotated ? h : w;
    final cellH = rotated ? w : h;

    final usedW = (cols * cellW) + ((cols - 1) * gutterMm);
    final usedH = (rows * cellH) + ((rows - 1) * gutterMm);

    final startX = math.max(0.0, (sheetWidthMm - usedW) / 2.0);
    final startY = math.max(0.0, (sheetHeightMm - usedH) / 2.0);

    return GridImpositionPlan(
      columns: cols,
      rows: rows,
      totalCount: count,
      rotated: rotated,
      sheetWidthMm: sheetWidthMm,
      sheetHeightMm: sheetHeightMm,
      itemWidthMm: w,
      itemHeightMm: h,
      marginMm: marginMm,
      gutterMm: gutterMm,
      startXMm: startX,
      startYMm: startY,
    );
  }
}
