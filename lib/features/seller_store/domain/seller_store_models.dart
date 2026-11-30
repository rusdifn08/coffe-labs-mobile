export 'seller_store_product_models.dart';

enum SellerAssetBudget {
  storeLogo(
    maxWidth: 400,
    maxHeight: 400,
    targetMaxBytes: 35 * 1024,
    aspectRatio: 1.0,
    apiKind: 'logo',
    labelId: 'Logo Toko',
  ),
  storeBanner(
    maxWidth: 1200,
    maxHeight: 600,
    targetMaxBytes: 80 * 1024,
    aspectRatio: 2.0,
    apiKind: 'banner',
    labelId: 'Banner Toko',
  ),
  productPhoto(
    maxWidth: 960,
    maxHeight: 960,
    targetMaxBytes: 90 * 1024,
    aspectRatio: 1.0,
    apiKind: 'products',
    labelId: 'Foto Produk',
  ),
  radarPhoto(
    maxWidth: 960,
    maxHeight: 720,
    targetMaxBytes: 85 * 1024,
    aspectRatio: 4 / 3,
    apiKind: 'radar_photos',
    labelId: 'Foto Kafe',
  ),
  proAvatar(
    maxWidth: 400,
    maxHeight: 400,
    targetMaxBytes: 40 * 1024,
    aspectRatio: 1.0,
    apiKind: 'pro_avatar',
    labelId: 'Foto Profil Pro',
  ),
  proBanner(
    maxWidth: 1200,
    maxHeight: 525,
    targetMaxBytes: 75 * 1024,
    aspectRatio: 16 / 7,
    apiKind: 'pro_banner',
    labelId: 'Banner Profil Pro',
  );

  final int maxWidth;
  final int maxHeight;
  final int targetMaxBytes;
  final double aspectRatio;
  final String apiKind;
  final String labelId;

  const SellerAssetBudget({
    required this.maxWidth,
    required this.maxHeight,
    required this.targetMaxBytes,
    required this.aspectRatio,
    required this.apiKind,
    required this.labelId,
  });
}

class CompressedMediaResult {
  final List<int> webpBytes;
  final int originalSizeBytes;
  final int compressedSizeBytes;
  final String blurHash;
  final int width;
  final int height;
  final String? uploadedUrl;
  final String? publicId;

  const CompressedMediaResult({
    required this.webpBytes,
    required this.originalSizeBytes,
    required this.compressedSizeBytes,
    required this.blurHash,
    required this.width,
    required this.height,
    this.uploadedUrl,
    this.publicId,
  });

  double get savingsPercent {
    if (originalSizeBytes <= 0) return 0;
    return ((1 - (compressedSizeBytes / originalSizeBytes)) * 100)
        .clamp(0.0, 99.9);
  }

  String get formattedBadge {
    String fmt(int b) {
      if (b >= 1024 * 1024) {
        return '${(b / (1024 * 1024)).toStringAsFixed(1)} MB';
      }
      return '${(b / 1024).ceil()} KB';
    }

    return '${fmt(originalSizeBytes)} → ${fmt(compressedSizeBytes)} WebP (Hemat ${savingsPercent.toStringAsFixed(1)}%)';
  }

  CompressedMediaResult withUploaded(String url, String? pid) {
    return CompressedMediaResult(
      webpBytes: webpBytes,
      originalSizeBytes: originalSizeBytes,
      compressedSizeBytes: compressedSizeBytes,
      blurHash: blurHash,
      width: width,
      height: height,
      uploadedUrl: url,
      publicId: pid,
    );
  }
}

class PublicSellerStoreSummary {
  final String id;
  final String storeSlug;
  final String storeName;
  final String storeDescription;
  final String logoUrl;
  final String? logoBlurHash;
  final String? bannerUrl;
  final String cityOrigin;
  final bool isVacationMode;
  final String vacationNoticeText;
  final String operatingHoursSummary;
  final List<String> enabledCouriers;
  final bool allowSelfPickup;
  final bool chatAutoReplyEnabled;
  final String chatAutoReplyMessage;
  final int activeProductsCount;
  final int totalOrdersCompleted;
  final double avgRating;

  const PublicSellerStoreSummary({
    required this.id,
    required this.storeSlug,
    required this.storeName,
    this.storeDescription = '',
    required this.logoUrl,
    this.logoBlurHash,
    this.bannerUrl,
    required this.cityOrigin,
    this.isVacationMode = false,
    this.vacationNoticeText = '',
    this.operatingHoursSummary = 'Senin - Sabtu, 09:00 - 18:00 WIB',
    this.enabledCouriers = const ['JNE', 'JNT', 'SICEPAT', 'SELF_PICKUP'],
    this.allowSelfPickup = true,
    this.chatAutoReplyEnabled = true,
    this.chatAutoReplyMessage = '',
    this.activeProductsCount = 0,
    this.totalOrdersCompleted = 0,
    this.avgRating = 5.0,
  });

