import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/marketplace_service.dart';
import '../../data/services/seller_store_api_service.dart';
import '../../domain/seller_store_models.dart';

class SellerStoreState {
  final bool isLoading;
  final bool isSaving;
  final bool hasStore;
  final bool previewOnly;
  final SellerStoreProfile? store;
  final SellerDashboardOrderCounters orderCounters;
  final SellerProductCounts productCounts;
  final List<SellerShowcaseModel> showcases;
  final List<SellerVoucherModel> vouchers;
  final List<SellerProductModel> products;
  final List<SellerOrderModel> orders;
  final SellerRoasteryImportHint? roasteryHint;
  final String? lastNotice;

  const SellerStoreState({
    this.isLoading = false,
    this.isSaving = false,
    this.hasStore = false,
    this.previewOnly = false,
    this.store,
    this.orderCounters = const SellerDashboardOrderCounters(),
    this.productCounts = const SellerProductCounts(),
    this.showcases = const [],
    this.vouchers = const [],
    this.products = const [],
    this.orders = const [],
    this.roasteryHint,
    this.lastNotice,
  });

  SellerStoreState copyWith({
    bool? isLoading,
    bool? isSaving,
    bool? hasStore,
    bool? previewOnly,
    SellerStoreProfile? store,
    SellerDashboardOrderCounters? orderCounters,
    SellerProductCounts? productCounts,
    List<SellerShowcaseModel>? showcases,
    List<SellerVoucherModel>? vouchers,
    List<SellerProductModel>? products,
    List<SellerOrderModel>? orders,
    SellerRoasteryImportHint? roasteryHint,
    String? lastNotice,
    bool clearNotice = false,
  }) {
    return SellerStoreState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      hasStore: hasStore ?? this.hasStore,
      previewOnly: previewOnly ?? this.previewOnly,
      store: store ?? this.store,
      orderCounters: orderCounters ?? this.orderCounters,
      productCounts: productCounts ?? this.productCounts,
      showcases: showcases ?? this.showcases,
      vouchers: vouchers ?? this.vouchers,
      products: products ?? this.products,
      orders: orders ?? this.orders,
      roasteryHint: roasteryHint ?? this.roasteryHint,
      lastNotice: clearNotice ? null : (lastNotice ?? this.lastNotice),
    );
  }
}

final sellerStoreControllerProvider =
    NotifierProvider<SellerStoreNotifier, SellerStoreState>(
  SellerStoreNotifier.new,
);

class SellerStoreNotifier extends Notifier<SellerStoreState> {
  bool get _isTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  SellerStoreState build() => const SellerStoreState();

  Future<void> initialize({bool previewOnly = false}) async {
    state = state.copyWith(previewOnly: previewOnly);
    if (previewOnly || _isTestEnv) return;
    await loadAll();
  }

