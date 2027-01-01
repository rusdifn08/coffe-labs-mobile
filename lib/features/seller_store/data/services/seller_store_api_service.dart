import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../models/marketplace_model.dart';
import '../../domain/seller_store_models.dart';

final sellerStoreApiServiceProvider = Provider<SellerStoreApiService>((ref) {
  return SellerStoreApiService(ref.watch(dioClientProvider));
});

class SellerDashboardResult {
  final bool hasStore;
  final SellerStoreProfile? store;
  final SellerDashboardOrderCounters orderCounters;
  final SellerProductCounts productCounts;
  final List<SellerShowcaseModel> showcases;
  final List<SellerVoucherModel> vouchers;
  final SellerRoasteryImportHint? roasteryHint;

  const SellerDashboardResult({
    required this.hasStore,
    this.store,
    required this.orderCounters,
    required this.productCounts,
    required this.showcases,
    required this.vouchers,
    this.roasteryHint,
  });
}

class PublicStorefrontPayload {
  final PublicSellerStoreSummary store;
  final List<SellerShowcaseModel> showcases;
  final List<SellerVoucherModel> vouchers;
  final List<MarketplaceProduct> products;
  final Map<String, String> productShowcaseIds;

  const PublicStorefrontPayload({
    required this.store,
    required this.showcases,
    required this.vouchers,
    required this.products,
    this.productShowcaseIds = const {},
  });
}

class SellerStoreApiService {
  final Dio _dio;
  SellerStoreApiService(this._dio);