  factory PublicSellerStoreSummary.fromJson(Map<String, dynamic> j) {
    return PublicSellerStoreSummary(
      id: (j['id'] ?? '').toString(),
      storeSlug: (j['store_slug'] ?? '').toString(),
      storeName: (j['store_name'] ?? 'Toko Resmi').toString(),
      storeDescription: (j['store_description'] ?? '').toString(),
      logoUrl: (j['logo_url'] ?? '').toString(),
      logoBlurHash: j['logo_blurhash']?.toString(),
      bannerUrl: j['banner_url']?.toString(),
      cityOrigin: (j['city_origin'] ?? 'Indonesia').toString(),
      isVacationMode: j['is_vacation_mode'] == true,
      vacationNoticeText: (j['vacation_notice_text'] ?? '').toString(),
      operatingHoursSummary:
          (j['operating_hours_summary'] ?? 'Senin - Sabtu, 09:00 - 18:00 WIB')
              .toString(),
      enabledCouriers: List<String>.from(
        (j['enabled_couriers_json'] as List?) ??
            const ['JNE', 'JNT', 'SICEPAT', 'SELF_PICKUP'],
      ),
      allowSelfPickup: j['allow_self_pickup'] != false,
      chatAutoReplyEnabled: j['chat_auto_reply_enabled'] != false,
      chatAutoReplyMessage: (j['chat_auto_reply_message'] ?? '').toString(),
      activeProductsCount:
          ((j['active_products_count'] as num?) ?? 0).toInt(),
      totalOrdersCompleted:
          ((j['total_orders_completed'] as num?) ?? 0).toInt(),
      avgRating: ((j['avg_rating'] as num?) ?? 5.0).toDouble(),
    );
  }
}

class SellerStoreProfile {
  final String id;
  final String storeSlug;
  final String storeName;
  final String storeDescription;
  final String logoUrl;
  final String? logoPublicId;
  final String? logoBlurHash;
  final int logoSizeBytes;
  final String? bannerUrl;
  final String? bannerPublicId;
  final String? bannerBlurHash;
  final int bannerSizeBytes;
  final String cityOrigin;
  final String province;
  final String pickupAddress;
  final String? whatsappCs;
  final bool isVacationMode;
  final String vacationNoticeText;
  final String operatingHoursSummary;
  final List<String> enabledCouriers;
  final bool allowSelfPickup;
  final int defaultPreorderDays;
  final bool chatAutoReplyEnabled;
  final String chatAutoReplyMessage;
  final String? payoutBankName;
  final String? payoutAccountNumber;
  final String? payoutAccountHolder;
  final int activeProductsCount;
  final double avgRating;

  const SellerStoreProfile({
    this.id = '',
    this.storeSlug = '',
    required this.storeName,
    this.storeDescription = '',
    this.logoUrl = '',
    this.logoPublicId,
    this.logoBlurHash,
    this.logoSizeBytes = 0,
    this.bannerUrl,
    this.bannerPublicId,
    this.bannerBlurHash,
    this.bannerSizeBytes = 0,
    required this.cityOrigin,
    this.province = '',
    this.pickupAddress = '',
    this.whatsappCs,
    this.isVacationMode = false,
    this.vacationNoticeText =
        'Toko sedang libur sementara. Pesanan akan dibuka kembali segera!',
    this.operatingHoursSummary = 'Senin - Sabtu, 09:00 - 18:00 WIB',
    this.enabledCouriers = const ['JNE', 'JNT', 'SICEPAT', 'SELF_PICKUP'],
    this.allowSelfPickup = true,
    this.defaultPreorderDays = 0,
    this.chatAutoReplyEnabled = true,
    this.chatAutoReplyMessage =
        'Halo! Terima kasih sudah menghubungi toko kami di Coffee Labs.',
    this.payoutBankName,
    this.payoutAccountNumber,
    this.payoutAccountHolder,
    this.activeProductsCount = 0,
    this.avgRating = 5.0,
  });

