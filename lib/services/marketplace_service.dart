import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/dio_client.dart';
import '../features/marketplace/utils/qris_payload_builder.dart';
import '../features/seller_store/domain/seller_store_models.dart';
import '../models/marketplace_model.dart';

class MarketplaceService extends ChangeNotifier {
  static final MarketplaceService instance = MarketplaceService._internal();

  MarketplaceService._internal() {
    _loadCartAndOrders();
  }

  static const String _keyCart = 'coffee_marketplace_cart_items';
  static const String _keyOrders = 'coffee_marketplace_orders_list';
  static const String _keyFavorites = 'coffee_marketplace_favorite_ids_v1';

  final List<MarketplaceProduct> _allProducts = [];
  final List<MarketplaceProduct> _flashSaleProducts = [];
  final List<PublicSellerStoreSummary> _publicStores = [];
  final Map<String, CartItem> _cartMap = {};
  final List<MarketplaceOrder> _orders = [];
  final Set<String> _favoriteIds = {};

  bool _isLoadingCatalog = false;
  String? _catalogError;
  String? _appliedVoucher;
  int _voucherDiscount = 0;
  bool _freeShipping = false;

  bool get isLoadingCatalog => _isLoadingCatalog;
  String? get catalogError => _catalogError;
  List<MarketplaceProduct> get products => List.unmodifiable(_allProducts);
  List<PublicSellerStoreSummary> get publicStores =>
      List.unmodifiable(_publicStores);
  List<MarketplaceProduct> get flashSaleProducts {
    if (_flashSaleProducts.isNotEmpty) {
      return List.unmodifiable(_flashSaleProducts);
    }
    return _allProducts
        .where((p) => (p.originalPrice200g ?? 0) > p.price200g)
        .toList(growable: false);
  }
  List<CartItem> get cartItems => _cartMap.values.toList();
  List<MarketplaceOrder> get orders => List.unmodifiable(_orders);
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  List<MarketplaceProduct> get favoriteProducts =>
      _allProducts.where((p) => _favoriteIds.contains(p.id)).toList(growable: false);
  int get favoriteCount => _favoriteIds.length;
  bool isFavorite(String productId) => _favoriteIds.contains(productId);
  int get cartCount =>
      _cartMap.values.fold(0, (sum, item) => sum + item.quantity);
  String? get appliedVoucher => _appliedVoucher;
  int get voucherDiscount => _voucherDiscount;
  bool get hasFreeShippingVoucher => _freeShipping;
  int get cartSubtotal =>
      _cartMap.values.fold(0, (sum, item) => sum + item.totalPrice);

  @visibleForTesting
  void replaceProductsForTest(
    List<MarketplaceProduct> items, {
    List<PublicSellerStoreSummary> stores = const [],
  }) {
    _allProducts
      ..clear()
      ..addAll(items);
    _publicStores
      ..clear()
      ..addAll(stores);
    notifyListeners();
  }