  Future<SellerDashboardResult> getDashboard() async {
    final res =
        await _dio.get<Map<String, dynamic>>('/api/v1/seller-store/dashboard');
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final storeRaw = (data['store'] as Map?)?.cast<String, dynamic>();
    final hintRaw = (data['roastery_hint'] as Map?)?.cast<String, dynamic>();
    final rawShowcases = data['showcases'] as List? ?? const [];
    final rawVouchers = data['vouchers'] as List? ?? const [];

    return SellerDashboardResult(
      hasStore: data['has_store'] == true && storeRaw != null,
      store: storeRaw == null ? null : SellerStoreProfile.fromJson(storeRaw),
      orderCounters: SellerDashboardOrderCounters.fromJson(
        (data['order_counters'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      productCounts: SellerProductCounts.fromJson(
        (data['product_counts'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      showcases: rawShowcases
          .whereType<Map>()
          .map((e) => SellerShowcaseModel.fromJson(e.cast<String, dynamic>()))
          .toList(),
      vouchers: rawVouchers
          .whereType<Map>()
          .map((e) => SellerVoucherModel.fromJson(e.cast<String, dynamic>()))
          .toList(),
      roasteryHint:
          hintRaw == null ? null : SellerRoasteryImportHint.fromJson(hintRaw),
    );
  }

  Future<SellerStoreProfile> createStore(Map<String, dynamic> body) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/seller-store/create',
      data: body,
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return SellerStoreProfile.fromJson(data);
  }

  Future<SellerStoreProfile> updateSettings(SellerStoreProfile store) async {
    final res = await _dio.put<Map<String, dynamic>>(
      '/api/v1/seller-store/settings',
      data: {
        'store_name': store.storeName,
        'store_description': store.storeDescription,
        'logo_url': store.logoUrl,
        'logo_cloudinary_public_id': store.logoPublicId,
        'logo_blurhash': store.logoBlurHash,
        'logo_size_bytes': store.logoSizeBytes,
        'banner_url': store.bannerUrl,
        'banner_cloudinary_public_id': store.bannerPublicId,
        'banner_blurhash': store.bannerBlurHash,
        'banner_size_bytes': store.bannerSizeBytes,
        'city_origin': store.cityOrigin,
        'province': store.province,
        'pickup_address': store.pickupAddress,
        'whatsapp_cs': store.whatsappCs,
        'is_vacation_mode': store.isVacationMode,
        'vacation_notice_text': store.vacationNoticeText,
        'operating_hours_summary': store.operatingHoursSummary,
        'enabled_couriers': store.enabledCouriers,
        'allow_self_pickup': store.allowSelfPickup,
        'default_preorder_days': store.defaultPreorderDays,
        'chat_auto_reply_enabled': store.chatAutoReplyEnabled,
        'chat_auto_reply_message': store.chatAutoReplyMessage,
        'payout_bank_name': store.payoutBankName,
        'payout_account_number': store.payoutAccountNumber,
        'payout_account_holder': store.payoutAccountHolder,
      },
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return SellerStoreProfile.fromJson(data);
  }

  Future<CompressedMediaResult> uploadCompressedAsset(
    CompressedMediaResult media,
    SellerAssetBudget budget,
  ) async {
    final signRes = await _dio.post<Map<String, dynamic>>(
      '/api/v1/seller-store/media/sign',
      data: {
        'asset_kind': budget.apiKind,
        'size_bytes': media.compressedSizeBytes,
      },
    );
    final sig = (signRes.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final uploadUrl = (sig['upload_url'] ?? '').toString();
    final apiKey = (sig['api_key'] ?? '').toString();
    final timestamp = (sig['timestamp'] ?? '').toString();
    final signature = (sig['signature'] ?? '').toString();
    final folder = (sig['folder'] ?? '').toString();

    final formData = FormData.fromMap({
      'api_key': apiKey,
      'timestamp': timestamp,
      'signature': signature,
      'folder': folder,
      'file': MultipartFile.fromBytes(
        media.webpBytes,
        filename: 'caffeelabs_${budget.apiKind}.webp',
      ),
    });

    final cloudDio = Dio();
    final upRes = await cloudDio.post<Map<String, dynamic>>(
      uploadUrl,
      data: formData,
    );
    final url = (upRes.data?['secure_url'] ?? upRes.data?['url'] ?? '').toString();
    final pid = upRes.data?['public_id']?.toString();
    return media.withUploaded(url, pid);
  }

  Future<List<SellerProductModel>> listProducts({
    String? status,
    String? search,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/seller-store/products',
      queryParameters: {
        if (status != null && status != 'ALL') 'status': status,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final raw = res.data?['data'] as List? ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => SellerProductModel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Future<SellerProductModel> upsertProduct(
    Map<String, dynamic> payload, {
    String? existingId,
  }) async {
    final res = existingId != null && existingId.isNotEmpty
        ? await _dio.put<Map<String, dynamic>>(
            '/api/v1/seller-store/products/$existingId',
            data: payload,
          )
        : await _dio.post<Map<String, dynamic>>(
            '/api/v1/seller-store/products',
            data: payload,
          );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return SellerProductModel.fromJson(data);
  }

  Future<SellerProductModel> quickPriceStock(
    String productId, {
    required int priceIdr,
    required int stockQty,
    int? originalPriceIdr,
    List<SellerVariantModel> variants = const [],
  }) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      '/api/v1/seller-store/products/$productId/quick-stock-price',
      data: {
        'price_idr': priceIdr,
        'stock_qty': stockQty,
        'original_price_idr': ?originalPriceIdr,
        'variants': variants
            .where((v) => v.id.isNotEmpty)
            .map((v) => {
                  'variant_id': v.id,
                  'price_idr': v.priceIdr,
                  'stock_qty': v.stockQty,
                })
            .toList(),
      },
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return SellerProductModel.fromJson(data);
  }

  Future<void> updateProductStatus(String productId, String status) async {
    await _dio.patch<Map<String, dynamic>>(
      '/api/v1/seller-store/products/$productId/status',
      data: {'status': status},
    );
  }

  Future<SellerProductModel> duplicateProduct(String productId) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/seller-store/products/$productId/duplicate',
      data: const {},
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return SellerProductModel.fromJson(data);
  }

  Future<void> deleteProduct(String productId) async {
    await _dio.delete<Map<String, dynamic>>(
      '/api/v1/seller-store/products/$productId',
    );
  }

  Future<SellerShowcaseModel> createShowcase(String name) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/seller-store/showcases',
      data: {'name': name, 'display_order': 10},
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return SellerShowcaseModel.fromJson(data);
  }

  Future<void> deleteShowcase(String showcaseId) async {
    await _dio.delete<Map<String, dynamic>>(
      '/api/v1/seller-store/showcases/$showcaseId',
    );
  }

  Future<SellerVoucherModel> createVoucher(Map<String, dynamic> body) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/seller-store/vouchers',
      data: body,
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return SellerVoucherModel.fromJson(data);
  }

  Future<void> toggleVoucher(String voucherId) async {
    await _dio.patch<Map<String, dynamic>>(
      '/api/v1/seller-store/vouchers/$voucherId/toggle',
      data: const {},
    );
  }

  Future<void> deleteVoucher(String voucherId) async {
    await _dio.delete<Map<String, dynamic>>(
      '/api/v1/seller-store/vouchers/$voucherId',
    );
  }

  Future<List<SellerOrderModel>> listOrders({String? status}) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/seller-store/orders',
      queryParameters: {
        if (status != null && status != 'ALL') 'status': status,
      },
    );
    final raw = res.data?['data'] as List? ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => SellerOrderModel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Future<void> shipOrder(String orderId, String resiNumber) async {
    await _dio.post<Map<String, dynamic>>(
      '/api/v1/seller-store/orders/$orderId/ship',
      data: {'tracking_resi_number': resiNumber},
    );
  }

  Future<void> cancelOrder(String orderId) async {
    await _dio.post<Map<String, dynamic>>(
      '/api/v1/seller-store/orders/$orderId/cancel',
      data: const {},
    );
  }

  Future<void> completeOrder(String orderId) async {
    await _dio.post<Map<String, dynamic>>(
      '/api/v1/seller-store/orders/$orderId/complete',
      data: const {},
    );
  }

  Future<PublicStorefrontPayload> getPublicStorefront(String storeSlug) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/marketplace/stores/$storeSlug',
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final storeRaw = (data['store'] as Map?)?.cast<String, dynamic>() ?? const {};
    final rawShowcases = data['showcases'] as List? ?? const [];
    final rawVouchers = data['vouchers'] as List? ?? const [];
    final rawProducts = data['products'] as List? ?? const [];

    final showcaseMap = <String, String>{};
    final products = <MarketplaceProduct>[];
    for (final raw in rawProducts.whereType<Map>()) {
      final m = raw.cast<String, dynamic>();
      final p = MarketplaceProduct.fromJson(m);
      products.add(p);
      final sid = m['showcase_id']?.toString();
      if (sid != null && sid.isNotEmpty) {
        showcaseMap[p.id] = sid;
      }
    }

    return PublicStorefrontPayload(
      store: PublicSellerStoreSummary.fromJson(storeRaw),
      showcases: rawShowcases
          .whereType<Map>()
          .map((e) => SellerShowcaseModel.fromJson(e.cast<String, dynamic>()))
          .toList(),
      vouchers: rawVouchers
          .whereType<Map>()
          .map((e) => SellerVoucherModel.fromJson(e.cast<String, dynamic>()))
          .toList(),
      products: products,
      productShowcaseIds: showcaseMap,
    );
  }
}
