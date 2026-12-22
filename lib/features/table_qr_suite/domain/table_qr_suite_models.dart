import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../review_studio/domain/print_imposition_math.dart';
import '../../waiter_call/domain/waiter_call_models.dart';

/// The 3 unified QR modules that can be printed together in a single table card.
enum TableQrKind {
  liveBrew(
    code: 'live_brew',
    label: 'Live Brew',
    badgeText: 'BREW',
    defaultTitle: 'Live Brew',
    defaultCaption: 'Lihat resep & seduh live',
    defaultColorHex: 0xFFD4A373,
  ),
  waiterCall(
    code: 'waiter_call',
    label: 'Panggil Waiters',
    badgeText: 'BELL',
    defaultTitle: 'Panggil Waiters',
    defaultCaption: 'Tekan bel meja real-time',
    defaultColorHex: 0xFFDC2626,
  ),
  googleReview(
    code: 'google_review',
    label: 'Google Review',
    badgeText: '5-STAR',
    defaultTitle: 'Google Review',
    defaultCaption: 'Beri ulasan bintang 5',
    defaultColorHex: 0xFF2563EB,
  );

  final String code;
  final String label;
  final String badgeText;
  final String defaultTitle;
  final String defaultCaption;
  final int defaultColorHex;

  const TableQrKind({
    required this.code,
    required this.label,
    required this.badgeText,
    required this.defaultTitle,
    required this.defaultCaption,
    required this.defaultColorHex,
  });

  Color get defaultAccentColor => Color(defaultColorHex);

  static TableQrKind fromCode(String? code) {
    for (final v in values) {
      if (v.code == code) return v;
    }
    return TableQrKind.waiterCall;
  }
}

/// 6 curated architectural themes shared 1:1 between Flutter preview & vector PDF.
enum TableQrSuiteTheme {
  darkAcrylicGold(
    code: 'dark_acrylic_gold',
    label: 'Dark Acrylic',
    subtitle: 'Elegan matte hitam + emas',
    isDark: true,
    bgColorHex: 0xFF171311,
    surfaceColorHex: 0xFF241E1B,
    accentColorHex: 0xFFD4A373,
    textColorHex: 0xFFFAF6F0,
    mutedColorHex: 0xFFD5C5B4,
    borderColorHex: 0xFF4A3B31,
  ),
  creamMinimalist(
    code: 'cream_minimalist',
    label: 'Cream Editorial',
    subtitle: 'Kafe slow bar modern',
    isDark: false,
    bgColorHex: 0xFFFAF6F0,
    surfaceColorHex: 0xFFFFFFFF,
    accentColorHex: 0xFF5C3A21,
    textColorHex: 0xFF2C1810,
    mutedColorHex: 0xFF7B6554,
    borderColorHex: 0xFFE3D5C5,
  ),
  walnutWood(
    code: 'walnut_wood',
    label: 'Walnut Craft',
    subtitle: 'Hangat ala kayu panggang',
    isDark: true,
    bgColorHex: 0xFF2D1B12,
    surfaceColorHex: 0xFF3C2519,
    accentColorHex: 0xFFE8BE88,
    textColorHex: 0xFFFDF8F2,
    mutedColorHex: 0xFFDEC6AF,
    borderColorHex: 0xFF5D3D2C,
  ),
  emeraldBotanical(
    code: 'emerald_botanical',
    label: 'Emerald Bistro',
    subtitle: 'Botanical hijau premium',
    isDark: true,
    bgColorHex: 0xFF0F2921,
    surfaceColorHex: 0xFF17372D,
    accentColorHex: 0xFF86EFAC,
    textColorHex: 0xFFF2FBF7,
    mutedColorHex: 0xFFB8DFCD,
    borderColorHex: 0xFF285546,
  ),
  cleanWhiteMono(
    code: 'clean_white_mono',
    label: 'Clean Mono',
    subtitle: 'Putih bersih kontras tinggi',
    isDark: false,
    bgColorHex: 0xFFFFFFFF,
    surfaceColorHex: 0xFFF6F6F7,
    accentColorHex: 0xFF111827,
    textColorHex: 0xFF111827,
    mutedColorHex: 0xFF6B7280,
    borderColorHex: 0xFFD1D5DB,
  ),
  terracottaEspresso(
    code: 'terracotta_espresso',
    label: 'Terracotta',
    subtitle: 'Roastery hangat & vibrant',
    isDark: false,
    bgColorHex: 0xFFFCF3EC,
    surfaceColorHex: 0xFFFFFFFF,
    accentColorHex: 0xFFC2410C,
    textColorHex: 0xFF3E1F13,
    mutedColorHex: 0xFF8C5A46,
    borderColorHex: 0xFFF0D0BC,
  ),
  matchaEditorial(
    code: 'matcha_editorial',
    label: 'Matcha Green',
    subtitle: 'Botanik lembut slow bar',
    isDark: false,
    bgColorHex: 0xFFF0F7F1,
    surfaceColorHex: 0xFFFFFFFF,
    accentColorHex: 0xFF2D6A4F,
    textColorHex: 0xFF143628,
    mutedColorHex: 0xFF52796F,
    borderColorHex: 0xFFCFE4D4,
  ),
  midnightIndigo(
    code: 'midnight_indigo',
    label: 'Midnight Sky',
    subtitle: 'Gelap modern & biru cerah',
    isDark: true,
    bgColorHex: 0xFF0F172A,
    surfaceColorHex: 0xFF1E293B,
    accentColorHex: 0xFF38BDF8,
    textColorHex: 0xFFF8FAFC,
    mutedColorHex: 0xFFCBD5E1,
    borderColorHex: 0xFF334155,
  ),
  blushRoseCafe(
    code: 'blush_rose',
    label: 'Rose Boutique',
    subtitle: 'Dessert bar & pastry hangat',
    isDark: false,
    bgColorHex: 0xFFFFF5F7,
    surfaceColorHex: 0xFFFFFFFF,
    accentColorHex: 0xFFBE185D,
    textColorHex: 0xFF4A152B,
    mutedColorHex: 0xFF9D4B6C,
    borderColorHex: 0xFFFBCFE8,
  ),
  nordicSlateLight(
    code: 'nordic_slate',
    label: 'Nordic Teal',
    subtitle: 'Minimalist skandinavia rapi',
    isDark: false,
    bgColorHex: 0xFFF8FAFC,
    surfaceColorHex: 0xFFFFFFFF,
    accentColorHex: 0xFF0F766E,
    textColorHex: 0xFF0F172A,
    mutedColorHex: 0xFF475569,
    borderColorHex: 0xFFCBD5E1,
  );

