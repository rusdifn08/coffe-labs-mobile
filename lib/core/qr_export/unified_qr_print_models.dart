import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/review_studio/domain/print_imposition_math.dart';

export '../../features/review_studio/domain/print_imposition_math.dart';

/// Unified physical print size presets shared across all Caffee Labs QR Studios:
/// Live Brew (QR Meja), Waiters Call (Sticker QR), Google Review, and 3-in-1 QR.
enum UnifiedQrSizePreset {
  sticker70(
    code: 'STICKER_70X70',
    label: 'Stiker 7×7 cm',
    shortLabel: '7×7 cm',
    widthMm: 70.0,
    heightMm: 70.0,
  ),
  cr80Nfc(
    code: 'CARD_CR80_NFC',
    label: 'CR80 NFC (5.4×8.56)',
    shortLabel: 'CR80 NFC',
    widthMm: 54.0,
    heightMm: 85.6,
  ),
  cashier80x120(
    code: 'CASHIER_80X120',
    label: 'Kasir 8×12 cm',
    shortLabel: '8×12 cm',
    widthMm: 80.0,
    heightMm: 120.0,
  ),
  tentA6(
    code: 'TENT_A6_PORTRAIT',
    label: 'A6 (10.5×14.8)',
    shortLabel: 'A6 Port',
    widthMm: 105.0,
    heightMm: 148.0,
  ),
  tentA6Landscape(
    code: 'TENT_A6_LANDSCAPE',
    label: 'A6 Land (14.8×10.5)',
    shortLabel: 'A6 Land',
    widthMm: 148.0,
    heightMm: 105.0,
  ),
  a6Card4PerA4(
    code: 'A6_CARD_4_PER_A4',
    label: 'Kartu A6 (4 per Lembar A4)',
    shortLabel: 'A6 4/A4',
    widthMm: 105.0,
    heightMm: 148.0,
  ),
  displayA5(
    code: 'TENT_A5_PORTRAIT',
    label: 'A5 (14.8×21)',
    shortLabel: 'A5 Port',
    widthMm: 148.0,
    heightMm: 210.0,
  ),
  displayA5Landscape(
    code: 'TENT_A5_LANDSCAPE',
    label: 'A5 Land (21×14.8)',
    shortLabel: 'A5 Land',
    widthMm: 210.0,
    heightMm: 148.0,
  ),
  displayA4(
    code: 'DISPLAY_A4_PORTRAIT',
    label: 'A4 (21×29.7)',
    shortLabel: 'A4 Port',
    widthMm: 210.0,
    heightMm: 297.0,
  ),
  displayA4Landscape(
    code: 'DISPLAY_A4_LANDSCAPE',
    label: 'A4 Land (29.7×21)',
    shortLabel: 'A4 Land',
    widthMm: 297.0,
    heightMm: 210.0,
  ),
  counterWide(
    code: 'COUNTER_WIDE_BAR',
    label: 'Counter 20×9 cm',
    shortLabel: '20×9 cm',
    widthMm: 200.0,
    heightMm: 90.0,
  ),
  custom(
    code: 'CUSTOM_MM',
    label: 'Ukuran Custom',
    shortLabel: 'Custom',
    widthMm: 105.0,
    heightMm: 148.0,
  );

  final String code;
  final String label;
  final String shortLabel;
  final double widthMm;
  final double heightMm;

  const UnifiedQrSizePreset({
    required this.code,
    required this.label,
    required this.shortLabel,
    required this.widthMm,
    required this.heightMm,
  });

  static UnifiedQrSizePreset fromCode(String? code) {
    final normalized = (code ?? '').trim().toUpperCase();
    for (final preset in UnifiedQrSizePreset.values) {
      if (preset.code == normalized) return preset;
    }
    return switch (normalized) {
      'STANDEE_A6_105X148' => UnifiedQrSizePreset.tentA6,
      'STANDEE_A5_148X210' => UnifiedQrSizePreset.displayA5,
      'STANDEE_A4' ||
      'A4_PORTRAIT' ||
      'DISPLAY_A4' ||
      'A4' =>
        UnifiedQrSizePreset.displayA4,
      'A4_LANDSCAPE' => UnifiedQrSizePreset.displayA4Landscape,
      'CUSTOM_CM' => UnifiedQrSizePreset.custom,
      _ => UnifiedQrSizePreset.tentA6,
    };
  }

  /// Finds the closest matching standard preset for a millimeter dimension pair,
  /// falling back to [UnifiedQrSizePreset.custom].
  static UnifiedQrSizePreset matchDimensions(double wMm, double hMm) {
    for (final preset in UnifiedQrSizePreset.values) {
      if (preset == UnifiedQrSizePreset.custom) continue;
      if ((preset.widthMm - wMm).abs() < 0.6 &&
          (preset.heightMm - hMm).abs() < 0.6) {
        return preset;
      }
    }
    return UnifiedQrSizePreset.custom;
  }
}

