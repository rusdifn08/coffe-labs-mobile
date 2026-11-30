import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/widgets/optimized_coffee_image.dart';
import '../../../../models/marketplace_model.dart';
import '../../../../theme/app_theme.dart';
import '../../../marketplace/utils/currency_formatter.dart';
import '../../data/services/adaptive_photo_compressor_service.dart';
import '../../data/services/seller_store_api_service.dart';
import '../../domain/seller_store_models.dart';
import '../controllers/seller_store_controller.dart';
import 'public_seller_storefront_screen.dart';
import 'seller_orders_screen.dart';
import 'seller_product_editor_screen.dart';
import 'seller_products_list_screen.dart';
import 'seller_store_settings_screen.dart';
import 'seller_vouchers_showcases_screen.dart';

class SellerStoreHubScreen extends ConsumerStatefulWidget {
  final bool previewOnly;

  const SellerStoreHubScreen({super.key, this.previewOnly = false});

  @override
  ConsumerState<SellerStoreHubScreen> createState() =>
      _SellerStoreHubScreenState();
}

class _SellerStoreHubScreenState extends ConsumerState<SellerStoreHubScreen> {
  static const List<String> _allCouriers = [
    'JNE',
    'JNT',
    'SICEPAT',
    'ANTERAJA',
    'GOSEND_INSTANT',
    'SELF_PICKUP',
  ];

  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController(text: 'Jakarta Selatan');
  final _addressCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  final Set<String> _couriers = {'JNE', 'JNT', 'SICEPAT', 'SELF_PICKUP'};
  CompressedMediaResult? _logoMedia;
  CompressedMediaResult? _bannerMedia;
  String _importedLogoUrl = '';
  String? _importedBannerUrl;
  String? _linkedRoasteryId;
  bool _compressing = false;