  final String code;
  final String label;
  final String subtitle;
  final bool isDark;
  final int bgColorHex;
  final int surfaceColorHex;
  final int accentColorHex;
  final int textColorHex;
  final int mutedColorHex;
  final int borderColorHex;

  const TableQrSuiteTheme({
    required this.code,
    required this.label,
    required this.subtitle,
    required this.isDark,
    required this.bgColorHex,
    required this.surfaceColorHex,
    required this.accentColorHex,
    required this.textColorHex,
    required this.mutedColorHex,
    required this.borderColorHex,
  });

  Color get bgColor => Color(bgColorHex);
  Color get surfaceColor => Color(surfaceColorHex);
  Color get accentColor => Color(accentColorHex);
  Color get textColor => Color(textColorHex);
  Color get mutedColor => Color(mutedColorHex);
  Color get borderColor => Color(borderColorHex);

  static TableQrSuiteTheme fromCode(String? code) {
    for (final v in values) {
      if (v.code == code) return v;
    }
    return TableQrSuiteTheme.darkAcrylicGold;
  }
}

/// 3 layout arrangements so 3 QRs fit comfortably inside landscape, portrait, square, or tower sizes.
enum TableQrLayoutArrangement {
  threeColumnsHorizontal(
    code: 'three_columns',
    label: '3 Kolom Sejajar',
    description: 'Paling ideal untuk Tent Landscape & Counter Bar',
  ),
  oneFeaturedTwoSecondary(
    code: 'featured_plus_two',
    label: '1 Utama + 2 Sekunder',
    description: '1 QR besar di atas + 2 QR sejajar di bawah (A5/A6 Portrait)',
  ),
  verticalCompactStack(
    code: 'vertical_stack',
    label: '3 Baris Vertikal',
    description: 'Rapi untuk Slim Tower & area meja sempit',
  );

  final String code;
  final String label;
  final String description;

  const TableQrLayoutArrangement({
    required this.code,
    required this.label,
    required this.description,
  });

