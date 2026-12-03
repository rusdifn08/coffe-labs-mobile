import 'dart:ui';

import 'print_imposition_math.dart';

enum ReviewCardTemplateKind {
  googleQuadFrame(
    dbValue: 'GOOGLE_QUAD_FRAME',
    titleId: 'Bingkai 4-Warna Google',
    titleEn: 'Google 4-Color Frame',
    subtitleId: 'Paling populer • Ikon G, 5 bintang & SN',
    subtitleEn: 'Most popular • G badge, 5 stars & SN',
  ),
  minimalistNfcCard(
    dbValue: 'MINIMALIST_NFC_CARD',
    titleId: 'Kartu NFC 2-Sisi CR80',
    titleEn: '2-Sided CR80 NFC Card',
    subtitleId: 'Sisi depan & belakang elegan siap tap/scan',
    subtitleEn: 'Sleek front & back PVC/NFC tap card',
  ),
  espressoLuxuryDark(
    dbValue: 'ESPRESSO_LUXURY_DARK',
    titleId: 'Espresso Gold Premium',
    titleEn: 'Espresso Gold Luxury',
    subtitleId: 'Slow-bar gelap dengan quiet zone putih kontras',
    subtitleEn: 'Dark roast theme with high-contrast QR zone',
  ),
  cafeTableCombo(
    dbValue: 'CAFE_TABLE_COMBO',
    titleId: 'Standee Meja + Wi-Fi',
    titleEn: 'Table Standee + Wi-Fi',
    subtitleId: 'Ulasan Google + Wi-Fi kafe & Instagram',
    subtitleEn: 'Google Review + Cafe Wi-Fi & Instagram',
  ),
  matchaEditorial(
    dbValue: 'MATCHA_EDITORIAL',
    titleId: 'Matcha Botanik Light',
    titleEn: 'Matcha Botanical Light',
    subtitleId: 'Nuansa hijau sage & krem bersih untuk slow bar',
    subtitleEn: 'Soft sage & cream look tailored for slow bars',
  ),
  royalNavyGold(
    dbValue: 'ROYAL_NAVY_GOLD',
    titleId: 'Navy Brass Luxury',
    titleEn: 'Navy Brass Luxury',
    subtitleId: 'Biru tengah malam berkelas dengan bingkai emas',
    subtitleEn: 'Midnight navy card with crisp warm gold frame',
  ),
  terracottaRoastery(
    dbValue: 'TERRACOTTA_ROASTERY',
    titleId: 'Terracotta Roastery',
    titleEn: 'Terracotta Roastery',
    subtitleId: 'Aksen terakota hangat ala roastery spesialti',
    subtitleEn: 'Warm terracotta specialty roastery palette',
  );

  const ReviewCardTemplateKind({
    required this.dbValue,
    required this.titleId,
    required this.titleEn,
    required this.subtitleId,
    required this.subtitleEn,
  });

  final String dbValue;
  final String titleId;
  final String titleEn;
  final String subtitleId;
  final String subtitleEn;

  String localizedTitle(bool isEn) => isEn ? titleEn : titleId;
  String localizedSubtitle(bool isEn) => isEn ? subtitleEn : subtitleId;

  static ReviewCardTemplateKind fromDb(String? raw) {
    final key = raw?.trim().toUpperCase() ?? '';
    for (final v in values) {
      if (v.dbValue == key) return v;
    }
    return ReviewCardTemplateKind.googleQuadFrame;
  }
}

enum ReviewQrRoutingMode {
  directGoogleReview(dbValue: 'DIRECT_GOOGLE_REVIEW'),
  trackedShortRedirect(dbValue: 'TRACKED_SHORT_REDIRECT');

  const ReviewQrRoutingMode({required this.dbValue});
  final String dbValue;

  static ReviewQrRoutingMode fromDb(String? raw) {
    if (raw?.trim().toUpperCase() == 'TRACKED_SHORT_REDIRECT') {
      return ReviewQrRoutingMode.trackedShortRedirect;
    }
    return ReviewQrRoutingMode.directGoogleReview;
  }
}

enum ReviewCardSide { front, back }

