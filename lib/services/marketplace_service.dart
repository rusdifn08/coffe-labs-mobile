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
  final List<PublicSellerStoreSummary> _publicStores = [];
  final Map<String, CartItem> _cartMap = {};
  final List<MarketplaceOrder> _orders = [];
  final Set<String> _favoriteIds = {};

  bool _isLoadingCatalog = false;
  String? _catalogError;

  bool get isLoadingCatalog => _isLoadingCatalog;
  String? get catalogError => _catalogError;
  List<MarketplaceProduct> get products => List.unmodifiable(_allProducts);
  List<PublicSellerStoreSummary> get publicStores =>
      List.unmodifiable(_publicStores);
  List<MarketplaceProduct> get flashSaleProducts => const [];
  List<CartItem> get cartItems => _cartMap.values.toList();
  List<MarketplaceOrder> get orders => List.unmodifiable(_orders);
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  List<MarketplaceProduct> get favoriteProducts =>
      _allProducts.where((p) => _favoriteIds.contains(p.id)).toList(growable: false);
  int get favoriteCount => _favoriteIds.length;
  bool isFavorite(String productId) => _favoriteIds.contains(productId);
  int get cartCount =>
      _cartMap.values.fold(0, (sum, item) => sum + item.quantity);
  String? get appliedVoucher => null;
  int get voucherDiscount => 0;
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
      ]);

      final rawProducts = results[0].data?['data'] as List? ?? const [];
      final rawStores = results[1].data?['data'] as List? ?? const [];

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

  bool applyVoucher(String code) => false;
  void removeVoucher() {}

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
    final randId = 1000 + math.Random().nextInt(9000);
    final orderId = 'CL-${DateTime.now().year}-$randId';
    final qrisRef = 'QRIS-${DateTime.now().year}-$randId';

    final total = math.max(0, cartSubtotal + shippingFee);
    final qrPayload = MarketplaceQrisPayloadBuilder.buildDynamicPayload(
      orderCode: orderId,
      totalIdr: total,
    );

    final order = MarketplaceOrder(
      orderId: orderId,
      createdAt: DateTime.now(),
      items: List<CartItem>.from(cartItems),
      subtotal: cartSubtotal,
      shippingFee: shippingFee,
      discount: 0,
      voucherCode: null,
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