  static TableQrLayoutArrangement fromCode(String? code) {
    for (final v in values) {
      if (v.code == code) return v;
    }
    return TableQrLayoutArrangement.threeColumnsHorizontal;
  }
}

/// Physical print presets calibrated in millimeters.
enum TableQrPrintSizePreset {
  tentA5Landscape(
    code: 'tent_a5_landscape',
    label: 'Table Tent A5 Landscape',
    shortLabel: 'A5 Land',
    widthMm: 210,
    heightMm: 148,
    recommendedArrangement: TableQrLayoutArrangement.threeColumnsHorizontal,
  ),
  tentA5Portrait(
    code: 'tent_a5_portrait',
    label: 'Standee A5 Portrait',
    shortLabel: 'A5 Port',
    widthMm: 148,
    heightMm: 210,
    recommendedArrangement: TableQrLayoutArrangement.oneFeaturedTwoSecondary,
  ),
  tentA6Portrait(
    code: 'tent_a6_portrait',
    label: 'Standee A6 Portrait',
    shortLabel: 'A6 Port',
    widthMm: 105,
    heightMm: 148,
    recommendedArrangement: TableQrLayoutArrangement.oneFeaturedTwoSecondary,
  ),
  tentA6Landscape(
    code: 'tent_a6_landscape',
    label: 'Table Tent A6 Landscape',
    shortLabel: 'A6 Land',
    widthMm: 148,
    heightMm: 105,
    recommendedArrangement: TableQrLayoutArrangement.threeColumnsHorizontal,
  ),
  a6Card4PerA4(
    code: 'a6_card_4_per_a4',
    label: 'Kartu A6 (4 per Lembar A4)',
    shortLabel: 'A6 4/A4',
    widthMm: 105,
    heightMm: 148,
    recommendedArrangement: TableQrLayoutArrangement.oneFeaturedTwoSecondary,
  ),
  counterWideBar(
    code: 'counter_wide_bar',
    label: 'Counter Acrylic Wide',
    shortLabel: 'Counter',
    widthMm: 200,
    heightMm: 90,
    recommendedArrangement: TableQrLayoutArrangement.threeColumnsHorizontal,
  ),
  squareSticker120(
    code: 'square_120',
    label: 'Stiker Meja Square 12×12 cm',
    shortLabel: '12×12 cm',
    widthMm: 120,
    heightMm: 120,
    recommendedArrangement: TableQrLayoutArrangement.oneFeaturedTwoSecondary,
  ),
  slimTowerTent(
    code: 'slim_tower',
    label: 'Slim Tower Tent 9×18 cm',
    shortLabel: 'Tower 9×18',
    widthMm: 90,
    heightMm: 180,
    recommendedArrangement: TableQrLayoutArrangement.verticalCompactStack,
  ),
  a4Portrait(
    code: 'a4_portrait',
    label: 'Poster / Standee A4 Portrait (21×29.7 cm)',
    shortLabel: 'A4 Port',
    widthMm: 210,
    heightMm: 297,
    recommendedArrangement: TableQrLayoutArrangement.oneFeaturedTwoSecondary,
  ),
  a4Landscape(
    code: 'a4_landscape',
    label: 'Poster / Standee A4 Landscape (29.7×21 cm)',
    shortLabel: 'A4 Land',
    widthMm: 297,
    heightMm: 210,
    recommendedArrangement: TableQrLayoutArrangement.threeColumnsHorizontal,
  ),
  custom(
    code: 'custom',
    label: 'Ukuran Custom (mm)',
    shortLabel: 'Custom',
    widthMm: 180,
    heightMm: 125,
    recommendedArrangement: TableQrLayoutArrangement.threeColumnsHorizontal,
  );

  final String code;
  final String label;
  final String shortLabel;
  final double widthMm;
  final double heightMm;
  final TableQrLayoutArrangement recommendedArrangement;

  const TableQrPrintSizePreset({
    required this.code,
    required this.label,
    required this.shortLabel,
    required this.widthMm,
    required this.heightMm,
    required this.recommendedArrangement,
  });

  static TableQrPrintSizePreset fromCode(String? code) {
    for (final v in values) {
      if (v.code == code) return v;
    }
    return TableQrPrintSizePreset.tentA5Landscape;
  }
}

