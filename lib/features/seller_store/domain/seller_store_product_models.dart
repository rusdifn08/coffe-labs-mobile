class SellerDashboardOrderCounters {
  final int toShipCount;
  final int shippingCount;
  final int completedCount;
  final int cancelledCount;
  final int monthlyRevenueIdr;

  const SellerDashboardOrderCounters({
    this.toShipCount = 0,
    this.shippingCount = 0,
    this.completedCount = 0,
    this.cancelledCount = 0,
    this.monthlyRevenueIdr = 0,
  });

  factory SellerDashboardOrderCounters.fromJson(Map<String, dynamic> j) {
    return SellerDashboardOrderCounters(
      toShipCount: ((j['to_ship_count'] as num?) ?? 0).toInt(),
      shippingCount: ((j['shipping_count'] as num?) ?? 0).toInt(),
      completedCount: ((j['completed_count'] as num?) ?? 0).toInt(),
      cancelledCount: ((j['cancelled_count'] as num?) ?? 0).toInt(),
      monthlyRevenueIdr: ((j['monthly_revenue_idr'] as num?) ?? 0).toInt(),
    );
  }
}

class SellerProductCounts {
  final int activeCount;
  final int outOfStockCount;
  final int archivedCount;
  final int draftCount;

  const SellerProductCounts({
    this.activeCount = 0,
    this.outOfStockCount = 0,
    this.archivedCount = 0,
    this.draftCount = 0,
  });

  factory SellerProductCounts.fromJson(Map<String, dynamic> j) {
    return SellerProductCounts(
      activeCount: ((j['active_count'] as num?) ?? 0).toInt(),
      outOfStockCount: ((j['out_of_stock_count'] as num?) ?? 0).toInt(),
      archivedCount: ((j['archived_count'] as num?) ?? 0).toInt(),
      draftCount: ((j['draft_count'] as num?) ?? 0).toInt(),
    );
  }
}

class SellerRoasteryImportHint {
  final String id;
  final String name;
  final String city;
  final String address;
  final String description;
  final String logoUrl;
  final String? bannerUrl;

  const SellerRoasteryImportHint({
    required this.id,
    required this.name,
    required this.city,
    required this.address,
    required this.description,
    required this.logoUrl,
    this.bannerUrl,
  });

