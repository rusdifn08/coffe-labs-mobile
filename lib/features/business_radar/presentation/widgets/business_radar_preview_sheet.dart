import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../../beans_radar/models/beans_radar_models.dart';
import '../../../beans_radar/presentation/widgets/coffee_radar_place_card.dart';
import '../../domain/business_radar_models.dart';

class BusinessRadarPreviewSheet extends StatelessWidget {
  final BusinessRadarListing listing;

  const BusinessRadarPreviewSheet({super.key, required this.listing});

  static Future<void> show(BuildContext context, BusinessRadarListing listing) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BusinessRadarPreviewSheet(listing: listing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fakeCard = RadarPlaceCard(
      id: listing.placeId.isEmpty ? 'preview-place' : listing.placeId,
      slug: 'preview-place',
      name: listing.name.isEmpty ? 'Nama Kafe / Roastery Anda' : listing.name,
      category: CoffeePlaceCategoryX.fromApi(listing.category),
      radarKind: listing.enableBeansRadarPriority && listing.enableCafeRadarPriority
          ? 'ROASTERY_AND_CAFE'
          : (listing.enableBeansRadarPriority ? 'BEAN_SELLER' : 'CAFE'),
      subCategories: listing.highlightsTags,
      latitude: listing.latitude,
      longitude: listing.longitude,
      h3Res7: '',
      fullAddress: listing.fullAddress.isEmpty
          ? 'Jl. Kopi Nusantara No. 12'
          : listing.fullAddress,
      districtKecamatan: listing.districtKecamatan,
      cityKabupaten:
          listing.cityKabupaten.isEmpty ? 'Bandung' : listing.cityKabupaten,
      province: listing.province,
      rating: listing.rating,
      reviewsCount: listing.reviewsCount,
      bayesianScore: listing.rating,
      priceLevel: 2,
      distanceMeters: 1200,
      distanceLabel: '1.2 km',
      walkEtaMin: null,
      rideEtaMin: 4,
      openStatus: const OpenStatusInfo(
        isOpenNow: true,
        isClosingSoon: false,
        statusLabelId: 'Buka • Tutup 22:00 WIB',
        timezoneAbbr: 'WIB',
      ),
      sellsRoastBeans: listing.enableBeansRadarPriority,
      servesCafe: listing.enableCafeRadarPriority,
      hasManualBrewV60: listing.highlightsTags
          .any((e) => e.toUpperCase().contains('V60') || e.toLowerCase().contains('manual brew')),
      featuredBeanSummary: listing.featuredMenus.isNotEmpty
          ? listing.featuredMenus.first.name
          : null,
      thumbnailUrl: listing.galleryPhotos.isNotEmpty
          ? listing.galleryPhotos.first.url
          : (listing.logoUrl ?? ''),
      isVerifiedPartner: true,
      isBusinessPriority: true,
      priorityBadgeLabel: listing.priorityBadgeLabel,
      priorityBoostRadiusKm: listing.priorityBoostRadiusKm,
      logoUrl: listing.logoUrl,
      appVisitorPromoText: listing.appVisitorPromoText,
      highlightsTags: listing.highlightsTags,
      featuredMenus: listing.featuredMenus.map((m) => m.toJson()).toList(),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pratinjau Tampilan di Radar User',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const Text(
                'Pin Peta Hijau Zamrud (Selalu di Lapisan Atas)',
                style: TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5DFD5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF059669).withValues(alpha: 0.45),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Text(
                      '✓ ★ ${listing.rating.toStringAsFixed(1)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Kartu Peringkat #1 (Radius Boost ${listing.priorityBoostRadiusKm.toStringAsFixed(1)} km)',
                style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 8),
              CoffeeRadarPlaceCard(
                place: fakeCard,
                isSelected: false,
                onTapCard: () {},
                onTapRoute: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}