class TableQrSeatItem {
  final String seatLabel;
  final String seatSlug;
  final String zoneArea;

  const TableQrSeatItem({
    required this.seatLabel,
    required this.seatSlug,
    this.zoneArea = 'Indoor',
  });

  factory TableQrSeatItem.fromNumber(int number, {String zoneArea = 'Indoor'}) {
    final padded = number.toString().padLeft(2, '0');
    return TableQrSeatItem(
      seatLabel: 'Meja $padded',
      seatSlug: 'meja-$padded',
      zoneArea: zoneArea,
    );
  }

  Map<String, dynamic> toJson() => {
        'seat_label': seatLabel,
        'seat_slug': seatSlug,
        'zone_area': zoneArea,
      };

  factory TableQrSeatItem.fromJson(Map<String, dynamic> json) {
    final label = json['seat_label']?.toString().trim() ?? 'Meja 01';
    final rawSlug = json['seat_slug']?.toString().trim() ?? '';
    return TableQrSeatItem(
      seatLabel: label.isEmpty ? 'Meja 01' : label,
      seatSlug: rawSlug.isEmpty ? sanitizeTableSlug(label) : sanitizeTableSlug(rawSlug),
      zoneArea: json['zone_area']?.toString().trim().isNotEmpty == true
          ? json['zone_area'].toString().trim()
          : 'Indoor',
    );
  }
}

String sanitizeTableSlug(String raw) {
  final cleaned = raw
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return cleaned.isEmpty ? 'meja-01' : cleaned;
}

String buildLiveBrewSeatUrl(String cafeSlug, String seatSlug) {
  final c = sanitizeTableSlug(cafeSlug);
  final s = sanitizeTableSlug(seatSlug);
  return 'https://brewingcoffee.vercel.app/livebrew/$c/$s';
}

class TableQrSuiteConfig {
  final String cafeDisplayName;
  final String cafeSlug;
  final String tagline;
  final String headlineText;
  final String footerNote;
  final String wifiSsid;
  final String wifiPassword;
  final String instagramHandle;
  final String? logoBase64;
  final TableQrSuiteTheme theme;
  final TableQrLayoutArrangement arrangement;
  final TableQrKind featuredQr;
  final String? customAccentHex;
  final List<TableQrKind> enabledQrs;

  final String liveBrewTitle;
  final String liveBrewCaption;
  final String? liveBrewCustomUrlOverride;

  final String waiterCallTitle;
  final String waiterCallCaption;
  final String? waiterCallCustomUrlOverride;

  final String googleReviewTitle;
  final String googleReviewCaption;
  final String googleReviewUrl;

  final List<TableQrSeatItem> seats;
  final int selectedSeatIndex;

  final TableQrPrintSizePreset sizePreset;
  final double widthMm;
  final double heightMm;
  final bool includeBleedCropMarks;
  final bool showWifiStrip;
  final bool showZoneBadge;
  final bool showFooterBranding;

  const TableQrSuiteConfig({
    this.cafeDisplayName = 'Caffee Labs Slow Bar',
    this.cafeSlug = 'caffee-labs',
    this.tagline = 'ALL-IN-ONE SMART TABLE EXPERIENCE',
    this.headlineText = 'Scan Sesuai Kebutuhan Meja Anda',
    this.footerNote = 'Terima kasih telah menikmati kopi bersama kami',
    this.wifiSsid = '',
    this.wifiPassword = '',
    this.instagramHandle = '@caffeelabs.id',
    this.logoBase64,
    this.theme = TableQrSuiteTheme.darkAcrylicGold,
    this.arrangement = TableQrLayoutArrangement.threeColumnsHorizontal,
    this.featuredQr = TableQrKind.waiterCall,
    this.customAccentHex,
    this.enabledQrs = const [
      TableQrKind.liveBrew,
      TableQrKind.waiterCall,
      TableQrKind.googleReview,
    ],
    this.liveBrewTitle = 'Live Brew',
    this.liveBrewCaption = 'Lihat resep & seduh live',
    this.liveBrewCustomUrlOverride,
    this.waiterCallTitle = 'Panggil Waiters',
    this.waiterCallCaption = 'Tekan bel meja real-time',
    this.waiterCallCustomUrlOverride,
    this.googleReviewTitle = 'Google Review',
    this.googleReviewCaption = 'Beri ulasan bintang 5',
    this.googleReviewUrl =
        'https://search.google.com/local/writereview?placeid=ChIJN1t_tDeuEmsRUsoyG83frY4',
    this.seats = const [
      TableQrSeatItem(
        seatLabel: 'Meja 01',
        seatSlug: 'meja-01',
        zoneArea: 'Indoor',
      ),
    ],
    this.selectedSeatIndex = 0,
    this.sizePreset = TableQrPrintSizePreset.tentA5Landscape,
    this.widthMm = 210.0,
    this.heightMm = 148.0,
    this.includeBleedCropMarks = true,
    this.showWifiStrip = true,
    this.showZoneBadge = true,
    this.showFooterBranding = true,
  });