  Future<void> loadAll() async {
    if (_isTestEnv || state.previewOnly) return;
    state = state.copyWith(isLoading: true);
    try {
      final api = ref.read(sellerStoreApiServiceProvider);
      final dash = await api.getDashboard();
      if (!dash.hasStore) {
        state = state.copyWith(
          isLoading: false,
          hasStore: false,
          roasteryHint: dash.roasteryHint,
        );
        return;
      }
      final results = await Future.wait([
        api.listProducts(),
        api.listOrders(),
      ]);
      state = state.copyWith(
        isLoading: false,
        hasStore: true,
        store: dash.store,
        orderCounters: dash.orderCounters,
        productCounts: _recount(results[0] as List<SellerProductModel>),
        showcases: dash.showcases,
        vouchers: dash.vouchers,
        products: results[0] as List<SellerProductModel>,
        orders: results[1] as List<SellerOrderModel>,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<CompressedMediaResult?> uploadIfLive(
    CompressedMediaResult? media,
    SellerAssetBudget budget,
  ) async {
    if (media == null) return null;
    if (state.previewOnly || _isTestEnv) return media;
    try {
      return await ref
          .read(sellerStoreApiServiceProvider)
          .uploadCompressedAsset(media, budget);
    } catch (_) {
      return media;
    }
  }

  Future<bool> createStore({
    required String storeName,
    required String cityOrigin,
    required String pickupAddress,
    required String storeDescription,
    required List<String> enabledCouriers,
    String logoUrl = '',
    String? logoPublicId,
    String? logoBlurHash,
    int logoSizeBytes = 0,
    String? bannerUrl,
    String? bannerPublicId,
    String? bannerBlurHash,
    int bannerSizeBytes = 0,
    String? linkedRoasteryId,
  }) async {
    state = state.copyWith(isSaving: true);
    if (state.previewOnly || _isTestEnv) {
      final created = SellerStoreProfile(
        id: 'store-preview',
        storeSlug: storeName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-'),
        storeName: storeName,
        storeDescription: storeDescription,
        logoUrl: logoUrl,
        logoBlurHash: logoBlurHash,
        logoSizeBytes: logoSizeBytes,
        bannerUrl: bannerUrl,
        bannerBlurHash: bannerBlurHash,
        bannerSizeBytes: bannerSizeBytes,
        cityOrigin: cityOrigin,
        pickupAddress: pickupAddress,
        enabledCouriers: enabledCouriers,
      );
      state = state.copyWith(
        isSaving: false,
        hasStore: true,
        store: created,
        showcases: const [
          SellerShowcaseModel(id: 'sc-1', name: 'Produk Unggulan', displayOrder: 1),
          SellerShowcaseModel(id: 'sc-2', name: 'Biji Kopi Segar', displayOrder: 2),
        ],
        lastNotice: 'Toko "$storeName" berhasil dibuka!',
      );
      return true;
    }
    try {
      final created = await ref.read(sellerStoreApiServiceProvider).createStore({
        'store_name': storeName,
        'store_description': storeDescription,
        'logo_url': logoUrl.isEmpty
            ? 'https://res.cloudinary.com/coffeelabs/image/upload/v1/coffeelabs/default_store_logo.webp'
            : logoUrl,
        'logo_cloudinary_public_id': logoPublicId,
        'logo_blurhash': logoBlurHash,
        'logo_size_bytes': logoSizeBytes,
        'banner_url': bannerUrl,
        'banner_cloudinary_public_id': bannerPublicId,
        'banner_blurhash': bannerBlurHash,
        'banner_size_bytes': bannerSizeBytes,
        'city_origin': cityOrigin,
        'pickup_address': pickupAddress,
        'enabled_couriers': enabledCouriers,
        'allow_self_pickup': enabledCouriers.contains('SELF_PICKUP'),
        'linked_roastery_id': linkedRoasteryId,
      });
      state = state.copyWith(
        isSaving: false,
        hasStore: true,
        store: created,
        lastNotice: 'Toko resmi "$storeName" berhasil dibuka!',
      );
      await loadAll();
      await MarketplaceService.instance.refreshFromServer();
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, lastNotice: 'Gagal membuat toko: $e');
      return false;
    }
  }

  Future<bool> saveSettings(SellerStoreProfile next) async {
    state = state.copyWith(isSaving: true, store: next);
    if (state.previewOnly || _isTestEnv) {
      state = state.copyWith(
        isSaving: false,
        lastNotice: 'Pengaturan toko disimpan!',
      );
      return true;
    }
    try {
      final updated =
          await ref.read(sellerStoreApiServiceProvider).updateSettings(next);
      state = state.copyWith(
        isSaving: false,
        store: updated,
        lastNotice: 'Pengaturan toko berhasil diperbarui!',
      );
      await MarketplaceService.instance.refreshFromServer();
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, lastNotice: 'Gagal menyimpan pengaturan: $e');
      return false;
    }
  }

  Future<bool> upsertProduct({
    String? existingId,
    required Map<String, dynamic> apiPayload,
    required SellerProductModel optimisticModel,
  }) async {
    state = state.copyWith(isSaving: true);
    if (state.previewOnly || _isTestEnv) {
      final list = [...state.products];
      final idx = existingId != null
          ? list.indexWhere((p) => p.id == existingId)
          : -1;
      if (idx >= 0) {
        list[idx] = optimisticModel;
      } else {
        list.insert(0, optimisticModel);
      }
      state = state.copyWith(
        isSaving: false,
        products: list,
        productCounts: _recount(list),
        lastNotice: 'Produk "${optimisticModel.title}" disimpan!',
      );
      return true;
    }
    try {
      final saved = await ref
          .read(sellerStoreApiServiceProvider)
          .upsertProduct(apiPayload, existingId: existingId);
      final list = [...state.products];
      final idx = list.indexWhere((p) => p.id == saved.id);
      if (idx >= 0) {
        list[idx] = saved;
      } else {
        list.insert(0, saved);
      }
      state = state.copyWith(
        isSaving: false,
        products: list,
        productCounts: _recount(list),
        lastNotice: 'Produk "${saved.title}" tayang di Marketplace!',
      );
      await MarketplaceService.instance.refreshFromServer();
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, lastNotice: 'Gagal menyimpan produk: $e');
      return false;
    }
  }