/// Canonical physical dimension, DPI, bleed, and sheet imposition config
/// synchronized across all 4 Caffee Labs QR studios.
class UnifiedQrPrintConfig {
  static const double minDimensionMm = 35.0;
  static const double maxDimensionMm = 420.0;

  final UnifiedQrSizePreset sizePreset;
  final double widthMm;
  final double heightMm;
  final bool includeBleedAndCropMarks;
  final SheetPaperFormat sheetPaper;

  const UnifiedQrPrintConfig({
    this.sizePreset = UnifiedQrSizePreset.tentA6,
    this.widthMm = 105.0,
    this.heightMm = 148.0,
    this.includeBleedAndCropMarks = true,
    this.sheetPaper = SheetPaperFormat.a4,
  });

  double get widthCm => widthMm / 10.0;
  double get heightCm => heightMm / 10.0;

  double get aspectRatio =>
      math.max(35.0, widthMm) / math.max(35.0, heightMm);

  bool get isLandscape => widthMm > heightMm * 1.05;

  bool get isSquare =>
      (widthMm - heightMm).abs() / math.max(1.0, math.max(widthMm, heightMm)) <
      0.08;

  int get pixelWidth300Dpi => PrintImpositionMath.mmToPixels300Dpi(widthMm);
  int get pixelHeight300Dpi => PrintImpositionMath.mmToPixels300Dpi(heightMm);

  double get estimatedQrWidthMm =>
      PrintImpositionMath.estimateQrPhysicalWidthMm(
        widthMm: widthMm,
        heightMm: heightMm,
        isDoubleSidedMiniCard: false,
      );

  bool get isBelowSafeScanSize => PrintImpositionMath.isBelowSafeScanSize(
        widthMm: widthMm,
        heightMm: heightMm,
        isDoubleSidedMiniCard: false,
      );

  GridImpositionPlan impositionPlan([SheetPaperFormat? format]) {
    final target = format ?? sheetPaper;
    return PrintImpositionMath.computeAutoImposition(
      itemWidthMm: widthMm,
      itemHeightMm: heightMm,
      sheetWidthMm: target.widthMm,
      sheetHeightMm: target.heightMm,
    );
  }

  String get formattedDimensionsCm =>
      '${_fmtCm(widthMm)} × ${_fmtCm(heightMm)} cm';

  String get formatted300DpiPx => '$pixelWidth300Dpi×$pixelHeight300Dpi px';

  static String _fmtCm(double mm) {
    final cm = mm / 10.0;
    if ((cm - cm.roundToDouble()).abs() < 0.01) {
      return cm.toStringAsFixed(0);
    }
    return cm.toStringAsFixed(1);
  }

  UnifiedQrPrintConfig copyWith({
    UnifiedQrSizePreset? sizePreset,
    double? widthMm,
    double? heightMm,
    bool? includeBleedAndCropMarks,
    SheetPaperFormat? sheetPaper,
  }) {
    final safeW = (widthMm ?? this.widthMm).clamp(
      minDimensionMm,
      maxDimensionMm,
    );
    final safeH = (heightMm ?? this.heightMm).clamp(
      minDimensionMm,
      maxDimensionMm,
    );
    return UnifiedQrPrintConfig(
      sizePreset: sizePreset ?? this.sizePreset,
      widthMm: double.parse(safeW.toStringAsFixed(1)),
      heightMm: double.parse(safeH.toStringAsFixed(1)),
      includeBleedAndCropMarks:
          includeBleedAndCropMarks ?? this.includeBleedAndCropMarks,
      sheetPaper: sheetPaper ?? this.sheetPaper,
    );
  }

  UnifiedQrPrintConfig withPreset(UnifiedQrSizePreset preset) {
    if (preset == UnifiedQrSizePreset.custom) {
      return copyWith(sizePreset: preset);
    }
    return copyWith(
      sizePreset: preset,
      widthMm: preset.widthMm,
      heightMm: preset.heightMm,
    );
  }

  UnifiedQrPrintConfig swapOrientation() {
    final newW = heightMm;
    final newH = widthMm;
    return copyWith(
      sizePreset: UnifiedQrSizePreset.matchDimensions(newW, newH),
      widthMm: newW,
      heightMm: newH,
    );
  }

  Map<String, dynamic> toJson() => {
        'sizePreset': sizePreset.code,
        'widthMm': widthMm,
        'heightMm': heightMm,
        'includeBleedAndCropMarks': includeBleedAndCropMarks,
        'sheetPaper': sheetPaper.name,
      };