  factory TableQrSuiteConfig.defaults() => const TableQrSuiteConfig();

  List<TableQrKind> get activeQrs =>
      enabledQrs.isEmpty ? const [TableQrKind.waiterCall] : enabledQrs;

  TableQrSeatItem get activeSeat {
    if (seats.isEmpty) {
      return const TableQrSeatItem(
        seatLabel: 'Meja 01',
        seatSlug: 'meja-01',
        zoneArea: 'Indoor',
      );
    }
    final safeIdx = selectedSeatIndex.clamp(0, seats.length - 1);
    return seats[safeIdx];
  }

  int get effectiveAccentColorValue {
    final raw = customAccentHex?.replaceAll('#', '').trim() ?? '';
    if (raw.length == 6) {
      final parsed = int.tryParse('FF$raw', radix: 16);
      if (parsed != null) return parsed;
    }
    return theme.accentColorHex;
  }

  Color get effectiveAccentColor => Color(effectiveAccentColorValue);

  double get aspectRatio => (widthMm / heightMm).clamp(0.42, 2.5);

  int get pixelWidth300Dpi => PrintImpositionMath.mmToPixels300Dpi(widthMm);
  int get pixelHeight300Dpi => PrintImpositionMath.mmToPixels300Dpi(heightMm);

  String urlFor(TableQrKind kind, {TableQrSeatItem? seat}) {
    final targetSeat = seat ?? activeSeat;
    switch (kind) {
      case TableQrKind.liveBrew:
        final custom = liveBrewCustomUrlOverride?.trim() ?? '';
        if (custom.startsWith('http://') || custom.startsWith('https://')) {
          return custom;
        }
        return buildLiveBrewSeatUrl(cafeSlug, targetSeat.seatSlug);
      case TableQrKind.waiterCall:
        final custom = waiterCallCustomUrlOverride?.trim() ?? '';
        if (custom.startsWith('http://') || custom.startsWith('https://')) {
          return custom;
        }
        return buildPublicWaiterCallUrl(cafeSlug, targetSeat.seatSlug);
      case TableQrKind.googleReview:
        final cleaned = googleReviewUrl.trim();
        if (cleaned.startsWith('http://') || cleaned.startsWith('https://')) {
          return cleaned;
        }
        return 'https://search.google.com/local/writereview?placeid=ChIJN1t_tDeuEmsRUsoyG83frY4';
    }
  }

  String titleFor(TableQrKind kind) {
    switch (kind) {
      case TableQrKind.liveBrew:
        return liveBrewTitle.trim().isEmpty ? kind.defaultTitle : liveBrewTitle;
      case TableQrKind.waiterCall:
        return waiterCallTitle.trim().isEmpty
            ? kind.defaultTitle
            : waiterCallTitle;
      case TableQrKind.googleReview:
        return googleReviewTitle.trim().isEmpty
            ? kind.defaultTitle
            : googleReviewTitle;
    }
  }

  String captionFor(TableQrKind kind) {
    switch (kind) {
      case TableQrKind.liveBrew:
        return liveBrewCaption.trim().isEmpty
            ? kind.defaultCaption
            : liveBrewCaption;
      case TableQrKind.waiterCall:
        return waiterCallCaption.trim().isEmpty
            ? kind.defaultCaption
            : waiterCallCaption;
      case TableQrKind.googleReview:
        return googleReviewCaption.trim().isEmpty
            ? kind.defaultCaption
            : googleReviewCaption;
    }
  }