  Future<void> quickUpdatePriceStock(
    SellerProductModel item, {
    required int priceIdr,
    required int stockQty,
    List<SellerVariantModel> variants = const [],
  }) async {
    final nextStatus = item.lifecycleStatus == 'DRAFT' ||
            item.lifecycleStatus == 'ARCHIVED'
        ? item.lifecycleStatus
        : (stockQty <= 0 ? 'OUT_OF_STOCK' : 'ACTIVE');
    final list = state.products.map((p) {
      return p.id == item.id
          ? p.copyWith(
              priceIdr: priceIdr,
              stockQty: stockQty,
              lifecycleStatus: nextStatus,
              variants: variants.isEmpty ? p.variants : variants,
            )
          : p;
    }).toList();
    state = state.copyWith(
      products: list,
      productCounts: _recount(list),
      lastNotice: 'Harga & stok diperbarui instan!',
    );
    if (state.previewOnly || _isTestEnv) return;
    try {
      await ref.read(sellerStoreApiServiceProvider).quickPriceStock(
            item.id,
            priceIdr: priceIdr,
            stockQty: stockQty,
            variants: variants,
          );
      await MarketplaceService.instance.refreshFromServer();
    } catch (_) {}
  }

  Future<void> toggleArchiveProduct(SellerProductModel item) async {
    final next = item.lifecycleStatus == 'ARCHIVED' ? 'ACTIVE' : 'ARCHIVED';
    final list = state.products
        .map((p) => p.id == item.id ? p.copyWith(lifecycleStatus: next) : p)
        .toList();
    state = state.copyWith(
      products: list,
      productCounts: _recount(list),
      lastNotice: next == 'ARCHIVED' ? 'Produk diarsipkan.' : 'Produk diaktifkan kembali.',
    );
    if (state.previewOnly || _isTestEnv) return;
    try {
      await ref.read(sellerStoreApiServiceProvider).updateProductStatus(item.id, next);
      await MarketplaceService.instance.refreshFromServer();
    } catch (_) {}
  }

  Future<void> duplicateProduct(SellerProductModel item) async {
    if (state.previewOnly || _isTestEnv) {
      final copy = SellerProductModel(
        id: 'copy-${DateTime.now().millisecondsSinceEpoch}',
        storeId: item.storeId,
        showcaseId: item.showcaseId,
        title: '${item.title} (Salinan)',
        category: item.category,
        originRegion: item.originRegion,
        postHarvestProcess: item.postHarvestProcess,
        roastLevel: item.roastLevel,
        priceIdr: item.priceIdr,
        stockQty: item.stockQty,
        primaryImageUrl: item.primaryImageUrl,
        lifecycleStatus: 'DRAFT',
        hasVariants: item.hasVariants,
        variants: item.variants,
      );
      final list = [copy, ...state.products];
      state = state.copyWith(
        products: list,
        productCounts: _recount(list),
        lastNotice: 'Produk diduplikasi ke Draf.',
      );
      return;
    }
    try {
      final saved =
          await ref.read(sellerStoreApiServiceProvider).duplicateProduct(item.id);
      final list = [saved, ...state.products];
      state = state.copyWith(
        products: list,
        productCounts: _recount(list),
        lastNotice: 'Produk diduplikasi ke Draf.',
      );
    } catch (_) {}
  }

  Future<void> deleteProduct(String productId) async {
    final list = state.products.where((p) => p.id != productId).toList();
    state = state.copyWith(
      products: list,
      productCounts: _recount(list),
      lastNotice: 'Produk dihapus.',
    );
    if (state.previewOnly || _isTestEnv) return;
    try {
      await ref.read(sellerStoreApiServiceProvider).deleteProduct(productId);
      await MarketplaceService.instance.refreshFromServer();
    } catch (_) {}
  }

  Future<void> createShowcase(String name) async {
    if (state.previewOnly || _isTestEnv) {
      final next = [
        ...state.showcases,
        SellerShowcaseModel(
          id: 'sc-${DateTime.now().millisecondsSinceEpoch}',
          name: name,
        ),
      ];
      state = state.copyWith(showcases: next, lastNotice: 'Etalase "$name" dibuat.');
      return;
    }
    try {
      final created =
          await ref.read(sellerStoreApiServiceProvider).createShowcase(name);
      state = state.copyWith(
        showcases: [...state.showcases, created],
        lastNotice: 'Etalase "$name" dibuat.',
      );
    } catch (_) {}
  }

  Future<void> deleteShowcase(String id) async {
    state = state.copyWith(
      showcases: state.showcases.where((s) => s.id != id).toList(),
    );
    if (state.previewOnly || _isTestEnv) return;
    try {
      await ref.read(sellerStoreApiServiceProvider).deleteShowcase(id);
    } catch (_) {}
  }