  Future<Dio> _authedDio() async {
    final baseUrl = await AuthAndRefreshInterceptor.resolveActiveBaseUrl();
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 12),
      ),
    );
    dio.interceptors.add(AuthAndRefreshInterceptor(dio));
    return dio;
  }

  Future<void> refreshFromServer() async {
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    _isLoadingCatalog = true;
    _catalogError = null;
    notifyListeners();

    try {
      final baseUrl = await AuthAndRefreshInterceptor.resolveActiveBaseUrl();
      final dio = Dio(
        BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      final results = await Future.wait([
        dio.get<Map<String, dynamic>>('/api/v1/marketplace/products'),
        dio.get<Map<String, dynamic>>('/api/v1/marketplace/stores'),
        dio
            .get<Map<String, dynamic>>('/api/v1/marketplace/flash-sale')
            .catchError((_) => Response<Map<String, dynamic>>(
                  requestOptions: RequestOptions(path: '/api/v1/marketplace/flash-sale'),
                  data: const {'data': []},
                )),
      ]);

      final rawProducts = results[0].data?['data'] as List? ?? const [];
      final rawStores = results[1].data?['data'] as List? ?? const [];
      final rawFlash = results[2].data?['data'] as List? ?? const [];

      _allProducts
        ..clear()
        ..addAll(
          rawProducts
              .whereType<Map>()
              .map((e) => MarketplaceProduct.fromJson(e.cast<String, dynamic>())),
        );
      _publicStores
        ..clear()
        ..addAll(
          rawStores
              .whereType<Map>()
              .map((e) => PublicSellerStoreSummary.fromJson(e.cast<String, dynamic>())),
        );
      _flashSaleProducts
        ..clear()
        ..addAll(
          rawFlash
              .whereType<Map>()
              .map((e) => MarketplaceProduct.fromJson(e.cast<String, dynamic>())),
        );
    } catch (e) {
      _catalogError = 'Gagal memuat katalog toko.';
      debugPrint('⚠️ Marketplace refresh error: $e');
    } finally {
      _isLoadingCatalog = false;
      notifyListeners();
    }
  }

  // ==========================================
  // CART OPERATIONS
  // ==========================================
  Future<void> addToCart({
    required MarketplaceProduct product,
    required String bagSize,
    required String grindOption,
    int quantity = 1,
  }) async {
    final unitPrice = product.getPriceForSize(bagSize);
    final key = '${product.id}_${bagSize}_$grindOption';

    if (_cartMap.containsKey(key)) {
      _cartMap[key]!.quantity += quantity;
    } else {
      _cartMap[key] = CartItem(
        product: product,
        bagSize: bagSize,
        grindOption: grindOption,
        quantity: quantity,
        unitPrice: unitPrice,
      );
    }

    await _saveCart();
    notifyListeners();
  }

  Future<void> updateQuantity(String cartKey, int newQuantity) async {
    if (!_cartMap.containsKey(cartKey)) return;
    if (newQuantity <= 0) {
      _cartMap.remove(cartKey);
    } else {
      _cartMap[cartKey]!.quantity = newQuantity;
    }
    await _saveCart();
    notifyListeners();
  }

  Future<void> removeCartItem(String cartKey) async {
    _cartMap.remove(cartKey);
    await _saveCart();
    notifyListeners();
  }

  Future<void> clearCart() async {
    _cartMap.clear();
    await _saveCart();
    notifyListeners();
  }

  Future<void> toggleFavorite(String productId) async {
    if (_favoriteIds.contains(productId)) {
      _favoriteIds.remove(productId);
    } else {
      _favoriteIds.add(productId);
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_keyFavorites, _favoriteIds.toList());
    } catch (e) {
      debugPrint('Error saving marketplace favorites: $e');
    }
  }

  bool applyVoucher(String code) {
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty) return false;
    final subtotal = cartSubtotal;
    switch (clean) {
      case 'COFFEEFIRST':
        _appliedVoucher = clean;
        _voucherDiscount = (subtotal * 0.15).round();
        _freeShipping = false;
        notifyListeners();
        return true;
      case 'BARISTA20':
        _appliedVoucher = clean;
        _voucherDiscount = (subtotal * 0.20).round();
        _freeShipping = false;
        notifyListeners();
        return true;
      case 'FREESHIP':
        _appliedVoucher = clean;
        _voucherDiscount = 18000;
        _freeShipping = true;
        notifyListeners();
        return true;
      default:
        // Trigger validasi voucher toko Seller Hub di backend secara asinkron
        applyVoucherAsync(clean);
        return false;
    }
  }

  Future<bool> applyVoucherAsync(String code) async {
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty) return false;
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      return applyVoucher(clean);
    }
    try {
      final res = await (await _authedDio()).post<Map<String, dynamic>>(
        '/api/v1/marketplace/vouchers/validate',
        data: {
          'voucher_code': clean,
          'subtotal': cartSubtotal,
        },
      );
      final data = (res.data?['data'] as Map?)?.cast<String, dynamic>();
      if (data != null && data['valid'] == true) {
        _appliedVoucher = (data['voucher_code'] ?? clean).toString();
        _voucherDiscount = (data['discount_amount'] as num?)?.toInt() ?? 0;
        _freeShipping = data['free_shipping'] == true;
        notifyListeners();
        return true;
      }
    } catch (_) {
      return applyVoucher(clean);
    }
    return false;
  }

  void removeVoucher() {
    _appliedVoucher = null;
    _voucherDiscount = 0;
    _freeShipping = false;
    notifyListeners();
  }

  // ==========================================
  // CHECKOUT QRIS-ONLY & ORDERS
  // ==========================================
  Future<MarketplaceOrder> createQrisOrder({
    required String recipientName,
    required String phoneNumber,
    required String shippingAddress,
    required String courierName,
    required int shippingFee,
  }) async {
    final effectiveShipping = _freeShipping ? 0 : shippingFee;
    final effectiveDiscount = _voucherDiscount.clamp(0, cartSubtotal);
    final itemsPayload = cartItems
        .map((i) => {
              'product_id': i.product.id,
              'title': i.product.name,
              'bag_size': i.bagSize,
              'grind_option': i.grindOption,
              'quantity': i.quantity,
              'unit_price': i.unitPrice,
              'store_slug': i.product.storeSlug,
            })
        .toList();

    final isTestEnv = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
    if (!isTestEnv) {
      try {
        final res = await (await _authedDio()).post<Map<String, dynamic>>(
          '/api/v1/marketplace/checkout',
          data: {
            'recipient_name': recipientName,
            'phone_number': phoneNumber,
            'shipping_address': shippingAddress,
            'courier_name': courierName,
            'shipping_fee': effectiveShipping,
            'payment_method': 'QRIS',
            'voucher_code': _appliedVoucher,
            'subtotal': cartSubtotal,
            'items': itemsPayload,
          },
        );
        final payload = (res.data?['data'] as Map?)?.cast<String, dynamic>();
        final ordMap = (payload?['order'] as Map?)?.cast<String, dynamic>();
        if (ordMap != null) {
          final orderCode = (ordMap['order_code'] ?? '').toString();
          final qrPayload = (payload?['qr_payload'] ?? ordMap['qris_payload'] ?? '').toString();
          final order = MarketplaceOrder(
            orderId: orderCode,
            createdAt: DateTime.now(),
            items: List<CartItem>.from(cartItems),
            subtotal: (ordMap['subtotal'] as num?)?.toInt() ?? cartSubtotal,
            shippingFee: (ordMap['shipping_fee'] as num?)?.toInt() ?? effectiveShipping,
            discount: (ordMap['discount'] as num?)?.toInt() ?? effectiveDiscount,
            voucherCode: _appliedVoucher,
            total: (ordMap['total'] as num?)?.toInt() ??
                math.max(0, cartSubtotal + effectiveShipping - effectiveDiscount),
            recipientName: recipientName,
            phoneNumber: phoneNumber,
            shippingAddress: shippingAddress,
            courierName: courierName,
            paymentMethod: 'QRIS',
            paymentStatus: 'PENDING_QRIS',
            qrisReference: (ordMap['qris_reference'] ?? 'QRIS-$orderCode').toString(),
            qrisPayload: qrPayload,
            status: 'Menunggu Pembayaran QRIS',
            estimatedDelivery: courierName.contains('Instant')
                ? 'Hari Ini (3-4 Jam)'
                : '2-3 Hari Kerja',
          );
          _orders.insert(0, order);
          await _saveOrders();
          notifyListeners();
          return order;
        }
      } catch (e) {
        debugPrint('⚠️ Checkout API fallback ke lokal: $e');
      }
    }

    final randId = 1000 + math.Random().nextInt(9000);
    final orderId = 'CL-${DateTime.now().year}-$randId';
    final qrisRef = 'QRIS-${DateTime.now().year}-$randId';
    final total = math.max(0, cartSubtotal + effectiveShipping - effectiveDiscount);
    final qrPayload = MarketplaceQrisPayloadBuilder.buildDynamicPayload(
      orderCode: orderId,
      totalIdr: total,
    );

    final order = MarketplaceOrder(
      orderId: orderId,
      createdAt: DateTime.now(),
      items: List<CartItem>.from(cartItems),
      subtotal: cartSubtotal,
      shippingFee: effectiveShipping,
      discount: effectiveDiscount,
      voucherCode: _appliedVoucher,
      total: total,
      recipientName: recipientName,
      phoneNumber: phoneNumber,
      shippingAddress: shippingAddress,
      courierName: courierName,
      paymentMethod: 'QRIS',
      paymentStatus: 'PENDING_QRIS',
      qrisReference: qrisRef,
      qrisPayload: qrPayload,
      status: 'Menunggu Pembayaran QRIS',
      estimatedDelivery: courierName.contains('Instant')
          ? 'Hari Ini (3-4 Jam)'
          : '2-3 Hari Kerja',
    );

    _orders.insert(0, order);
    await _saveOrders();
    notifyListeners();
    return order;
  }

  Future<MarketplaceOrder> confirmQrisOrderPayment(String orderId) async {
    final isTestEnv = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
    if (!isTestEnv) {
      try {
        await (await _authedDio()).post<Map<String, dynamic>>(
          '/api/v1/marketplace/orders/$orderId/qris/confirm',
          data: const {},
        );
      } catch (e) {
        debugPrint('⚠️ Confirm QRIS API fallback lokal: $e');
      }
    }

    final idx = _orders.indexWhere((o) => o.orderId == orderId);
    MarketplaceOrder finalized;
    if (idx != -1) {
      finalized = _orders[idx].copyWith(
        paymentStatus: 'PAID',
        status: 'Confirmed & Roasting',
        paidAt: DateTime.now(),
      );
      _orders[idx] = finalized;
    } else {
      finalized = MarketplaceOrder(
        orderId: orderId,
        createdAt: DateTime.now(),
        items: const [],
        subtotal: 0,
        shippingFee: 0,
        discount: 0,
        total: 0,
        recipientName: '-',
        phoneNumber: '-',
        shippingAddress: '-',
        courierName: '-',
        paymentMethod: 'QRIS',
        paymentStatus: 'PAID',
        paidAt: DateTime.now(),
        status: 'Confirmed & Roasting',
      );
    }
    _appliedVoucher = null;
    _voucherDiscount = 0;
    _freeShipping = false;
    await clearCart();
    await _saveOrders();
    notifyListeners();
    return finalized;
  }

  Future<MarketplaceOrder> placeOrder({
    required String recipientName,
    required String phoneNumber,
    required String shippingAddress,
    required String courierName,
    required int shippingFee,
    String paymentMethod = 'QRIS',
  }) async {
    if (paymentMethod.trim().toUpperCase() != 'QRIS') {
      throw ArgumentError('Pembayaran marketplace saat ini hanya mendukung QRIS.');
    }
    final pending = await createQrisOrder(
      recipientName: recipientName,
      phoneNumber: phoneNumber,
      shippingAddress: shippingAddress,
      courierName: courierName,
      shippingFee: shippingFee,
    );
    return confirmQrisOrderPayment(pending.orderId);
  }

  Future<void> _saveCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _cartMap.values.map((i) => i.toJson()).toList();
      await prefs.setString(_keyCart, jsonEncode(list));
    } catch (e) {
      debugPrint('Error saving cart: $e');
    }
  }

  Future<void> _saveOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _orders.map((o) => o.toJson()).toList();
      await prefs.setString(_keyOrders, jsonEncode(list));
    } catch (e) {
      debugPrint('Error saving orders: $e');
    }
  }

  Future<void> _loadCartAndOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartRaw = prefs.getString(_keyCart);
      if (cartRaw != null) {
        final List<dynamic> decoded = jsonDecode(cartRaw);
        for (final itemJson in decoded) {
          final item = CartItem.fromJson(itemJson as Map<String, dynamic>);
          _cartMap[item.cartKey] = item;
        }
      }

      final ordersRaw = prefs.getString(_keyOrders);
      if (ordersRaw != null) {
        final List<dynamic> decoded = jsonDecode(ordersRaw);
        _orders.clear();
        for (final oJson in decoded) {
          _orders.add(MarketplaceOrder.fromJson(oJson as Map<String, dynamic>));
        }
      }

      final favList = prefs.getStringList(_keyFavorites);
      if (favList != null) {
        _favoriteIds
          ..clear()
          ..addAll(favList);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading marketplace data: $e');
    }
  }
}