  /// Estimates the smallest printed QR code side in millimeters for the current
  /// canvas size and layout arrangement so we can warn when < 22mm.
  double estimatedMinQrWidthMm() {
    final count = activeQrs.length;
    final usableW = math.max(24.0, widthMm - 16.0);
    final usableH = math.max(30.0, heightMm - 42.0);
    final landscape = widthMm > heightMm * 1.05;

    if (count == 1) {
      return landscape
          ? math.max(12.0, math.min(usableW * 0.44, usableH * 0.72))
          : math.max(12.0, math.min(usableW * 0.72, usableH * 0.62));
    }
    if (count == 2) {
      final useVerticalStack =
          arrangement == TableQrLayoutArrangement.verticalCompactStack ||
              (arrangement == TableQrLayoutArrangement.oneFeaturedTwoSecondary &&
                  heightMm >= widthMm);
      if (useVerticalStack) {
        final rowH = (usableH - 4.0) / 2;
        return math.max(10.0, math.min(rowH - 4.0, usableW * 0.44));
      }
      final colW = (usableW - 5.0) / 2;
      return math.max(10.0, math.min(colW - 5.0, usableH * 0.64));
    }

    switch (arrangement) {
      case TableQrLayoutArrangement.threeColumnsHorizontal:
        final gapTotal = math.max(0, count - 1) * 4.5;
        final colW = (usableW - gapTotal) / count;
        final byWidth = colW - 5.0;
        final byHeight = usableH * 0.62;
        return math.max(8.0, math.min(byWidth, byHeight));
      case TableQrLayoutArrangement.oneFeaturedTwoSecondary:
        final secondaryH = usableH * 0.44;
        final secondaryColW = (usableW - 5.0) / 2;
        return math.max(
          8.0,
          math.min(secondaryColW - 5.0, secondaryH - 13.0),
        );
      case TableQrLayoutArrangement.verticalCompactStack:
        final rowH = (usableH - math.max(0, count - 1) * 3.5) / count;
        return math.max(8.0, math.min(rowH - 4.0, usableW * 0.34));
    }
  }

  bool get isBelowSafeScanThreshold =>
      estimatedMinQrWidthMm() < PrintImpositionMath.minSafeQrWidthMm;

  GridImpositionPlan a4ImpositionPlan() =>
      PrintImpositionMath.computeAutoImposition(
        itemWidthMm: widthMm,
        itemHeightMm: heightMm,
        sheetWidthMm: SheetPaperFormat.a4.widthMm,
        sheetHeightMm: SheetPaperFormat.a4.heightMm,
      );

  GridImpositionPlan a3PlusImpositionPlan() =>
      PrintImpositionMath.computeAutoImposition(
        itemWidthMm: widthMm,
        itemHeightMm: heightMm,
        sheetWidthMm: SheetPaperFormat.a3Plus.widthMm,
        sheetHeightMm: SheetPaperFormat.a3Plus.heightMm,
      );

