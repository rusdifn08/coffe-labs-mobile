import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/optimized_coffee_image.dart';
import '../../../theme/app_theme.dart';
import '../../seller_store/domain/seller_store_models.dart';

/// Strip jaminan mutu specialty coffee + rail horizontal Toko Resmi Seller Hub
/// bergaya Tokopedia Official Store / Shopee Mall (tanpa data dummy).
class MarketplaceOfficialRoasteryRail extends StatelessWidget {
  final List<PublicSellerStoreSummary> stores;
  final String? selectedStoreId;
  final ValueChanged<PublicSellerStoreSummary> onStoreSelected;
  final VoidCallback onSeeAllStores;

  const MarketplaceOfficialRoasteryRail({
    super.key,
    required this.stores,
    required this.selectedStoreId,
    required this.onStoreSelected,
    required this.onSeeAllStores,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFFAF5EE),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE7D9C6)),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _TrustPill(
                icon: CupertinoIcons.checkmark_seal_fill,
                label: 'Toko Resmi Bisnis',
              ),
              _TrustPill(
                icon: CupertinoIcons.flame_fill,
                label: 'Produk Terkurasi',
              ),
              _TrustPill(
                icon: CupertinoIcons.qrcode,
                label: 'QRIS 0% Admin',
              ),
            ],
          ),
        ),
        if (stores.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  size: 16,
                  color: AppTheme.primaryBrown,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Toko Resmi Pilihan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onSeeAllStores,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Lihat Semua',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryBrown,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(
                        CupertinoIcons.chevron_right,
                        size: 13,
                        color: AppTheme.primaryBrown,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: stores.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final s = stores[index];
                final isSelected = s.id == selectedStoreId;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onStoreSelected(s),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 176,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primaryBrown.withValues(alpha: 0.08)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.primaryBrown
                            : const Color(0xFFEDE4D7),
                        width: isSelected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppTheme.bgCream,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: const Color(0xFFE7D9C6)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          alignment: Alignment.center,
                          child: s.logoUrl.trim().isNotEmpty
                              ? OptimizedCoffeeImage(
                                  imageUrlOrAsset: s.logoUrl,
                                  width: 42,
                                  height: 42,
                                  fit: BoxFit.cover,
                                )
                              : Text(
                                  s.storeName.isNotEmpty
                                      ? s.storeName[0].toUpperCase()
                                      : 'T',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.primaryBrown,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.storeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: isSelected
                                      ? AppTheme.primaryBrown
                                      : AppTheme.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.cityOrigin,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 12,
                                    color: Color(0xFFF59E0B),
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    s.avgRating.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      '· ${s.activeProductsCount} produk',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _TrustPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TrustPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: AppTheme.primaryBrown),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