  SellerStoreProfile copyWith({
    String? storeName,
    String? storeDescription,
    String? logoUrl,
    String? logoPublicId,
    String? logoBlurHash,
    int? logoSizeBytes,
    String? bannerUrl,
    String? bannerPublicId,
    String? bannerBlurHash,
    int? bannerSizeBytes,
    String? cityOrigin,
    String? province,
    String? pickupAddress,
    String? whatsappCs,
    bool? isVacationMode,
    String? vacationNoticeText,
    String? operatingHoursSummary,
    List<String>? enabledCouriers,
    bool? allowSelfPickup,
    int? defaultPreorderDays,
    bool? chatAutoReplyEnabled,
    String? chatAutoReplyMessage,
    String? payoutBankName,
    String? payoutAccountNumber,
    String? payoutAccountHolder,
    int? activeProductsCount,
  }) {
    return SellerStoreProfile(
      id: id,
      storeSlug: storeSlug,
      storeName: storeName ?? this.storeName,
      storeDescription: storeDescription ?? this.storeDescription,
      logoUrl: logoUrl ?? this.logoUrl,
      logoPublicId: logoPublicId ?? this.logoPublicId,
      logoBlurHash: logoBlurHash ?? this.logoBlurHash,
      logoSizeBytes: logoSizeBytes ?? this.logoSizeBytes,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      bannerPublicId: bannerPublicId ?? this.bannerPublicId,
      bannerBlurHash: bannerBlurHash ?? this.bannerBlurHash,
      bannerSizeBytes: bannerSizeBytes ?? this.bannerSizeBytes,
      cityOrigin: cityOrigin ?? this.cityOrigin,
      province: province ?? this.province,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      whatsappCs: whatsappCs ?? this.whatsappCs,
      isVacationMode: isVacationMode ?? this.isVacationMode,
      vacationNoticeText: vacationNoticeText ?? this.vacationNoticeText,
      operatingHoursSummary:
          operatingHoursSummary ?? this.operatingHoursSummary,
      enabledCouriers: enabledCouriers ?? this.enabledCouriers,
      allowSelfPickup: allowSelfPickup ?? this.allowSelfPickup,
      defaultPreorderDays: defaultPreorderDays ?? this.defaultPreorderDays,
      chatAutoReplyEnabled:
          chatAutoReplyEnabled ?? this.chatAutoReplyEnabled,
      chatAutoReplyMessage: chatAutoReplyMessage ?? this.chatAutoReplyMessage,
      payoutBankName: payoutBankName ?? this.payoutBankName,
      payoutAccountNumber: payoutAccountNumber ?? this.payoutAccountNumber,
      payoutAccountHolder: payoutAccountHolder ?? this.payoutAccountHolder,
      activeProductsCount: activeProductsCount ?? this.activeProductsCount,
      avgRating: avgRating,
    );
  }

  factory SellerStoreProfile.fromJson(Map<String, dynamic> j) {
    return SellerStoreProfile(
      id: (j['id'] ?? '').toString(),
      storeSlug: (j['store_slug'] ?? '').toString(),
      storeName: (j['store_name'] ?? 'Toko Coffee Labs').toString(),
      storeDescription: (j['store_description'] ?? '').toString(),
      logoUrl: (j['logo_url'] ?? '').toString(),
      logoPublicId: j['logo_cloudinary_public_id']?.toString(),
      logoBlurHash: j['logo_blurhash']?.toString(),
      logoSizeBytes: ((j['logo_size_bytes'] as num?) ?? 0).toInt(),
      bannerUrl: j['banner_url']?.toString(),
      bannerPublicId: j['banner_cloudinary_public_id']?.toString(),
      bannerBlurHash: j['banner_blurhash']?.toString(),
      bannerSizeBytes: ((j['banner_size_bytes'] as num?) ?? 0).toInt(),
      cityOrigin: (j['city_origin'] ?? 'Jakarta').toString(),
      province: (j['province'] ?? '').toString(),
      pickupAddress: (j['pickup_address'] ?? '').toString(),
      whatsappCs: j['whatsapp_cs']?.toString(),
      isVacationMode: j['is_vacation_mode'] == true,
      vacationNoticeText: (j['vacation_notice_text'] ??
              'Toko sedang libur sementara.')
          .toString(),
      operatingHoursSummary:
          (j['operating_hours_summary'] ?? 'Senin - Sabtu, 09:00 - 18:00 WIB')
              .toString(),
      enabledCouriers: List<String>.from(
        (j['enabled_couriers_json'] as List?) ??
            const ['JNE', 'JNT', 'SICEPAT', 'SELF_PICKUP'],
      ),
      allowSelfPickup: j['allow_self_pickup'] != false,
      defaultPreorderDays:
          ((j['default_preorder_days'] as num?) ?? 0).toInt(),
      chatAutoReplyEnabled: j['chat_auto_reply_enabled'] != false,
      chatAutoReplyMessage: (j['chat_auto_reply_message'] ?? '').toString(),
      payoutBankName: j['payout_bank_name']?.toString(),
      payoutAccountNumber: j['payout_account_number']?.toString(),
      payoutAccountHolder: j['payout_account_holder']?.toString(),
      activeProductsCount:
          ((j['active_products_count'] as num?) ?? 0).toInt(),
      avgRating: ((j['avg_rating'] as num?) ?? 5.0).toDouble(),
    );
  }
}