  TableQrSuiteConfig copyWith({
    String? cafeDisplayName,
    String? cafeSlug,
    String? tagline,
    String? headlineText,
    String? footerNote,
    String? wifiSsid,
    String? wifiPassword,
    String? instagramHandle,
    String? logoBase64,
    bool clearLogo = false,
    TableQrSuiteTheme? theme,
    TableQrLayoutArrangement? arrangement,
    TableQrKind? featuredQr,
    String? customAccentHex,
    bool clearCustomAccent = false,
    List<TableQrKind>? enabledQrs,
    String? liveBrewTitle,
    String? liveBrewCaption,
    String? liveBrewCustomUrlOverride,
    String? waiterCallTitle,
    String? waiterCallCaption,
    String? waiterCallCustomUrlOverride,
    String? googleReviewTitle,
    String? googleReviewCaption,
    String? googleReviewUrl,
    List<TableQrSeatItem>? seats,
    int? selectedSeatIndex,
    TableQrPrintSizePreset? sizePreset,
    double? widthMm,
    double? heightMm,
    bool? includeBleedCropMarks,
    bool? showWifiStrip,
    bool? showZoneBadge,
    bool? showFooterBranding,
  }) {
    return TableQrSuiteConfig(
      cafeDisplayName: cafeDisplayName ?? this.cafeDisplayName,
      cafeSlug: cafeSlug ?? this.cafeSlug,
      tagline: tagline ?? this.tagline,
      headlineText: headlineText ?? this.headlineText,
      footerNote: footerNote ?? this.footerNote,
      wifiSsid: wifiSsid ?? this.wifiSsid,
      wifiPassword: wifiPassword ?? this.wifiPassword,
      instagramHandle: instagramHandle ?? this.instagramHandle,
      logoBase64: clearLogo ? null : (logoBase64 ?? this.logoBase64),
      theme: theme ?? this.theme,
      arrangement: arrangement ?? this.arrangement,
      featuredQr: featuredQr ?? this.featuredQr,
      customAccentHex:
          clearCustomAccent ? null : (customAccentHex ?? this.customAccentHex),
      enabledQrs: enabledQrs ?? this.enabledQrs,
      liveBrewTitle: liveBrewTitle ?? this.liveBrewTitle,
      liveBrewCaption: liveBrewCaption ?? this.liveBrewCaption,
      liveBrewCustomUrlOverride:
          liveBrewCustomUrlOverride ?? this.liveBrewCustomUrlOverride,
      waiterCallTitle: waiterCallTitle ?? this.waiterCallTitle,
      waiterCallCaption: waiterCallCaption ?? this.waiterCallCaption,
      waiterCallCustomUrlOverride:
          waiterCallCustomUrlOverride ?? this.waiterCallCustomUrlOverride,
      googleReviewTitle: googleReviewTitle ?? this.googleReviewTitle,
      googleReviewCaption: googleReviewCaption ?? this.googleReviewCaption,
      googleReviewUrl: googleReviewUrl ?? this.googleReviewUrl,
      seats: seats ?? this.seats,
      selectedSeatIndex: selectedSeatIndex ?? this.selectedSeatIndex,
      sizePreset: sizePreset ?? this.sizePreset,
      widthMm: widthMm ?? this.widthMm,
      heightMm: heightMm ?? this.heightMm,
      includeBleedCropMarks:
          includeBleedCropMarks ?? this.includeBleedCropMarks,
      showWifiStrip: showWifiStrip ?? this.showWifiStrip,
      showZoneBadge: showZoneBadge ?? this.showZoneBadge,
      showFooterBranding: showFooterBranding ?? this.showFooterBranding,
    );
  }

  Map<String, dynamic> toJson() => {
        'cafe_display_name': cafeDisplayName,
        'cafe_slug': cafeSlug,
        'tagline': tagline,
        'headline_text': headlineText,
        'footer_note': footerNote,
        'wifi_ssid': wifiSsid,
        'wifi_password': wifiPassword,
        'instagram_handle': instagramHandle,
        'logo_base64': logoBase64,
        'theme': theme.code,
        'arrangement': arrangement.code,
        'featured_qr': featuredQr.code,
        'custom_accent_hex': customAccentHex,
        'enabled_qrs': activeQrs.map((e) => e.code).toList(),
        'live_brew_title': liveBrewTitle,
        'live_brew_caption': liveBrewCaption,
        'live_brew_custom_url': liveBrewCustomUrlOverride,
        'waiter_call_title': waiterCallTitle,
        'waiter_call_caption': waiterCallCaption,
        'waiter_call_custom_url': waiterCallCustomUrlOverride,
        'google_review_title': googleReviewTitle,
        'google_review_caption': googleReviewCaption,
        'google_review_url': googleReviewUrl,
        'seats': seats.map((s) => s.toJson()).toList(),
        'selected_seat_index': selectedSeatIndex,
        'size_preset': sizePreset.code,
        'width_mm': widthMm,
        'height_mm': heightMm,
        'include_bleed_crop_marks': includeBleedCropMarks,
        'show_wifi_strip': showWifiStrip,
        'show_zone_badge': showZoneBadge,
        'show_footer_branding': showFooterBranding,
      };

  String toJsonString() => jsonEncode(toJson());

