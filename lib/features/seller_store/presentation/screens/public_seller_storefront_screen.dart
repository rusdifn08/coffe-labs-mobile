import 'dart:io' show Platform;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/optimized_coffee_image.dart';
import '../../../../theme/app_theme.dart';
import '../../../marketplace/widgets/shopee_coffee_product_card.dart';
import '../../data/services/seller_store_api_service.dart';
import '../../domain/seller_store_models.dart';

class PublicSellerStorefrontScreen extends ConsumerStatefulWidget {
  final String storeSlug;
  final PublicStorefrontPayload? initialPreviewData;

  const PublicSellerStorefrontScreen({
    super.key,
    required this.storeSlug,
    this.initialPreviewData,
  });

  @override
  ConsumerState<PublicSellerStorefrontScreen> createState() =>
      _PublicSellerStorefrontScreenState();
}

class _PublicSellerStorefrontScreenState
    extends ConsumerState<PublicSellerStorefrontScreen> {
  PublicStorefrontPayload? _data;
  bool _loading = true;
  String? _selectedShowcaseId;

  @override
  void initState() {
    super.initState();
    if (widget.initialPreviewData != null) {
      _data = widget.initialPreviewData;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final res = await ref
          .read(sellerStoreApiServiceProvider)
          .getPublicStorefront(widget.storeSlug);
      if (!mounted) return;
      setState(() {
        _data = res;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final payload = _data;
    if (_loading) {
      return Scaffold(
        backgroundColor: AppTheme.bgCream,
        appBar: AppBar(backgroundColor: AppTheme.bgCream),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (payload == null) {
      return Scaffold(
        backgroundColor: AppTheme.bgCream,
        appBar: AppBar(
          backgroundColor: AppTheme.bgCream,
          title: const Text('Toko Marketplace'),
        ),
        body: const Center(child: Text('Toko belum ditemukan atau tidak aktif.')),
      );
    }

    final store = payload.store;
    final products = _selectedShowcaseId == null
        ? payload.products
        : payload.products
            .where((p) => payload.productShowcaseIds[p.id] == _selectedShowcaseId)
            .toList();

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 168,
            pinned: true,
            backgroundColor: AppTheme.primaryBrown,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (store.bannerUrl != null && store.bannerUrl!.isNotEmpty)
                    OptimizedCoffeeImage(
                      imageUrlOrAsset: store.bannerUrl!,
                      width: double.infinity,
                      height: 168,
                      fit: BoxFit.cover,
                    )
                  else
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF2D1E14), Color(0xFF5C3A21)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  Container(color: Colors.black.withValues(alpha: 0.48)),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(52, 12, 16, 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: store.logoUrl.isNotEmpty
                                ? OptimizedCoffeeImage(
                                    imageUrlOrAsset: store.logoUrl,
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                  )
                                : Center(
                                    child: Text(
                                      store.storeName.isEmpty
                                          ? 'T'
                                          : store.storeName[0].toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.primaryBrown,
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        store.storeName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    const Icon(
                                      CupertinoIcons.checkmark_seal_fill,
                                      size: 15,
                                      color: Color(0xFFFDE68A),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${store.cityOrigin} • ★ ${store.avgRating.toStringAsFixed(1)} • ${products.length} Produk',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (store.isVacationMode)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDBA74)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.beach_access_rounded,
                        color: Color(0xFFC2410C)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        store.vacationNoticeText.isEmpty
                            ? 'Toko sedang libur sementara.'
                            : store.vacationNoticeText,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF9A3412),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (payload.vouchers.isNotEmpty)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 82,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  itemCount: payload.vouchers.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final v = payload.vouchers[idx];
                    return Container(
                      width: 196,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  v.discountBadge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFB91C1C),
                                  ),
                                ),
                                Text(
                                  'Kode: ${v.voucherCode}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              final messenger = ScaffoldMessenger.of(context);
                              Clipboard.setData(
                                  ClipboardData(text: v.voucherCode));
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Voucher "${v.voucherCode}" diklaim!'),
                                ),
                              );
                            },
                            child: const Text('Klaim'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          if (payload.showcases.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      selected: _selectedShowcaseId == null,
                      onSelected: (_) =>
                          setState(() => _selectedShowcaseId = null),
                    ),
                    for (final sc in payload.showcases)
                      ChoiceChip(
                        label: Text(sc.name),
                        selected: _selectedShowcaseId == sc.id,
                        onSelected: (_) =>
                            setState(() => _selectedShowcaseId = sc.id),
                      ),
                  ],
                ),
              ),
            ),
          products.isEmpty
              ? const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        'Belum ada produk aktif di toko ini.',
                        style: TextStyle(color: AppTheme.textMuted),
                      ),
                    ),
                  ),
                )
              : SliverPadding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 24),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 0.52,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, idx) =>
                          ShopeeCoffeeProductCard(product: products[idx]),
                      childCount: products.length,
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
