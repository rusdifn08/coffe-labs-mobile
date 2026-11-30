import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/optimized_coffee_image.dart';
import '../../../../theme/app_theme.dart';
import '../../../marketplace/utils/currency_formatter.dart';
import '../../models/beans_radar_models.dart';

class CoffeeRadarPlaceCard extends StatelessWidget {
  final RadarPlaceCard place;
  final bool isSelected;
  final VoidCallback onTapCard;
  final VoidCallback onTapRoute;
  final VoidCallback? onTapLineup;

  const CoffeeRadarPlaceCard({
    super.key,
    required this.place,
    required this.isSelected,
    required this.onTapCard,
    required this.onTapRoute,
    this.onTapLineup,
  });

  @override
  Widget build(BuildContext context) {
    final openStatus = place.openStatus;
    final statusColor = !openStatus.isOpenNow
        ? const Color(0xFFDC2626)
        : (openStatus.isClosingSoon
            ? const Color(0xFFD97706)
            : const Color(0xFF16A34A));

    final isPriority = place.isBusinessPriority;
    final rawBadge = (place.priorityBadgeLabel ?? '').trim();
    final badgeText = rawBadge.isEmpty
        ? '✓ Rekomendasi'
        : (rawBadge.startsWith('✓') ? rawBadge : '✓ $rawBadge');
    final promoText = (place.appVisitorPromoText ?? '').trim();
    final tagline = (place.customTagline ?? '').trim();
    final hasLogo = (place.logoUrl ?? '').trim().isNotEmpty;

    return RepaintBoundary(
      child: Material(
        color: isPriority
            ? (isSelected ? const Color(0xFFECFDF5) : const Color(0xFFF6FEF9))
            : (isSelected ? const Color(0xFFFFFBF4) : Colors.white),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTapCard,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isPriority
                    ? (isSelected
                        ? const Color(0xFF059669)
                        : const Color(0xFF10B981))
                    : (isSelected
                        ? AppTheme.primaryBrown
                        : AppTheme.primaryBrown.withValues(alpha: 0.14)),
                width: isPriority ? (isSelected ? 2.0 : 1.5) : (isSelected ? 1.6 : 1.0),
              ),
              boxShadow: isPriority
                  ? [
                      BoxShadow(
                        color: const Color(0xFF10B981).withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isPriority) ...[
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF059669),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badgeText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (promoText.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              '🎁 $promoText',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 86,
                      height: 86,
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 86,
                              height: 86,
                              color: AppTheme.bgCream,
                              child: OptimizedCoffeeImage(
                                imageUrlOrAsset: place.thumbnailUrl ?? '',
                                width: 86,
                                height: 86,
                                fit: BoxFit.cover,
                                errorWidget: Center(
                                  child: Icon(
                                    place.category.iconData,
                                    size: 32,
                                    color: isPriority
                                        ? const Color(0xFF059669)
                                        : AppTheme.primaryBrown,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (hasLogo)
                            Positioned(
                              right: 4,
                              bottom: 4,
                              child: Container(
                                width: 28,
                                height: 28,
                                padding: const EdgeInsets.all(1.5),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isPriority
                                        ? const Color(0xFF10B981)
                                        : AppTheme.primaryBrown
                                            .withValues(alpha: 0.35),
                                    width: 1.4,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.14),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: OptimizedCoffeeImage(
                                    imageUrlOrAsset: place.logoUrl!,
                                    width: 25,
                                    height: 25,
                                    fit: BoxFit.cover,
                                    errorWidget: const Icon(
                                      Icons.storefront_rounded,
                                      size: 14,
                                      color: Color(0xFF059669),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  place.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textDark,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                              if (place.isVerifiedPartner) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  CupertinoIcons.checkmark_seal_fill,
                                  size: 15,
                                  color: AppTheme.primaryBrown,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (place.rating > 0)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      CupertinoIcons.star_fill,
                                      size: 12,
                                      color: Color(0xFFF59E0B),
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${place.rating.toStringAsFixed(1)} ${place.formattedReviewsCount}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.accentGold.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  place.etaDisplayLabel,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primaryBrown,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: statusColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  '${openStatus.statusLabelId} • ${place.category.fullLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            place.fullAddress.isNotEmpty
                                ? place.fullAddress
                                : '${place.districtKecamatan}, ${place.cityKabupaten}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.textMuted,
                            ),
                          ),
                          if (tagline.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              tagline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                fontStyle: FontStyle.italic,
                                color: isPriority
                                    ? const Color(0xFF047857)
                                    : AppTheme.primaryBrown,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (place.radarKind == 'ROASTERY_AND_CAFE')
                      _MiniTagChip(
                        label: 'Cafe & Penjual Beans',
                        isPriority: isPriority,
                      ),
                    if (place.hasManualBrewV60)
                      _MiniTagChip(
                        label: 'Manual Brew V60',
                        isPriority: isPriority,
                      ),
                    if (place.sellsRoastBeans && place.radarKind != 'ROASTERY_AND_CAFE')
                      _MiniTagChip(
                        label: 'Jual Biji Kopi',
                        isPriority: isPriority,
                      ),
                    if (place.featuredBeanSummary != null &&
                        place.featuredBeanSummary!.trim().isNotEmpty)
                      _MiniTagChip(
                        label: place.featuredBeanSummary!,
                        isPriority: isPriority,
                      ),
                    for (final tag in place.highlightsTags.take(3))
                      _MiniTagChip(
                        label: tag,
                        isPriority: isPriority,
                      ),
                  ],
                ),
                if (place.featuredMenus.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isPriority
                          ? const Color(0xFFECFDF5).withValues(alpha: 0.72)
                          : AppTheme.bgCream.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isPriority
                            ? const Color(0xFFA7F3D0)
                            : AppTheme.primaryBrown.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final menu in place.featuredMenus.take(2))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1.5),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_cafe_rounded,
                                  size: 12,
                                  color: isPriority
                                      ? const Color(0xFF059669)
                                      : AppTheme.primaryBrown,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    (menu['name'] ?? '').toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  CurrencyFormatter.formatRp(
                                    ((menu['price_idr'] as num?) ?? 0).toInt(),
                                  ),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: isPriority
                                        ? const Color(0xFF047857)
                                        : AppTheme.primaryBrown,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onTapRoute,
                        icon: const Icon(Icons.alt_route_rounded, size: 14),
                        label: const Text(
                          'Lihat Rute',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primaryBrown,
                          side: BorderSide(
                            color: AppTheme.primaryBrown.withValues(alpha: 0.35),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onTapLineup ?? onTapCard,
                        icon: Icon(
                          onTapLineup != null
                              ? CupertinoIcons.bag_fill
                              : CupertinoIcons.info_circle,
                          size: 14,
                        ),
                        label: Text(
                          onTapLineup != null ? 'Lihat Lineup' : 'Detail Toko',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isPriority
                              ? const Color(0xFF059669)
                              : AppTheme.primaryBrown,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniTagChip extends StatelessWidget {
  final String label;
  final bool isPriority;

  const _MiniTagChip({
    required this.label,
    this.isPriority = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isPriority ? const Color(0xFFECFDF5) : AppTheme.bgCream,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: isPriority ? const Color(0xFF047857) : AppTheme.primaryBrown,
        ),
      ),
    );
  }
}