enum ReviewSizePreset {
  sticker70(
    code: 'STICKER_70X70',
    labelId: 'Stiker 7×7 cm',
    labelEn: 'Sticker 7×7 cm',
    widthMm: 70.0,
    heightMm: 70.0,
  ),
  cardCr80(
    code: 'CARD_CR80',
    labelId: 'CR80 NFC (5.4×8.56)',
    labelEn: 'CR80 NFC (5.4×8.56)',
    widthMm: 54.0,
    heightMm: 85.6,
  ),
  cashier80x120(
    code: 'CASHIER_80X120',
    labelId: 'Kasir 8×12 cm',
    labelEn: 'Cashier 8×12 cm',
    widthMm: 80.0,
    heightMm: 120.0,
  ),
  standeeA6(
    code: 'STANDEE_A6',
    labelId: 'A6 (10.5×14.8)',
    labelEn: 'A6 (10.5×14.8)',
    widthMm: 105.0,
    heightMm: 148.0,
  ),
  standeeA5(
    code: 'STANDEE_A5',
    labelId: 'A5 (14.8×21.0)',
    labelEn: 'A5 (14.8×21.0)',
    widthMm: 148.0,
    heightMm: 210.0,
  ),
  standeeA4(
    code: 'STANDEE_A4',
    labelId: 'A4 (21.0×29.7)',
    labelEn: 'A4 (21.0×29.7)',
    widthMm: 210.0,
    heightMm: 297.0,
  ),
  custom(
    code: 'CUSTOM',
    labelId: 'Ukuran Custom',
    labelEn: 'Custom Size',
    widthMm: 100.0,
    heightMm: 140.0,
  );

  const ReviewSizePreset({
    required this.code,
    required this.labelId,
    required this.labelEn,
    required this.widthMm,
    required this.heightMm,
  });

  final String code;
  final String labelId;
  final String labelEn;
  final double widthMm;
  final double heightMm;

  String localizedLabel(bool isEn) => isEn ? labelEn : labelId;

  static ReviewSizePreset fromCode(String? raw) {
    final key = raw?.trim().toUpperCase() ?? '';
    for (final v in values) {
      if (v.code == key) return v;
    }
    return ReviewSizePreset.standeeA6;
  }
}

class ResolvedGooglePlace {
  final String cafeName;
  final String placeId;
  final String? cid;
  final String directReviewUrl;
  final String canonicalMapsUrl;
  final double? latitude;
  final double? longitude;
  final double? rating;
  final int? reviewsCount;
  final String confidence;
  final String sourceTier;

  const ResolvedGooglePlace({
    required this.cafeName,
    required this.placeId,
    this.cid,
    required this.directReviewUrl,
    required this.canonicalMapsUrl,
    this.latitude,
    this.longitude,
    this.rating,
    this.reviewsCount,
    required this.confidence,
    required this.sourceTier,
  });

  factory ResolvedGooglePlace.fromJson(Map<String, dynamic> json) {
    return ResolvedGooglePlace(
      cafeName: json['cafe_name']?.toString() ?? 'Coffee Shop Anda',
      placeId: json['place_id']?.toString() ?? '',
      cid: json['cid']?.toString(),
      directReviewUrl: json['direct_review_url']?.toString() ?? '',
      canonicalMapsUrl: json['canonical_maps_url']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      rating: (json['rating'] as num?)?.toDouble(),
      reviewsCount: (json['reviews_count'] as num?)?.toInt(),
      confidence: json['confidence']?.toString() ?? 'exact_place_id',
      sourceTier: json['source_tier']?.toString() ?? 'backend',
    );
  }
}

class ReviewStudioCardConfig {
  final String? id;
  final String cafeDisplayName;
  final String originalMapsUrl;
  final String resolvedPlaceId;
  final String? resolvedCid;
  final String directReviewUrl;
  final String? shortCode;
  final String? trackedShortUrl;
  final String serialNumber;
  final ReviewQrRoutingMode routingMode;
  final ReviewCardTemplateKind templateKind;
  final ReviewSizePreset sizePreset;
  final double widthMm;
  final double heightMm;
  final bool includeBleedCropMarks;
  final String languageCode;
  final String headlineText;
  final String subtitleText;
  final String ctaScanText;
  final bool showSerialNumber;
  final bool showNfcBadge;
  final String accentHex;
  final String wifiSsid;
  final String wifiPassword;
  final String instagramHandle;
  final double? initialGoogleRating;
  final int? initialReviewsCount;
  final int totalScansCount;