  factory UnifiedQrPrintConfig.fromJson(Map<String, dynamic> json) {
    final preset = UnifiedQrSizePreset.fromCode(
      json['sizePreset']?.toString(),
    );
    final wMm = (json['widthMm'] as num?)?.toDouble() ?? preset.widthMm;
    final hMm = (json['heightMm'] as num?)?.toDouble() ?? preset.heightMm;
    final sheetName = json['sheetPaper']?.toString();
    final sheet = SheetPaperFormat.values.firstWhere(
      (s) => s.name == sheetName,
      orElse: () => SheetPaperFormat.a4,
    );
    return UnifiedQrPrintConfig(
      sizePreset: preset,
      widthMm: wMm.clamp(minDimensionMm, maxDimensionMm),
      heightMm: hMm.clamp(minDimensionMm, maxDimensionMm),
      includeBleedAndCropMarks:
          json['includeBleedAndCropMarks'] as bool? ?? true,
      sheetPaper: sheet,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UnifiedQrPrintConfig &&
        other.sizePreset == sizePreset &&
        (other.widthMm - widthMm).abs() < 0.05 &&
        (other.heightMm - heightMm).abs() < 0.05 &&
        other.includeBleedAndCropMarks == includeBleedAndCropMarks &&
        other.sheetPaper == sheetPaper;
  }

  @override
  int get hashCode => Object.hash(
        sizePreset,
        widthMm.toStringAsFixed(1),
        heightMm.toStringAsFixed(1),
        includeBleedAndCropMarks,
        sheetPaper,
      );
}

final unifiedQrPrintProvider =
    NotifierProvider<UnifiedQrPrintNotifier, UnifiedQrPrintConfig>(
  UnifiedQrPrintNotifier.new,
);

/// Shared Riverpod controller keeping physical QR card dimensions, bleed, and
/// imposition paper synchronized across Live Brew, Waiters Call, Google Review,
/// and 3-in-1 QR studios.
class UnifiedQrPrintNotifier extends Notifier<UnifiedQrPrintConfig> {
  static const String _prefsKey = 'unified_qr_print_config_v1';
  bool _disposed = false;

  @override
  UnifiedQrPrintConfig build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    _restoreSaved();
    return const UnifiedQrPrintConfig();
  }

  Future<void> _restoreSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty || _disposed) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      state = UnifiedQrPrintConfig.fromJson(decoded);
    } catch (_) {
      // Ignore corrupt preferences in headless tests or fresh installs.
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(state.toJson()));
    } catch (_) {
      // Safe no-op in headless/test environments.
    }
  }

  void selectPreset(UnifiedQrSizePreset preset) {
    final next = state.withPreset(preset);
    if (next == state) return;
    state = next;
    _persist();
  }

  void setCustomSizeCm({
    required double widthCm,
    required double heightCm,
  }) {
    setCustomSizeMm(
      widthMm: widthCm * 10.0,
      heightMm: heightCm * 10.0,
      preset: UnifiedQrSizePreset.custom,
    );
  }

  void setCustomSizeMm({
    required double widthMm,
    required double heightMm,
    UnifiedQrSizePreset? preset,
  }) {
    final next = state.copyWith(
      sizePreset: preset ?? UnifiedQrSizePreset.matchDimensions(widthMm, heightMm),
      widthMm: widthMm,
      heightMm: heightMm,
    );
    if (next == state) return;
    state = next;
    _persist();
  }

  void swapOrientation() {
    final next = state.swapOrientation();
    if (next == state) return;
    state = next;
    _persist();
  }

  void setBleedAndCropMarks(bool enabled) {
    final next = state.copyWith(includeBleedAndCropMarks: enabled);
    if (next == state) return;
    state = next;
    _persist();
  }

  void setSheetPaper(SheetPaperFormat sheet) {
    final next = state.copyWith(sheetPaper: sheet);
    if (next == state) return;
    state = next;
    _persist();
  }

  /// Safely synchronizes state from an existing feature studio controller
  /// without emitting duplicate updates.
  void syncFromExternal({
    required double widthMm,
    required double heightMm,
    bool? includeBleedAndCropMarks,
    SheetPaperFormat? sheetPaper,
    UnifiedQrSizePreset? preset,
  }) {
    final next = state.copyWith(
      sizePreset: preset ?? UnifiedQrSizePreset.matchDimensions(widthMm, heightMm),
      widthMm: widthMm,
      heightMm: heightMm,
      includeBleedAndCropMarks: includeBleedAndCropMarks,
      sheetPaper: sheetPaper,
    );
    if (next == state) return;
    state = next;
    _persist();
  }
}
