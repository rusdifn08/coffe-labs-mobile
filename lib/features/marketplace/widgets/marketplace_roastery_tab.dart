import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/optimized_coffee_image.dart';
import '../../../theme/app_theme.dart';
import '../../seller_store/domain/seller_store_models.dart';

/// Tab 2 Marketplace: Direktori Toko Resmi Marketplace (tanpa data dummy).
class MarketplaceRoasteryTab extends StatefulWidget {
  final List<PublicSellerStoreSummary> stores;
  final ValueChanged<PublicSellerStoreSummary> onOpenStore;

  const MarketplaceRoasteryTab({
    super.key,
    required this.stores,
    required this.onOpenStore,
  });

  @override
  State<MarketplaceRoasteryTab> createState() => _MarketplaceRoasteryTabState();
}

class _MarketplaceRoasteryTabState extends State<MarketplaceRoasteryTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final stores = widget.stores.where((s) {
      if (q.isEmpty) return true;
      return s.storeName.toLowerCase().contains(q) ||
          s.cityOrigin.toLowerCase().contains(q) ||
          s.storeDescription.toLowerCase().contains(q);
    }).toList(growable: false);

    return Column(
      children: [
        Container(
          color: AppTheme.primaryBrown,
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.of(context).padding.top + 12,
            16,
            14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.storefront_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Official Store Marketplace',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: const TextStyle(fontSize: 12.5, color: AppTheme.textDark),
                  decoration: const InputDecoration(
                    hintText: 'Cari nama toko atau kota (Jakarta, Bandung, Bali...)',
                    hintStyle: TextStyle(fontSize: 12, color: Color(0xFF9C8E82)),
                    prefixIcon: Icon(CupertinoIcons.search, size: 17, color: Color(0xFF9C8E82)),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: stores.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.store_mall_directory_outlined,
                            size: 46, color: AppTheme.textMuted),
                        SizedBox(height: 10),
                        Text(
                          'Belum Ada Toko Resmi Terdaftar',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textDark,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Pemilik kafe & roastery Business Plan dapat membuka toko di Toolkit Business → Pengaturan Marketplace.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                  itemCount: stores.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final s = stores[index];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFEDE4D7)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppTheme.bgCream,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFE7D9C6)),
                                ),
                                clipBehavior: Clip.antiAlias,
                                alignment: Alignment.center,
                                child: s.logoUrl.trim().isNotEmpty
                                    ? OptimizedCoffeeImage(
                                        imageUrlOrAsset: s.logoUrl,
                                        width: 44,
                                        height: 44,
                                        fit: BoxFit.cover,
                                      )
                                    : Text(
                                        s.storeName.isNotEmpty
                                            ? s.storeName[0].toUpperCase()
                                            : 'T',
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          color: AppTheme.primaryBrown,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            s.storeName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.textDark,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          CupertinoIcons.checkmark_seal_fill,
                                          size: 14,
                                          color: AppTheme.primaryBrown,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${s.cityOrigin} · ★ ${s.avgRating.toStringAsFixed(1)} · ${s.activeProductsCount} produk',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (s.storeDescription.trim().isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              s.storeDescription,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.textDark,
                                height: 1.35,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () => widget.onOpenStore(s),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryBrown,
                                side: BorderSide(
                                  color: AppTheme.primaryBrown.withValues(alpha: 0.4),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Kunjungi Toko Resmi',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