  const ReviewStudioCardConfig({
    this.id,
    required this.cafeDisplayName,
    required this.originalMapsUrl,
    required this.resolvedPlaceId,
    this.resolvedCid,
    required this.directReviewUrl,
    this.shortCode,
    this.trackedShortUrl,
    required this.serialNumber,
    this.routingMode = ReviewQrRoutingMode.directGoogleReview,
    this.templateKind = ReviewCardTemplateKind.googleQuadFrame,
    this.sizePreset = ReviewSizePreset.standeeA6,
    this.widthMm = 105.0,
    this.heightMm = 148.0,
    this.includeBleedCropMarks = true,
    this.languageCode = 'id',
    this.headlineText = 'Bantu Kami Dengan',
    this.subtitleText = 'Arahkan kamera HP Anda ke kode QR untuk ulasan',
    this.ctaScanText = 'SCAN QR',
    this.showSerialNumber = true,
    this.showNfcBadge = true,
    this.accentHex = '#D4A373',
    this.wifiSsid = '',
    this.wifiPassword = '',
    this.instagramHandle = '@coffeelabs.id',
    this.initialGoogleRating,
    this.initialReviewsCount,
    this.totalScansCount = 0,
  });

  factory ReviewStudioCardConfig.defaults() {
    return const ReviewStudioCardConfig(
      cafeDisplayName: 'Coffee Labs Slow Bar',
      originalMapsUrl: '',
      resolvedPlaceId: 'ChIJN1t_tDeuEmsRUsoyG83frY4',
      directReviewUrl:
          'https://search.google.com/local/writereview?placeid=ChIJN1t_tDeuEmsRUsoyG83frY4',
      serialNumber: 'SN: CL-2611-7K2M',
    );
  }

  String get activeQrUrl {
    if (routingMode == ReviewQrRoutingMode.trackedShortRedirect &&
        trackedShortUrl != null &&
        trackedShortUrl!.startsWith('https://')) {
      return trackedShortUrl!;
    }
    return directReviewUrl;
  }

  double get aspectRatio => (widthMm / heightMm).clamp(0.45, 2.2);

  int get pixelWidth300Dpi => PrintImpositionMath.mmToPixels300Dpi(widthMm);
  int get pixelHeight300Dpi => PrintImpositionMath.mmToPixels300Dpi(heightMm);

  GridImpositionPlan a4ImpositionPlan() =>
      PrintImpositionMath.computeAutoImposition(
        itemWidthMm: widthMm,
        itemHeightMm: heightMm,
        sheetWidthMm: SheetPaperFormat.a4.widthMm,
        sheetHeightMm: SheetPaperFormat.a4.heightMm,
      );

  GridImpositionPlan a3ImpositionPlan() =>
      PrintImpositionMath.computeAutoImposition(
        itemWidthMm: widthMm,
        itemHeightMm: heightMm,
        sheetWidthMm: SheetPaperFormat.a3Plus.widthMm,
        sheetHeightMm: SheetPaperFormat.a3Plus.heightMm,
      );

