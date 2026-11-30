class BusinessRadarFeaturedMenu {
  final String name;
  final String category;
  final int priceIdr;
  final bool isBestSeller;

  const BusinessRadarFeaturedMenu({
    required this.name,
    this.category = 'Signature',
    this.priceIdr = 35000,
    this.isBestSeller = false,
  });

  factory BusinessRadarFeaturedMenu.fromJson(Map<String, dynamic> j) {
    return BusinessRadarFeaturedMenu(
      name: (j['name'] ?? '').toString(),
      category: (j['category'] ?? 'Menu').toString(),
      priceIdr: ((j['price_idr'] as num?) ?? 0).toInt(),
      isBestSeller: j['is_best_seller'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'category': category,
        'price_idr': priceIdr,
        'is_best_seller': isBestSeller,
      };
}

class BusinessRadarGalleryPhoto {
  final String url;
  final String? publicId;
  final String? blurhash;
  final int sizeBytes;

  const BusinessRadarGalleryPhoto({
    required this.url,
    this.publicId,
    this.blurhash,
    this.sizeBytes = 0,
  });

  factory BusinessRadarGalleryPhoto.fromJson(Map<String, dynamic> j) {
    return BusinessRadarGalleryPhoto(
      url: (j['url'] ?? '').toString(),
      publicId: j['public_id']?.toString(),
      blurhash: j['blurhash']?.toString(),
      sizeBytes: ((j['size_bytes'] as num?) ?? 0).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'url': url,
        'public_id': publicId,
        'blurhash': blurhash,
        'size_bytes': sizeBytes,
      };
}

class BusinessRadarRoiSummary {
  final int impressions30d;
  final int detailClicks30d;
  final int routeClicks30d;
  final int whatsappClicks30d;

  const BusinessRadarRoiSummary({
    this.impressions30d = 0,
    this.detailClicks30d = 0,
    this.routeClicks30d = 0,
    this.whatsappClicks30d = 0,
  });

  factory BusinessRadarRoiSummary.fromJson(Map<String, dynamic> j) {
    return BusinessRadarRoiSummary(
      impressions30d: ((j['impressions_30d'] as num?) ?? 0).toInt(),
      detailClicks30d: ((j['detail_clicks_30d'] as num?) ?? 0).toInt(),
      routeClicks30d: ((j['route_clicks_30d'] as num?) ?? 0).toInt(),
      whatsappClicks30d: ((j['whatsapp_clicks_30d'] as num?) ?? 0).toInt(),
    );
  }
}

class NearbyClaimCandidate {
  final String placeId;
  final String name;
  final String fullAddress;
  final String cityKabupaten;
  final double rating;
  final int reviewsCount;
  final double distanceMeters;
  final double nameSimilarity;
  final bool alreadyClaimedByOther;

  const NearbyClaimCandidate({
    required this.placeId,
    required this.name,
    this.fullAddress = '',
    this.cityKabupaten = '',
    this.rating = 4.5,
    this.reviewsCount = 0,
    this.distanceMeters = 0,
    this.nameSimilarity = 0,
    this.alreadyClaimedByOther = false,
  });

  factory NearbyClaimCandidate.fromJson(Map<String, dynamic> j) {
    return NearbyClaimCandidate(
      placeId: (j['place_id'] ?? '').toString(),
      name: (j['name'] ?? '').toString(),
      fullAddress: (j['full_address'] ?? '').toString(),
      cityKabupaten: (j['city_kabupaten'] ?? '').toString(),
      rating: ((j['rating'] as num?) ?? 4.5).toDouble(),
      reviewsCount: ((j['reviews_count'] as num?) ?? 0).toInt(),
      distanceMeters: ((j['distance_meters'] as num?) ?? 0).toDouble(),
      nameSimilarity: ((j['name_similarity'] as num?) ?? 0).toDouble(),
      alreadyClaimedByOther: j['already_claimed_by_other'] == true,
    );
  }
}

class BusinessRadarListing {
  final String placeId;
  final String? claimExistingPlaceId;
  final String name;
  final String category;
  final double latitude;
  final double longitude;
  final String fullAddress;
  final String districtKecamatan;
  final String cityKabupaten;
  final String province;
  final bool isBusinessPriority;
  final bool enableCafeRadarPriority;
  final bool enableBeansRadarPriority;
  final double priorityBoostRadiusKm;
  final String priorityBadgeLabel;
  final String? logoUrl;
  final String? logoPublicId;
  final String? logoBlurHash;
  final List<BusinessRadarGalleryPhoto> galleryPhotos;
  final List<BusinessRadarFeaturedMenu> featuredMenus;
  final List<String> highlightsTags;
  final String? customTagline;
  final String? appVisitorPromoText;
  final String? googleMapsUrl;
  final String? googleReviewPlaceId;
  final String? whatsappNumber;
  final String? instagramHandle;
  final String? websiteUrl;
  final String descriptionAbout;
  final double rating;
  final int reviewsCount;
  final bool is24Hours;

  const BusinessRadarListing({
    this.placeId = '',
    this.claimExistingPlaceId,
    required this.name,
    this.category = 'SPECIALTY_CAFE',
    this.latitude = -6.9175,
    this.longitude = 107.6191,
    required this.fullAddress,
    this.districtKecamatan = '',
    required this.cityKabupaten,
    this.province = 'Indonesia',
    this.isBusinessPriority = true,
    this.enableCafeRadarPriority = true,
    this.enableBeansRadarPriority = false,
    this.priorityBoostRadiusKm = 7.0,
    this.priorityBadgeLabel = 'Rekomendasi',
    this.logoUrl,
    this.logoPublicId,
    this.logoBlurHash,
    this.galleryPhotos = const [],
    this.featuredMenus = const [],
    this.highlightsTags = const [],
    this.customTagline,
    this.appVisitorPromoText,
    this.googleMapsUrl,
    this.googleReviewPlaceId,
    this.whatsappNumber,
    this.instagramHandle,
    this.websiteUrl,
    this.descriptionAbout = '',
    this.rating = 4.9,
    this.reviewsCount = 1,
    this.is24Hours = false,
  });

  BusinessRadarListing copyWith({
    String? claimExistingPlaceId,
    String? name,
    String? category,
    double? latitude,
    double? longitude,
    String? fullAddress,
    String? cityKabupaten,
    bool? isBusinessPriority,
    bool? enableCafeRadarPriority,
    bool? enableBeansRadarPriority,
    double? priorityBoostRadiusKm,
    String? logoUrl,
    String? logoPublicId,
    String? logoBlurHash,
    List<BusinessRadarGalleryPhoto>? galleryPhotos,
    List<BusinessRadarFeaturedMenu>? featuredMenus,
    List<String>? highlightsTags,
    String? appVisitorPromoText,
    String? googleMapsUrl,
    String? whatsappNumber,
    String? instagramHandle,
    String? descriptionAbout,
  }) {
    return BusinessRadarListing(
      placeId: placeId,
      claimExistingPlaceId: claimExistingPlaceId ?? this.claimExistingPlaceId,
      name: name ?? this.name,
      category: category ?? this.category,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      fullAddress: fullAddress ?? this.fullAddress,
      districtKecamatan: districtKecamatan,
      cityKabupaten: cityKabupaten ?? this.cityKabupaten,
      province: province,
      isBusinessPriority: isBusinessPriority ?? this.isBusinessPriority,
      enableCafeRadarPriority:
          enableCafeRadarPriority ?? this.enableCafeRadarPriority,
      enableBeansRadarPriority:
          enableBeansRadarPriority ?? this.enableBeansRadarPriority,
      priorityBoostRadiusKm:
          priorityBoostRadiusKm ?? this.priorityBoostRadiusKm,
      priorityBadgeLabel: priorityBadgeLabel,
      logoUrl: logoUrl ?? this.logoUrl,
      logoPublicId: logoPublicId ?? this.logoPublicId,
      logoBlurHash: logoBlurHash ?? this.logoBlurHash,
      galleryPhotos: galleryPhotos ?? this.galleryPhotos,
      featuredMenus: featuredMenus ?? this.featuredMenus,
      highlightsTags: highlightsTags ?? this.highlightsTags,
      customTagline: customTagline,
      appVisitorPromoText: appVisitorPromoText ?? this.appVisitorPromoText,
      googleMapsUrl: googleMapsUrl ?? this.googleMapsUrl,
      googleReviewPlaceId: googleReviewPlaceId,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
      instagramHandle: instagramHandle ?? this.instagramHandle,
      websiteUrl: websiteUrl,
      descriptionAbout: descriptionAbout ?? this.descriptionAbout,
      rating: rating,
      reviewsCount: reviewsCount,
      is24Hours: is24Hours,
    );
  }

  Map<String, dynamic> toUpsertJson() => {
        if (claimExistingPlaceId != null && claimExistingPlaceId!.isNotEmpty)
          'claim_existing_place_id': claimExistingPlaceId,
        'name': name,
        'category': category,
        'latitude': latitude,
        'longitude': longitude,
        'full_address': fullAddress,
        'district_kecamatan': districtKecamatan,
        'city_kabupaten': cityKabupaten,
        'province': province,
        'is_business_priority': isBusinessPriority,
        'enable_cafe_radar_priority': enableCafeRadarPriority,
        'enable_beans_radar_priority': enableBeansRadarPriority,
        'priority_boost_radius_km': priorityBoostRadiusKm.clamp(5.0, 10.0),
        'priority_badge_label': priorityBadgeLabel,
        'logo_url': logoUrl,
        'logo_cloudinary_public_id': logoPublicId,
        'logo_blurhash': logoBlurHash,
        'gallery_photos': galleryPhotos.map((p) => p.toJson()).toList(),
        'featured_menus': featuredMenus.map((m) => m.toJson()).toList(),
        'highlights_tags': highlightsTags,
        'custom_tagline': customTagline,
        'app_visitor_promo_text': appVisitorPromoText,
        'google_maps_url': googleMapsUrl,
        'whatsapp_number': whatsappNumber,
        'instagram_handle': instagramHandle,
        'website_url': websiteUrl,
        'description_about': descriptionAbout,
        'is_24_hours': is24Hours,
      };

  factory BusinessRadarListing.fromDetailResponse(Map<String, dynamic> data) {
    final detail =
        (data['listing'] as Map?)?.cast<String, dynamic>() ?? const {};
    final card =
        (detail['card'] as Map?)?.cast<String, dynamic>() ?? const {};
    final photosRaw = detail['gallery_photos'] as List? ?? const [];
    final menusRaw = card['featured_menus'] as List? ?? const [];
    final tagsRaw = card['highlights_tags'] as List? ?? const [];

    return BusinessRadarListing(
      placeId: (card['id'] ?? '').toString(),
      name: (card['name'] ?? '').toString(),
      category: (card['category'] ?? 'SPECIALTY_CAFE').toString(),
      latitude: ((card['latitude'] as num?) ?? -6.9175).toDouble(),
      longitude: ((card['longitude'] as num?) ?? 107.6191).toDouble(),
      fullAddress: (card['full_address'] ?? '').toString(),
      districtKecamatan: (card['district_kecamatan'] ?? '').toString(),
      cityKabupaten: (card['city_kabupaten'] ?? 'Indonesia').toString(),
      province: (card['province'] ?? 'Indonesia').toString(),
      isBusinessPriority: data['is_priority_active'] == true,
      enableCafeRadarPriority: data['enable_cafe_radar_priority'] != false,
      enableBeansRadarPriority: data['enable_beans_radar_priority'] == true,
      priorityBoostRadiusKm:
          ((data['priority_boost_radius_km'] as num?) ?? 7.0)
              .toDouble()
              .clamp(5.0, 10.0),
      priorityBadgeLabel:
          (card['priority_badge_label'] ?? 'Rekomendasi').toString(),
      logoUrl: card['logo_url']?.toString(),
      galleryPhotos: photosRaw
          .whereType<Map>()
          .map((e) => BusinessRadarGalleryPhoto.fromJson(e.cast<String, dynamic>()))
          .toList(),
      featuredMenus: menusRaw
          .whereType<Map>()
          .map((e) => BusinessRadarFeaturedMenu.fromJson(e.cast<String, dynamic>()))
          .toList(),
      highlightsTags: tagsRaw.map((e) => e.toString()).toList(),
      customTagline: card['custom_tagline']?.toString(),
      appVisitorPromoText: card['app_visitor_promo_text']?.toString(),
      googleMapsUrl: card['google_maps_url']?.toString(),
      googleReviewPlaceId: detail['google_review_place_id']?.toString(),
      whatsappNumber: detail['whatsapp_number']?.toString(),
      instagramHandle: detail['instagram_handle']?.toString(),
      websiteUrl: detail['website_url']?.toString(),
      descriptionAbout: (detail['description_about'] ?? '').toString(),
      rating: ((card['rating'] as num?) ?? 4.9).toDouble(),
      reviewsCount: ((card['reviews_count'] as num?) ?? 1).toInt(),
      is24Hours: detail['is_24_hours'] == true,
    );
  }
}

class BusinessRadarDashboardPayload {
  final bool hasListing;
  final bool isPriorityActive;
  final BusinessRadarListing? listing;
  final BusinessRadarRoiSummary roi;
  final List<BusinessRadarFeaturedMenu> suggestedMenus;

  const BusinessRadarDashboardPayload({
    required this.hasListing,
    required this.isPriorityActive,
    this.listing,
    required this.roi,
    this.suggestedMenus = const [],
  });
}