  factory TableQrSuiteConfig.fromJson(Map<String, dynamic> json) {
    final rawQrs = json['enabled_qrs'];
    final parsedQrs = <TableQrKind>[];
    if (rawQrs is List) {
      for (final item in rawQrs) {
        final kind = TableQrKind.fromCode(item?.toString());
        if (!parsedQrs.contains(kind)) {
          parsedQrs.add(kind);
        }
      }
    }
    final rawSeats = json['seats'];
    final parsedSeats = <TableQrSeatItem>[];
    if (rawSeats is List) {
      for (final item in rawSeats) {
        if (item is Map) {
          parsedSeats.add(
            TableQrSeatItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawCafeName = json['cafe_display_name']?.toString().trim() ?? '';
    final sanitizedCafeName =
        (rawCafeName.isEmpty || rawCafeName.toLowerCase().contains('bisnis123'))
            ? 'Caffee Labs Slow Bar'
            : rawCafeName;
    final rawCafeSlug = json['cafe_slug']?.toString().trim() ?? '';
    final sanitizedCafeSlug =
        (rawCafeSlug.isEmpty || rawCafeSlug.toLowerCase().contains('bisnis123'))
            ? (sanitizedCafeName == 'Caffee Labs Slow Bar'
                ? 'caffee-labs'
                : sanitizeTableSlug(sanitizedCafeName))
            : rawCafeSlug;

    return TableQrSuiteConfig(
      cafeDisplayName: sanitizedCafeName,
      cafeSlug: sanitizedCafeSlug,
      tagline: json['tagline']?.toString() ??
          'ALL-IN-ONE SMART TABLE EXPERIENCE',
      headlineText: json['headline_text']?.toString() ??
          'Scan Sesuai Kebutuhan Meja Anda',
      footerNote: json['footer_note']?.toString() ??
          'Terima kasih telah menikmati kopi bersama kami',
      wifiSsid: json['wifi_ssid']?.toString() ?? '',
      wifiPassword: json['wifi_password']?.toString() ?? '',
      instagramHandle:
          json['instagram_handle']?.toString() ?? '@caffeelabs.id',
      logoBase64: json['logo_base64']?.toString(),
      theme: TableQrSuiteTheme.fromCode(json['theme']?.toString()),
      arrangement:
          TableQrLayoutArrangement.fromCode(json['arrangement']?.toString()),
      featuredQr: TableQrKind.fromCode(json['featured_qr']?.toString()),
      customAccentHex: json['custom_accent_hex']?.toString(),
      enabledQrs: parsedQrs.isEmpty
          ? const [
              TableQrKind.liveBrew,
              TableQrKind.waiterCall,
              TableQrKind.googleReview,
            ]
          : parsedQrs,
      liveBrewTitle: json['live_brew_title']?.toString() ?? 'Live Brew',
      liveBrewCaption: json['live_brew_caption']?.toString() ??
          'Lihat resep & seduh live',
      liveBrewCustomUrlOverride: json['live_brew_custom_url']?.toString(),
      waiterCallTitle:
          json['waiter_call_title']?.toString() ?? 'Panggil Waiters',
      waiterCallCaption: json['waiter_call_caption']?.toString() ??
          'Tekan bel meja real-time',
      waiterCallCustomUrlOverride: json['waiter_call_custom_url']?.toString(),
      googleReviewTitle:
          json['google_review_title']?.toString() ?? 'Google Review',
      googleReviewCaption: json['google_review_caption']?.toString() ??
          'Beri ulasan bintang 5',
      googleReviewUrl: json['google_review_url']?.toString().isNotEmpty == true
          ? json['google_review_url'].toString()
          : 'https://search.google.com/local/writereview?placeid=ChIJN1t_tDeuEmsRUsoyG83frY4',
      seats: parsedSeats.isEmpty
          ? const [
              TableQrSeatItem(
                seatLabel: 'Meja 01',
                seatSlug: 'meja-01',
                zoneArea: 'Indoor',
              ),
            ]
          : parsedSeats,
      selectedSeatIndex: (json['selected_seat_index'] as num?)?.toInt() ?? 0,
      sizePreset:
          TableQrPrintSizePreset.fromCode(json['size_preset']?.toString()),
      widthMm: ((json['width_mm'] as num?)?.toDouble() ?? 210.0)
          .clamp(60.0, 420.0),
      heightMm: ((json['height_mm'] as num?)?.toDouble() ?? 148.0)
          .clamp(60.0, 594.0),
      includeBleedCropMarks:
          json['include_bleed_crop_marks'] as bool? ?? true,
      showWifiStrip: json['show_wifi_strip'] as bool? ?? true,
      showZoneBadge: json['show_zone_badge'] as bool? ?? true,
      showFooterBranding: json['show_footer_branding'] as bool? ?? true,
    );
  }
}