  factory SellerRoasteryImportHint.fromJson(Map<String, dynamic> j) {
    return SellerRoasteryImportHint(
      id: (j['id'] ?? '').toString(),
      name: (j['name'] ?? '').toString(),
      city: (j['city'] ?? '').toString(),
      address: (j['address'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      logoUrl: (j['logo_url'] ?? '').toString(),
      bannerUrl: j['banner_url']?.toString(),
    );
  }
}

class SellerShowcaseModel {
  final String id;
  final String storeId;
  final String name;
  final int displayOrder;
  final int productsCount;

  const SellerShowcaseModel({
    required this.id,
    this.storeId = '',
    required this.name,
    this.displayOrder = 0,
    this.productsCount = 0,
  });

  factory SellerShowcaseModel.fromJson(Map<String, dynamic> j) {
    return SellerShowcaseModel(
      id: (j['id'] ?? '').toString(),
      storeId: (j['store_id'] ?? '').toString(),
      name: (j['name'] ?? '').toString(),
      displayOrder: ((j['display_order'] as num?) ?? 0).toInt(),
      productsCount: ((j['products_count'] as num?) ?? 0).toInt(),
    );
  }
}

class SellerVoucherModel {
  final String id;
  final String voucherCode;
  final String title;
  final String discountKind;
  final int discountValue;
  final int? maxDiscountCapIdr;
  final int minSpendIdr;
  final int usageQuota;
  final int usedCount;
  final bool isActive;
  final DateTime? expiresAt;

  const SellerVoucherModel({
    required this.id,
    required this.voucherCode,
    required this.title,
    required this.discountKind,
    required this.discountValue,
    this.maxDiscountCapIdr,
    this.minSpendIdr = 0,
    this.usageQuota = 50,
    this.usedCount = 0,
    this.isActive = true,
    this.expiresAt,
  });

  String get discountBadge {
    if (discountKind == 'PERCENTAGE_BPS') {
      final pct = (discountValue / 100).toStringAsFixed(0);
      return 'Diskon $pct%';
    }
    return 'Potongan Rp$discountValue';
  }

  factory SellerVoucherModel.fromJson(Map<String, dynamic> j) {
    return SellerVoucherModel(
      id: (j['id'] ?? '').toString(),
      voucherCode: (j['voucher_code'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      discountKind: (j['discount_kind'] ?? 'FIXED_IDR').toString(),
      discountValue: ((j['discount_value'] as num?) ?? 0).toInt(),
      maxDiscountCapIdr: (j['max_discount_cap_idr'] as num?)?.toInt(),
      minSpendIdr: ((j['min_spend_idr'] as num?) ?? 0).toInt(),
      usageQuota: ((j['usage_quota'] as num?) ?? 50).toInt(),
      usedCount: ((j['used_count'] as num?) ?? 0).toInt(),
      isActive: j['is_active'] != false,
      expiresAt: DateTime.tryParse(j['expires_at']?.toString() ?? ''),
    );
  }
}

class SellerVariantModel {
  final String id;
  final int weightGrams;
  final String grindOption;
  final String variantLabel;
  final String? skuCode;
  final int priceIdr;
  final int? originalPriceIdr;
  final int stockQty;
  final int shippingWeightGrams;

  const SellerVariantModel({
    this.id = '',
    this.weightGrams = 250,
    this.grindOption = 'Biji Utuh (Whole Bean)',
    this.variantLabel = '250g • Biji Utuh',
    this.skuCode,
    required this.priceIdr,
    this.originalPriceIdr,
    this.stockQty = 10,
    this.shippingWeightGrams = 250,
  });

  SellerVariantModel copyWith({
    int? priceIdr,
    int? stockQty,
    String? skuCode,
    int? originalPriceIdr,
  }) {
    return SellerVariantModel(
      id: id,
      weightGrams: weightGrams,
      grindOption: grindOption,
      variantLabel: variantLabel,
      skuCode: skuCode ?? this.skuCode,
      priceIdr: priceIdr ?? this.priceIdr,
      originalPriceIdr: originalPriceIdr ?? this.originalPriceIdr,
      stockQty: stockQty ?? this.stockQty,
      shippingWeightGrams: shippingWeightGrams,
    );
  }

  Map<String, dynamic> toUpsertJson() => {
        'weight_grams': weightGrams,
        'grind_option': grindOption,
        'variant_label': variantLabel,
        'sku_code': skuCode,
        'price_idr': priceIdr,
        'original_price_idr': originalPriceIdr,
        'stock_qty': stockQty,
        'shipping_weight_grams': shippingWeightGrams,
      };

  factory SellerVariantModel.fromJson(Map<String, dynamic> j) {
    return SellerVariantModel(
      id: (j['id'] ?? '').toString(),
      weightGrams: ((j['weight_grams'] as num?) ?? 250).toInt(),
      grindOption: (j['grind_option'] ?? 'Standar').toString(),
      variantLabel: (j['variant_label'] ?? 'Standar').toString(),
      skuCode: j['sku_code']?.toString(),
      priceIdr: ((j['price_idr'] as num?) ?? 0).toInt(),
      originalPriceIdr: (j['original_price_idr'] as num?)?.toInt(),
      stockQty: ((j['stock_qty'] as num?) ?? 0).toInt(),
      shippingWeightGrams:
          ((j['shipping_weight_grams'] as num?) ?? 250).toInt(),
    );
  }
}

class SellerProductModel {
  final String id;
  final String storeId;
  final String? showcaseId;
  final String title;
  final String category;
  final String originRegion;
  final String altitudeMasl;
  final String postHarvestProcess;
  final String roastLevel;
  final List<String> tastingNotes;
  final String description;
  final int baseWeightGrams;
  final int priceIdr;
  final int? originalPriceIdr;
  final int minPriceIdr;
  final int maxPriceIdr;
  final int stockQty;
  final int soldCount;
  final String primaryImageUrl;
  final String? primaryPublicId;
  final String? primaryBlurHash;
  final int primarySizeBytes;
  final List<String> galleryUrls;
  final String lifecycleStatus;
  final bool hasVariants;
  final List<SellerVariantModel> variants;
  final int shippingWeightGrams;
  final bool isPreorderFreshRoast;
  final int preorderDays;
  final String? sellerSkuCode;

  const SellerProductModel({
    required this.id,
    this.storeId = '',
    this.showcaseId,
    required this.title,
    this.category = 'Single Origin',
    this.originRegion = 'Indonesia',
    this.altitudeMasl = '1400 MASL',
    this.postHarvestProcess = 'Washed',
    this.roastLevel = 'Medium',
    this.tastingNotes = const [],
    this.description = '',
    this.baseWeightGrams = 200,
    required this.priceIdr,
    this.originalPriceIdr,
    int? minPriceIdr,
    int? maxPriceIdr,
    this.stockQty = 10,
    this.soldCount = 0,
    required this.primaryImageUrl,
    this.primaryPublicId,
    this.primaryBlurHash,
    this.primarySizeBytes = 0,
    this.galleryUrls = const [],
    this.lifecycleStatus = 'ACTIVE',
    this.hasVariants = false,
    this.variants = const [],
    this.shippingWeightGrams = 250,
    this.isPreorderFreshRoast = false,
    this.preorderDays = 0,
    this.sellerSkuCode,
  })  : minPriceIdr = minPriceIdr ?? priceIdr,
        maxPriceIdr = maxPriceIdr ?? priceIdr;

  SellerProductModel copyWith({
    String? title,
    int? priceIdr,
    int? stockQty,
    String? lifecycleStatus,
    List<SellerVariantModel>? variants,
  }) {
    return SellerProductModel(
      id: id,
      storeId: storeId,
      showcaseId: showcaseId,
      title: title ?? this.title,
      category: category,
      originRegion: originRegion,
      altitudeMasl: altitudeMasl,
      postHarvestProcess: postHarvestProcess,
      roastLevel: roastLevel,
      tastingNotes: tastingNotes,
      description: description,
      baseWeightGrams: baseWeightGrams,
      priceIdr: priceIdr ?? this.priceIdr,
      originalPriceIdr: originalPriceIdr,
      minPriceIdr: priceIdr ?? minPriceIdr,
      maxPriceIdr: maxPriceIdr,
      stockQty: stockQty ?? this.stockQty,
      soldCount: soldCount,
      primaryImageUrl: primaryImageUrl,
      primaryPublicId: primaryPublicId,
      primaryBlurHash: primaryBlurHash,
      primarySizeBytes: primarySizeBytes,
      galleryUrls: galleryUrls,
      lifecycleStatus: lifecycleStatus ?? this.lifecycleStatus,
      hasVariants: hasVariants,
      variants: variants ?? this.variants,
      shippingWeightGrams: shippingWeightGrams,
      isPreorderFreshRoast: isPreorderFreshRoast,
      preorderDays: preorderDays,
      sellerSkuCode: sellerSkuCode,
    );
  }

  factory SellerProductModel.fromJson(Map<String, dynamic> j) {
    final rawVariants = j['variants'] as List? ?? const [];
    final rawGallery = j['gallery_assets_json'] as List? ?? const [];
    final gallery = rawGallery
        .whereType<Map>()
        .map((e) => (e['url'] ?? '').toString())
        .where((s) => s.isNotEmpty)
        .toList();

    return SellerProductModel(
      id: (j['id'] ?? '').toString(),
      storeId: (j['seller_store_id'] ?? '').toString(),
      showcaseId: j['showcase_id']?.toString(),
      title: (j['title'] ?? '').toString(),
      category: (j['category'] ?? 'Single Origin').toString(),
      originRegion: (j['origin_region'] ?? '').toString(),
      altitudeMasl: (j['altitude_masl'] ?? '').toString(),
      postHarvestProcess: (j['post_harvest_process'] ?? 'Washed').toString(),
      roastLevel: (j['roast_level'] ?? 'Medium').toString(),
      tastingNotes: List<String>.from(
        (j['tasting_notes'] as List?) ?? const [],
      ),
      description: (j['description'] ?? '').toString(),
      baseWeightGrams: ((j['base_weight_grams'] as num?) ?? 200).toInt(),
      priceIdr: ((j['price_idr'] as num?) ?? 0).toInt(),
      originalPriceIdr: (j['original_price_idr'] as num?)?.toInt(),
      minPriceIdr: (j['min_price_idr'] as num?)?.toInt(),
      maxPriceIdr: (j['max_price_idr'] as num?)?.toInt(),
      stockQty: ((j['stock_qty'] as num?) ?? 0).toInt(),
      soldCount: ((j['sold_count'] as num?) ?? 0).toInt(),
      primaryImageUrl: (j['primary_image_url'] ?? '').toString(),
      primaryPublicId: j['primary_cloudinary_public_id']?.toString(),
      primaryBlurHash: j['primary_image_blurhash']?.toString(),
      primarySizeBytes:
          ((j['primary_image_size_bytes'] as num?) ?? 0).toInt(),
      galleryUrls: gallery,
      lifecycleStatus: (j['lifecycle_status'] ?? 'ACTIVE').toString(),
      hasVariants: j['has_variants'] == true,
      variants: rawVariants
          .whereType<Map>()
          .map((e) => SellerVariantModel.fromJson(e.cast<String, dynamic>()))
          .toList(),
      shippingWeightGrams:
          ((j['shipping_weight_grams'] as num?) ?? 250).toInt(),
      isPreorderFreshRoast: j['is_preorder_fresh_roast'] == true,
      preorderDays: ((j['preorder_days'] as num?) ?? 0).toInt(),
      sellerSkuCode: j['seller_sku_code']?.toString(),
    );
  }
}

class SellerOrderModel {
  final String id;
  final String orderNumber;
  final String buyerName;
  final String shippingAddressText;
  final String courierCode;
  final String? trackingResiNumber;
  final int grandTotalIdr;
  final String fulfillmentStatus;
  final DateTime createdAt;

  const SellerOrderModel({
    required this.id,
    required this.orderNumber,
    required this.buyerName,
    required this.shippingAddressText,
    required this.courierCode,
    this.trackingResiNumber,
    required this.grandTotalIdr,
    required this.fulfillmentStatus,
    required this.createdAt,
  });

  factory SellerOrderModel.fromJson(Map<String, dynamic> j) {
    return SellerOrderModel(
      id: (j['id'] ?? '').toString(),
      orderNumber: (j['order_number'] ?? '').toString(),
      buyerName: (j['buyer_name'] ?? 'Pembeli').toString(),
      shippingAddressText: (j['shipping_address_text'] ?? '').toString(),
      courierCode: (j['courier_code'] ?? 'JNE').toString(),
      trackingResiNumber: j['tracking_resi_number']?.toString(),
      grandTotalIdr: ((j['grand_total_idr'] as num?) ?? 0).toInt(),
      fulfillmentStatus: (j['fulfillment_status'] ?? 'TO_SHIP').toString(),
      createdAt:
          DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