  bool get _isTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(sellerStoreControllerProvider.notifier)
          .initialize(previewOnly: widget.previewOnly);
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _addressCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAndCompress(SellerAssetBudget budget) async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _compressing = true);
    try {
      final raw = await picked.readAsBytes();
      final res =
          await AdaptivePhotoCompressorService.compressBytes(raw, budget);
      if (!mounted) return;
      setState(() {
        if (budget == SellerAssetBudget.storeLogo) {
          _logoMedia = res;
        } else {
          _bannerMedia = res;
        }
      });
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengompres gambar: $e')),
      );
    } finally {
      if (mounted) setState(() => _compressing = false);
    }
  }

  void _applyRoasteryHint(SellerRoasteryImportHint hint) {
    setState(() {
      _linkedRoasteryId = hint.id;
      _nameCtrl.text = hint.name;
      if (hint.city.isNotEmpty) _cityCtrl.text = hint.city;
      if (hint.address.isNotEmpty) _addressCtrl.text = hint.address;
      if (hint.description.isNotEmpty) _descCtrl.text = hint.description;
      _importedLogoUrl = hint.logoUrl;
      _importedBannerUrl = hint.bannerUrl;
    });
  }

  Future<void> _submitOnboarding() async {
    final messenger = ScaffoldMessenger.of(context);
    final name = _nameCtrl.text.trim();
    final city = _cityCtrl.text.trim();
    if (name.isEmpty || city.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Nama toko dan kota asal pengiriman wajib diisi.'),
        ),
      );
      return;
    }

    final ctrl = ref.read(sellerStoreControllerProvider.notifier);
    final upLogo =
        await ctrl.uploadIfLive(_logoMedia, SellerAssetBudget.storeLogo);
    final upBanner =
        await ctrl.uploadIfLive(_bannerMedia, SellerAssetBudget.storeBanner);

    await ctrl.createStore(
      storeName: name,
      cityOrigin: city,
      pickupAddress: _addressCtrl.text.trim().isEmpty
          ? 'Alamat $city'
          : _addressCtrl.text.trim(),
      storeDescription: _descCtrl.text.trim().isEmpty
          ? 'Roastery & biji kopi pilihan di $city.'
          : _descCtrl.text.trim(),
      enabledCouriers:
          _couriers.isEmpty ? const ['JNE', 'JNT'] : _couriers.toList(),
      logoUrl: upLogo?.uploadedUrl ?? _importedLogoUrl,
      logoPublicId: upLogo?.publicId,
      logoBlurHash: upLogo?.blurHash ?? _logoMedia?.blurHash,
      logoSizeBytes: upLogo?.compressedSizeBytes ?? _logoMedia?.compressedSizeBytes ?? 0,
      bannerUrl: upBanner?.uploadedUrl ?? _importedBannerUrl,
      bannerPublicId: upBanner?.publicId,
      bannerBlurHash: upBanner?.blurHash ?? _bannerMedia?.blurHash,
      bannerSizeBytes:
          upBanner?.compressedSizeBytes ?? _bannerMedia?.compressedSizeBytes ?? 0,
      linkedRoasteryId: _linkedRoasteryId,
    );
  }

  void _openStorefront(SellerStoreState state) {
    final store = state.store;
    if (store == null) return;

    PublicStorefrontPayload? previewData;
    if (state.previewOnly || _isTestEnv) {
      final activeProducts = state.products
          .where((p) => p.lifecycleStatus == 'ACTIVE')
          .map(
            (p) => MarketplaceProduct(
              id: p.id,
              name: p.title,
              roasteryId: store.id,
              roasteryName: store.storeName,
              roasteryCity: store.cityOrigin,
              origin: p.originRegion,
              roastProfile: p.roastLevel,
              variety: 'Specialty Blend',
              process: p.postHarvestProcess,
              tastingNotes: p.tastingNotes,
              price100g: (p.priceIdr * 0.6).round(),
              price200g: p.priceIdr,
              price250g: (p.priceIdr * 1.15).round(),
              stock: p.stockQty,
              imageUrl: p.primaryImageUrl,
              roasteryLogoUrl: store.logoUrl,
              galleryImages: p.galleryUrls,
              altitudeMasl: p.altitudeMasl,
              description: p.description,
              category: p.category,
              soldCount: p.soldCount,
              originalPrice200g: p.originalPriceIdr,
              storeSlug: store.storeSlug,
              blurHash: p.primaryBlurHash,
              minPriceIdr: p.minPriceIdr,
              maxPriceIdr: p.maxPriceIdr,
              isPreorderFreshRoast: p.isPreorderFreshRoast,
              preorderDays: p.preorderDays,
            ),
          )
          .toList();
      previewData = PublicStorefrontPayload(
        store: PublicSellerStoreSummary(
          id: store.id,
          storeSlug: store.storeSlug,
          storeName: store.storeName,
          storeDescription: store.storeDescription,
          logoUrl: store.logoUrl,
          logoBlurHash: store.logoBlurHash,
          bannerUrl: store.bannerUrl,
          cityOrigin: store.cityOrigin,
          isVacationMode: store.isVacationMode,
          vacationNoticeText: store.vacationNoticeText,
          operatingHoursSummary: store.operatingHoursSummary,
          enabledCouriers: store.enabledCouriers,
          allowSelfPickup: store.allowSelfPickup,
          chatAutoReplyEnabled: store.chatAutoReplyEnabled,
          chatAutoReplyMessage: store.chatAutoReplyMessage,
          activeProductsCount: activeProducts.length,
          avgRating: store.avgRating,
        ),
        showcases: state.showcases,
        vouchers: state.vouchers,
        products: activeProducts,
        productShowcaseIds: {
          for (final p in state.products)
            if (p.showcaseId != null && p.showcaseId!.isNotEmpty)
              p.id: p.showcaseId!,
        },
      );
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PublicSellerStorefrontScreen(
          storeSlug: store.storeSlug,
          initialPreviewData: previewData,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SellerStoreState>(sellerStoreControllerProvider, (prev, next) {
      final notice = next.lastNotice;
      if (notice != null && notice != prev?.lastNotice) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(notice)),
        );
        ref.read(sellerStoreControllerProvider.notifier).clearNotice();
      }
    });

    final state = ref.watch(sellerStoreControllerProvider);

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Seller Hub Marketplace',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            if (state.previewOnly)
              const Text(
                'Mode Pratinjau (Business Plan)',
                style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
              ),
          ],
        ),
      ),
      body: state.isLoading && !state.hasStore && state.store == null
          ? const Center(child: CircularProgressIndicator())
          : (state.hasStore && state.store != null)
              ? _buildDashboard(state, state.store!)
              : _buildOnboarding(state),
    );
  }

  Widget _buildOnboarding(SellerStoreState state) {
    final hint = state.roasteryHint;
    final previewName = _nameCtrl.text.trim().isEmpty
        ? 'Nama Toko Roastery Anda'
        : _nameCtrl.text.trim();
    final previewCity =
        _cityCtrl.text.trim().isEmpty ? 'Indonesia' : _cityCtrl.text.trim();

    return ListView(
      key: const ValueKey('seller_onboarding_list'),
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFC2410C), Color(0xFF9A3412)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Buka Toko Resmi Coffee Labs',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Kelola katalog biji kopi, varian berat x gilingan, stok instan, voucher toko & pengiriman dalam 1 dasbor ala Seller Center.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (hint != null) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFFB45309),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Data Roastery Terdeteksi',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${hint.name} • ${hint.city}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  key: const Key('import_roastery_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFB45309),
                  ),
                  onPressed: () => _applyRoasteryHint(hint),
                  child: const Text('Impor 1-Tap'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECE2D6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pratinjau Header Toko',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Container(
                height: 76,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2D1E14), Color(0xFF5C3A21)],
                  ),
                  image: _bannerMedia != null
                      ? DecorationImage(
                          image: MemoryImage(
                            Uint8List.fromList(_bannerMedia!.webpBytes),
                          ),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white,
                      backgroundImage: _logoMedia != null
                          ? MemoryImage(
                              Uint8List.fromList(_logoMedia!.webpBytes),
                            )
                          : null,
                      child: _logoMedia == null
                          ? const Icon(
                              Icons.storefront_rounded,
                              color: AppTheme.primaryBrown,
                            )
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            previewName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            'Dikirim dari $previewCity',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _compressing
                        ? null
                        : () => _pickAndCompress(SellerAssetBudget.storeLogo),
                    icon: const Icon(Icons.account_circle_outlined, size: 17),
                    label: const Text('Logo WebP (≤35KB)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _compressing
                        ? null
                        : () => _pickAndCompress(SellerAssetBudget.storeBanner),
                    icon: const Icon(Icons.panorama_outlined, size: 17),
                    label: const Text('Banner WebP (≤80KB)'),
                  ),
                ],
              ),
              if (_logoMedia != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Logo: ${_logoMedia!.formattedBadge}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF047857),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (_bannerMedia != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Banner: ${_bannerMedia!.formattedBadge}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF047857),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECE2D6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('onboarding_store_name_field'),
                controller: _nameCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Nama Toko / Roastery *',
                  hintText: 'Mis. Kobar Specialty Roastery',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('onboarding_city_field'),
                controller: _cityCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Kota Asal Pengiriman *',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('onboarding_address_field'),
                controller: _addressCtrl,
                decoration: const InputDecoration(
                  labelText: 'Alamat Pick-Up Kurir',
                  hintText: 'Jl. Kemang Raya No. 12',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('onboarding_desc_field'),
                controller: _descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Singkat Toko',
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Kurir Pengiriman Didukung',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _allCouriers.map((c) {
                  return FilterChip(
                    label: Text(c),
                    selected: _couriers.contains(c),
                    onSelected: (sel) {
                      setState(() {
                        if (sel) {
                          _couriers.add(c);
                        } else {
                          _couriers.remove(c);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('onboarding_open_store_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC2410C),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: state.isSaving ? null : _submitOnboarding,
            icon: const Icon(Icons.storefront_rounded, size: 19),
            label: Text(
              state.isSaving
                  ? 'Membuka Toko...'
                  : 'Buka Toko Marketplace Sekarang',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDashboard(SellerStoreState state, SellerStoreProfile store) {
    final ctrl = ref.read(sellerStoreControllerProvider.notifier);
    final toShipCount = state.orders.isNotEmpty
        ? state.orders.where((o) => o.fulfillmentStatus == 'TO_SHIP').length
        : state.orderCounters.toShipCount;
    final shippingCount = state.orders.isNotEmpty
        ? state.orders.where((o) => o.fulfillmentStatus == 'SHIPPING').length
        : state.orderCounters.shippingCount;
    final completedCount = state.orders.isNotEmpty
        ? state.orders.where((o) => o.fulfillmentStatus == 'COMPLETED').length
        : state.orderCounters.completedCount;
    final cancelledCount = state.orders.isNotEmpty
        ? state.orders.where((o) => o.fulfillmentStatus == 'CANCELLED').length
        : state.orderCounters.cancelledCount;

    return ListView(
      key: const ValueKey('seller_dashboard_list'),
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFECE2D6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipOval(
                    child: store.logoUrl.isNotEmpty
                        ? OptimizedCoffeeImage(
                            imageUrlOrAsset: store.logoUrl,
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            width: 52,
                            height: 52,
                            color: const Color(0xFFFFF7ED),
                            child: const Icon(
                              Icons.storefront_rounded,
                              color: Color(0xFFC2410C),
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.storeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${store.cityOrigin} • ★ ${store.avgRating.toStringAsFixed(1)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: store.isVacationMode
                          ? const Color(0xFFFEF2F2)
                          : const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      store.isVacationMode ? 'Libur' : 'Buka',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: store.isVacationMode
                            ? const Color(0xFFB91C1C)
                            : const Color(0xFF047857),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const Key('seller_view_storefront_btn'),
                    onPressed: () => _openStorefront(state),
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    label: const Text('Lihat Toko'),
                  ),
                  OutlinedButton.icon(
                    key: const Key('seller_open_settings_btn'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SellerStoreSettingsScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: const Text('Atur Toko'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFECE2D6)),
          ),
          child: Row(
            children: [
              const Icon(Icons.beach_access_outlined, color: Color(0xFFC2410C)),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mode Toko Libur Cepat',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Jeda pesanan masuk sementara tanpa hapus produk',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: const Key('seller_quick_vacation_switch'),
                value: store.isVacationMode,
                onChanged: (v) =>
                    ctrl.saveSettings(store.copyWith(isVacationMode: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECE2D6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Status Pesanan Saya',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('seller_orders_history_btn'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const SellerOrdersScreen(),
                      ),
                    ),
                    child: const Text('Kelola Pesanan >'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _OrderStatTile(
                    label: 'Perlu Kirim',
                    count: toShipCount,
                    onTap: () => _pushOrdersTab(0),
                  ),
                  _OrderStatTile(
                    label: 'Dikirim',
                    count: shippingCount,
                    onTap: () => _pushOrdersTab(1),
                  ),
                  _OrderStatTile(
                    label: 'Selesai',
                    count: completedCount,
                    onTap: () => _pushOrdersTab(2),
                  ),
                  _OrderStatTile(
                    label: 'Dibatalkan',
                    count: cancelledCount,
                    onTap: () => _pushOrdersTab(3),
                  ),
                ],
              ),
              const Divider(height: 20),
              Text(
                'Omzet Bulan Ini: ${CurrencyFormatter.formatRp(state.orderCounters.monthlyRevenueIdr)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF047857),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Pusat Pengelolaan Toko',
          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final tileWidth = (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _SellerMenuTile(
                  key: const Key('seller_menu_my_products'),
                  width: tileWidth,
                  icon: Icons.inventory_2_outlined,
                  color: const Color(0xFFC2410C),
                  title: 'Produk Saya',
                  subtitle: '${state.products.length} SKU terdaftar',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SellerProductsListScreen(),
                    ),
                  ),
                ),
                _SellerMenuTile(
                  key: const Key('seller_menu_add_product'),
                  width: tileWidth,
                  icon: Icons.add_box_outlined,
                  color: const Color(0xFF047857),
                  title: 'Tambah Produk',
                  subtitle: 'WebP ≤90KB + Varian',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SellerProductEditorScreen(),
                    ),
                  ),
                ),
                _SellerMenuTile(
                  key: const Key('seller_menu_vouchers'),
                  width: tileWidth,
                  icon: Icons.confirmation_number_outlined,
                  color: const Color(0xFFB45309),
                  title: 'Voucher & Promo',
                  subtitle: '${state.vouchers.length} promo toko',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          const SellerVouchersShowcasesScreen(initialTab: 0),
                    ),
                  ),
                ),
                _SellerMenuTile(
                  key: const Key('seller_menu_showcases'),
                  width: tileWidth,
                  icon: Icons.collections_bookmark_outlined,
                  color: const Color(0xFF4338CA),
                  title: 'Etalase Toko',
                  subtitle: '${state.showcases.length} etalase aktif',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          const SellerVouchersShowcasesScreen(initialTab: 1),
                    ),
                  ),
                ),
                _SellerMenuTile(
                  key: const Key('seller_menu_shipping'),
                  width: tileWidth,
                  icon: Icons.local_shipping_outlined,
                  color: const Color(0xFF0369A1),
                  title: 'Jasa Kirim & Alamat',
                  subtitle: '${store.enabledCouriers.length} kurir aktif',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SellerStoreSettingsScreen(),
                    ),
                  ),
                ),
                _SellerMenuTile(
                  key: const Key('seller_menu_settings'),
                  width: tileWidth,
                  icon: Icons.chat_bubble_outline_rounded,
                  color: const Color(0xFF6D28D9),
                  title: 'Auto-Reply & Pengaturan',
                  subtitle:
                      store.chatAutoReplyEnabled ? 'Auto-Reply Aktif' : 'Nonaktif',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SellerStoreSettingsScreen(),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  void _pushOrdersTab(int tab) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SellerOrdersScreen(initialTab: tab)),
    );
  }
}

class _OrderStatTile extends StatelessWidget {
  final String label;
  final int count;
  final VoidCallback onTap;

  const _OrderStatTile({
    required this.label,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            children: [
              Text(
                '$count',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFC2410C),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SellerMenuTile extends StatelessWidget {
  final double width;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SellerMenuTile({
    super.key,
    required this.width,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECE2D6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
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
      ),
    );
  }
}