  Color get accentColor {
    final cleaned = accentHex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final parsed = int.tryParse('FF$cleaned', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return const Color(0xFFD4A373);
  }

  ReviewStudioCardConfig copyWith({
    String? id,
    String? cafeDisplayName,
    String? originalMapsUrl,
    String? resolvedPlaceId,
    String? resolvedCid,
    String? directReviewUrl,
    String? shortCode,
    String? trackedShortUrl,
    String? serialNumber,
    ReviewQrRoutingMode? routingMode,
    ReviewCardTemplateKind? templateKind,
    ReviewSizePreset? sizePreset,
    double? widthMm,
    double? heightMm,
    bool? includeBleedCropMarks,
    String? languageCode,
    String? headlineText,
    String? subtitleText,
    String? ctaScanText,
    bool? showSerialNumber,
    bool? showNfcBadge,
    String? accentHex,
    String? wifiSsid,
    String? wifiPassword,
    String? instagramHandle,
    double? initialGoogleRating,
    int? initialReviewsCount,
    int? totalScansCount,
  }) {
    return ReviewStudioCardConfig(
      id: id ?? this.id,
      cafeDisplayName: cafeDisplayName ?? this.cafeDisplayName,
      originalMapsUrl: originalMapsUrl ?? this.originalMapsUrl,
      resolvedPlaceId: resolvedPlaceId ?? this.resolvedPlaceId,
      resolvedCid: resolvedCid ?? this.resolvedCid,
      directReviewUrl: directReviewUrl ?? this.directReviewUrl,
      shortCode: shortCode ?? this.shortCode,
      trackedShortUrl: trackedShortUrl ?? this.trackedShortUrl,
      serialNumber: serialNumber ?? this.serialNumber,
      routingMode: routingMode ?? this.routingMode,
      templateKind: templateKind ?? this.templateKind,
      sizePreset: sizePreset ?? this.sizePreset,
      widthMm: widthMm ?? this.widthMm,
      heightMm: heightMm ?? this.heightMm,
      includeBleedCropMarks:
          includeBleedCropMarks ?? this.includeBleedCropMarks,
      languageCode: languageCode ?? this.languageCode,
      headlineText: headlineText ?? this.headlineText,
      subtitleText: subtitleText ?? this.subtitleText,
      ctaScanText: ctaScanText ?? this.ctaScanText,
      showSerialNumber: showSerialNumber ?? this.showSerialNumber,
      showNfcBadge: showNfcBadge ?? this.showNfcBadge,
      accentHex: accentHex ?? this.accentHex,
      wifiSsid: wifiSsid ?? this.wifiSsid,
      wifiPassword: wifiPassword ?? this.wifiPassword,
      instagramHandle: instagramHandle ?? this.instagramHandle,
      initialGoogleRating: initialGoogleRating ?? this.initialGoogleRating,
      initialReviewsCount: initialReviewsCount ?? this.initialReviewsCount,
      totalScansCount: totalScansCount ?? this.totalScansCount,
    );
  }

  Map<String, dynamic> designConfigMap() {
    return {
      'language': languageCode,
      'headline_text': headlineText,
      'subtitle_text': subtitleText,
      'cta_scan_text': ctaScanText,
      'show_serial_number': showSerialNumber,
      'show_nfc_badge': showNfcBadge,
      'accent_hex': accentHex,
      'wifi_ssid': wifiSsid,
      'wifi_password': wifiPassword,
      'instagram_handle': instagramHandle,
    };
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'cafe_display_name': cafeDisplayName,
      'original_maps_url':
          originalMapsUrl.isEmpty ? directReviewUrl : originalMapsUrl,
      'resolved_place_id': resolvedPlaceId,
      'resolved_cid': resolvedCid,
      'direct_review_url': directReviewUrl,
      'routing_mode': routingMode.dbValue,
      'template_kind': templateKind.dbValue,
      'size_preset_code': sizePreset.code,
      'width_mm': widthMm,
      'height_mm': heightMm,
      'include_bleed_crop_marks': includeBleedCropMarks,
      'design_config_json': designConfigMap(),
      'initial_google_rating': initialGoogleRating,
      'initial_reviews_count': initialReviewsCount,
    };
  }

  Map<String, dynamic> toStorageJson() => {
        'id': id,
        'cafe_display_name': cafeDisplayName,
        'original_maps_url': originalMapsUrl,
        'resolved_place_id': resolvedPlaceId,
        'resolved_cid': resolvedCid,
        'direct_review_url': directReviewUrl,
        'short_code': shortCode,
        'tracked_short_url': trackedShortUrl,
        'serial_number': serialNumber,
        'routing_mode': routingMode.dbValue,
        'template_kind': templateKind.dbValue,
        'size_preset_code': sizePreset.code,
        'width_mm': widthMm,
        'height_mm': heightMm,
        'include_bleed_crop_marks': includeBleedCropMarks,
        'design_config_json': designConfigMap(),
        'initial_google_rating': initialGoogleRating,
        'initial_reviews_count': initialReviewsCount,
        'total_scans_count': totalScansCount,
      };