  Future<void> createVoucher(Map<String, dynamic> body) async {
    if (state.previewOnly || _isTestEnv) {
      final v = SellerVoucherModel(
        id: 'vc-${DateTime.now().millisecondsSinceEpoch}',
        voucherCode: (body['voucher_code'] ?? 'PROMO').toString().toUpperCase(),
        title: (body['title'] ?? 'Promo Toko').toString(),
        discountKind: (body['discount_kind'] ?? 'FIXED_IDR').toString(),
        discountValue: ((body['discount_value'] as num?) ?? 10000).toInt(),
        minSpendIdr: ((body['min_spend_idr'] as num?) ?? 50000).toInt(),
        usageQuota: ((body['usage_quota'] as num?) ?? 50).toInt(),
      );
      state = state.copyWith(
        vouchers: [v, ...state.vouchers],
        lastNotice: 'Voucher "${v.voucherCode}" aktif!',
      );
      return;
    }
    try {
      final v = await ref.read(sellerStoreApiServiceProvider).createVoucher(body);
      state = state.copyWith(
        vouchers: [v, ...state.vouchers],
        lastNotice: 'Voucher "${v.voucherCode}" aktif!',
      );
    } catch (_) {}
  }

  Future<void> toggleVoucher(String id) async {
    state = state.copyWith(
      vouchers: state.vouchers.map((v) {
        if (v.id != id) return v;
        return SellerVoucherModel(
          id: v.id,
          voucherCode: v.voucherCode,
          title: v.title,
          discountKind: v.discountKind,
          discountValue: v.discountValue,
          maxDiscountCapIdr: v.maxDiscountCapIdr,
          minSpendIdr: v.minSpendIdr,
          usageQuota: v.usageQuota,
          usedCount: v.usedCount,
          isActive: !v.isActive,
          expiresAt: v.expiresAt,
        );
      }).toList(),
    );
    if (state.previewOnly || _isTestEnv) return;
    try {
      await ref.read(sellerStoreApiServiceProvider).toggleVoucher(id);
    } catch (_) {}
  }

  Future<void> shipOrder(String orderId, String resi) async {
    state = state.copyWith(
      orders: state.orders
          .map((o) => o.id == orderId
              ? SellerOrderModel(
                  id: o.id,
                  orderNumber: o.orderNumber,
                  buyerName: o.buyerName,
                  shippingAddressText: o.shippingAddressText,
                  courierCode: o.courierCode,
                  trackingResiNumber: resi,
                  grandTotalIdr: o.grandTotalIdr,
                  fulfillmentStatus: 'SHIPPING',
                  createdAt: o.createdAt,
                )
              : o)
          .toList(),
      lastNotice: 'Resi $resi disimpan & pesanan dikirim!',
    );
    if (state.previewOnly || _isTestEnv) return;
    try {
      await ref.read(sellerStoreApiServiceProvider).shipOrder(orderId, resi);
    } catch (_) {}
  }

  Future<void> cancelOrder(String orderId) async {
    state = state.copyWith(
      orders: state.orders
          .map((o) => o.id == orderId
              ? SellerOrderModel(
                  id: o.id,
                  orderNumber: o.orderNumber,
                  buyerName: o.buyerName,
                  shippingAddressText: o.shippingAddressText,
                  courierCode: o.courierCode,
                  trackingResiNumber: o.trackingResiNumber,
                  grandTotalIdr: o.grandTotalIdr,
                  fulfillmentStatus: 'CANCELLED',
                  createdAt: o.createdAt,
                )
              : o)
          .toList(),
      lastNotice: 'Pesanan dibatalkan.',
    );
    if (state.previewOnly || _isTestEnv) return;
    try {
      await ref.read(sellerStoreApiServiceProvider).cancelOrder(orderId);
    } catch (_) {}
  }

  Future<void> completeOrder(String orderId) async {
    state = state.copyWith(
      orders: state.orders
          .map((o) => o.id == orderId
              ? SellerOrderModel(
                  id: o.id,
                  orderNumber: o.orderNumber,
                  buyerName: o.buyerName,
                  shippingAddressText: o.shippingAddressText,
                  courierCode: o.courierCode,
                  trackingResiNumber: o.trackingResiNumber,
                  grandTotalIdr: o.grandTotalIdr,
                  fulfillmentStatus: 'COMPLETED',
                  createdAt: o.createdAt,
                )
              : o)
          .toList(),
      lastNotice: 'Pesanan ditandai selesai!',
    );
    if (state.previewOnly || _isTestEnv) return;
    try {
      await ref.read(sellerStoreApiServiceProvider).completeOrder(orderId);
    } catch (_) {}
  }

  void clearNotice() {
    state = state.copyWith(clearNotice: true);
  }

  SellerProductCounts _recount(List<SellerProductModel> list) {
    return SellerProductCounts(
      activeCount: list.where((p) => p.lifecycleStatus == 'ACTIVE').length,
      outOfStockCount:
          list.where((p) => p.lifecycleStatus == 'OUT_OF_STOCK').length,
      archivedCount: list.where((p) => p.lifecycleStatus == 'ARCHIVED').length,
      draftCount: list.where((p) => p.lifecycleStatus == 'DRAFT').length,
    );
  }
}