  factory ReviewStudioCardConfig.fromJson(Map<String, dynamic> json) {
    final design = json['design_config_json'] is Map
        ? Map<String, dynamic>.from(json['design_config_json'] as Map)
        : const <String, dynamic>{};
    return ReviewStudioCardConfig(
      id: json['id']?.toString(),
      cafeDisplayName:
          json['cafe_display_name']?.toString() ?? 'Coffee Labs Slow Bar',
      originalMapsUrl: json['original_maps_url']?.toString() ?? '',
      resolvedPlaceId: json['resolved_place_id']?.toString() ?? '',
      resolvedCid: json['resolved_cid']?.toString(),
      directReviewUrl: json['direct_review_url']?.toString() ?? '',
      shortCode: json['short_code']?.toString(),
      trackedShortUrl: json['tracked_short_url']?.toString(),
      serialNumber:
          json['serial_number']?.toString() ?? 'SN: CL-2611-7K2M',
      routingMode: ReviewQrRoutingMode.fromDb(json['routing_mode']?.toString()),
      templateKind:
          ReviewCardTemplateKind.fromDb(json['template_kind']?.toString()),
      sizePreset:
          ReviewSizePreset.fromCode(json['size_preset_code']?.toString()),
      widthMm: ((json['width_mm'] as num?)?.toDouble() ?? 105.0)
          .clamp(35.0, 420.0),
      heightMm: ((json['height_mm'] as num?)?.toDouble() ?? 148.0)
          .clamp(35.0, 594.0),
      includeBleedCropMarks: json['include_bleed_crop_marks'] as bool? ?? true,
      languageCode: design['language']?.toString() ?? 'id',
      headlineText: design['headline_text']?.toString() ?? 'Bantu Kami Dengan',
      subtitleText: design['subtitle_text']?.toString() ??
          'Arahkan kamera HP Anda ke kode QR untuk ulasan',
      ctaScanText: design['cta_scan_text']?.toString() ?? 'SCAN QR',
      showSerialNumber: design['show_serial_number'] as bool? ?? true,
      showNfcBadge: design['show_nfc_badge'] as bool? ?? true,
      accentHex: design['accent_hex']?.toString() ?? '#D4A373',
      wifiSsid: design['wifi_ssid']?.toString() ?? '',
      wifiPassword: design['wifi_password']?.toString() ?? '',
      instagramHandle: design['instagram_handle']?.toString() ?? '@coffeelabs.id',
      initialGoogleRating: (json['initial_google_rating'] as num?)?.toDouble(),
      initialReviewsCount: (json['initial_reviews_count'] as num?)?.toInt(),
      totalScansCount: (json['total_scans_count'] as num?)?.toInt() ?? 0,
    );
  }

  /// Fast client-side extraction when the pasted link already embeds `placeid=ChIJ...`
  /// or uses Google's direct `g.page/r/{token}/review` format.
  static ResolvedGooglePlace? tryExtractDirectLocally(String rawUrl) {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme != 'https') return null;

    final pid = uri.queryParameters['placeid'] ??
        uri.queryParameters['query_place_id'];
    if (pid != null && pid.startsWith('ChIJ') && pid.length >= 16) {
      return ResolvedGooglePlace(
        cafeName: 'Coffee Shop Anda',
        placeId: pid,
        directReviewUrl:
            'https://search.google.com/local/writereview?placeid=$pid',
        canonicalMapsUrl: trimmed,
        confidence: 'exact_place_id',
        sourceTier: 'client_fast_path',
      );
    }

    if (uri.host.toLowerCase() == 'g.page' &&
        RegExp(r'^/r/[A-Za-z0-9_-]+/review/?$').hasMatch(uri.path)) {
      return ResolvedGooglePlace(
        cafeName: 'Coffee Shop Anda',
        placeId: 'GPAGE_REVIEW_LINK',
        directReviewUrl: trimmed,
        canonicalMapsUrl: trimmed,
        confidence: 'exact_gpage_review',
        sourceTier: 'client_fast_path',
      );
    }
    return null;
  }
}

class ScanDailyPoint {
  final String scanDate;
  final int scansCount;

  const ScanDailyPoint({required this.scanDate, required this.scansCount});

  factory ScanDailyPoint.fromJson(Map<String, dynamic> json) {
    return ScanDailyPoint(
      scanDate: json['scan_date']?.toString() ?? '',
      scansCount: (json['scans_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class ReviewCardScanAnalytics {
  final String cardId;
  final String serialNumber;
  final String shortCode;
  final int totalScansCount;
  final String? lastScannedAt;
  final List<ScanDailyPoint> daily;

  const ReviewCardScanAnalytics({
    required this.cardId,
    required this.serialNumber,
    required this.shortCode,
    required this.totalScansCount,
    this.lastScannedAt,
    this.daily = const [],
  });

  factory ReviewCardScanAnalytics.fromJson(Map<String, dynamic> json) {
    final rawDaily = json['daily'] as List<dynamic>? ?? const [];
    return ReviewCardScanAnalytics(
      cardId: json['card_id']?.toString() ?? '',
      serialNumber: json['serial_number']?.toString() ?? '',
      shortCode: json['short_code']?.toString() ?? '',
      totalScansCount: (json['total_scans_count'] as num?)?.toInt() ?? 0,
      lastScannedAt: json['last_scanned_at']?.toString(),
      daily: rawDaily
          .whereType<Map>()
          .map((e) => ScanDailyPoint.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
