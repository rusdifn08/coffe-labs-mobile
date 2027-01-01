import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/storage/user_scoped_storage.dart';
import '../../../services/auth_service.dart';
import '../models/business_stock_models.dart';
import 'business_demo_policy.dart';

class BusinessStockService {
  static const String _stockPrefsBaseKey = 'coffe_labs_business_stock_items_v2';
  static const String _logsPrefsBaseKey = 'coffe_labs_business_stock_logs_v2';

  static String? _cachedScopeKey;
  static List<StockItem>? _memoryCache;
  static List<StockMovementLog>? _logsCache;

  /// Bersihkan cache memori saat pergantian akun atau di dalam unit test.
  static void clearCache() {
    _cachedScopeKey = null;
    _memoryCache = null;
    _logsCache = null;
  }

  static Future<({String stockKey, String logsKey, bool isDemo, String scope})>
      _resolveScope() async {
    final user = await AuthService.getCurrentUser();
    final uid = (user != null && user.id.trim().isNotEmpty)
        ? user.id
        : (user?.username.trim().isNotEmpty == true
            ? 'usr_${user!.username.trim()}'
            : null);
    final stockKey =
        await UserScopedStorage.scopedKeyAsync(_stockPrefsBaseKey, userId: uid);
    final logsKey =
        await UserScopedStorage.scopedKeyAsync(_logsPrefsBaseKey, userId: uid);
    final isDemo = BusinessDemoPolicy.isDemoUsername(user?.username);
    return (
      stockKey: stockKey,
      logsKey: logsKey,
      isDemo: isDemo,
      scope: stockKey,
    );
  }

  /// Daftar stok awal realistis kafe specialty coffee
  static List<StockItem> getInitialSeedStock() {
    final now = DateTime.now();
    return [
      // 1. BIJI KOPI
      StockItem(
        id: 'stock_bean_house_blend',
        name: 'House Blend Espresso (70% Arabica / 30% Robusta)',
        category: StockCategory.beans,
        currentQty: 3200,
        minQty: 1000,
        unit: 'g',
        costPerUnit: 180,
        supplier: 'Caffee Labs Roastery',
        usagePerServing: 18.0,
        lastUpdated: now,
        notes: 'Roast Date: 4 hari lalu • Profil Dark-Medium Chocolate Nougat',
      ),
      StockItem(
        id: 'stock_bean_ethiopia_v60',
        name: 'Single Origin Ethiopia Yirgacheffe Washed',
        category: StockCategory.beans,
        currentQty: 850,
        minQty: 400,
        unit: 'g',
        costPerUnit: 350,
        supplier: 'Specialty Green Importer',
        usagePerServing: 15.0,
        lastUpdated: now,
        notes: 'Notes: Jasmine, Bergamot, Peach • Filter Roast',
      ),
      StockItem(
        id: 'stock_bean_geisha_panama',
        name: 'Geisha Panama Boquete Natural Reserve',
        category: StockCategory.beans,
        currentQty: 280,
        minQty: 200,
        unit: 'g',
        costPerUnit: 1200,
        supplier: 'Hacienda La Esmeralda',
        usagePerServing: 15.0,
        lastUpdated: now,
        notes: 'Limited Competition Lot #04 • Manual Pour Over Only',
      ),

      // 2. SUSU & DAIRY
      StockItem(
        id: 'stock_milk_pasteurized',
        name: 'Fresh Milk Pasteurisasi (Greenfields Barista)',
        category: StockCategory.dairy,
        currentQty: 4500,
        minQty: 2000,
        unit: 'ml',
        costPerUnit: 25,
        supplier: 'Greenfields Distribution',
        usagePerServing: 150.0,
        lastUpdated: now,
        notes: 'Chiller temperature 3°C • Expired 8 hari ke depan',
      ),
      StockItem(
        id: 'stock_milk_oat',
        name: 'Oat Milk Barista Edition (Oatside)',
        category: StockCategory.dairy,
        currentQty: 1400,
        minQty: 1500, // Sengaja menipis agar alert low-stock menyala informatif
        unit: 'ml',
        costPerUnit: 42,
        supplier: 'Oatside Direct',
        usagePerServing: 150.0,
        lastUpdated: now,
        notes: 'Bahan favorit Iced Oat Flat White & Caramel Macchiato',
      ),
      StockItem(
        id: 'stock_dairy_condensed',
        name: 'Krimer Kental Manis Carnation Premium',
        category: StockCategory.dairy,
        currentQty: 1200,
        minQty: 500,
        unit: 'ml',
        costPerUnit: 18,
        supplier: 'Mitra Sembako Grosir',
        usagePerServing: 30.0,
        lastUpdated: now,
        notes: 'Komposisi Kopi Susu Gula Aren & Vietnam Drip',
      ),

      // 3. SIRUP & PERISA
      StockItem(
        id: 'stock_syrup_vanilla',
        name: 'Artisan Vanilla Madagascar Pure Extract Syrup',
        category: StockCategory.syrup,
        currentQty: 620,
        minQty: 250,
        unit: 'ml',
        costPerUnit: 80,
        supplier: 'DRiPP Flavour',
        usagePerServing: 20.0,
        lastUpdated: now,
        notes: 'Biji vanilla asli Madagascar tanpa pewarna buatan',
      ),
      StockItem(
        id: 'stock_syrup_hazelnut',
        name: 'Roasted Hazelnut Artisan Syrup',
        category: StockCategory.syrup,
        currentQty: 190,
        minQty: 250, // Sengaja menipis untuk visual status
        unit: 'ml',
        costPerUnit: 75,
        supplier: 'Monin Specialty',
        usagePerServing: 20.0,
        lastUpdated: now,
        notes: 'Sisa botol terakhir di bar counter',
      ),
      StockItem(
        id: 'stock_sauce_caramel',
        name: 'Salted Caramel Gourmet Sauce & Drizzle',
        category: StockCategory.syrup,
        currentQty: 380,
        minQty: 200,
        unit: 'ml',
        costPerUnit: 90,
        supplier: 'Torani Puremade',
        usagePerServing: 25.0,
        lastUpdated: now,
        notes: 'Topping pour over caramel & iced latte',
      ),

      // 4. PACKAGING & CUP
      StockItem(
        id: 'stock_cup_hot_8oz',
        name: 'Hot Paper Cup Double Wall 8oz + Lid Hitam',
        category: StockCategory.packaging,
        currentQty: 145,
        minQty: 50,
        unit: 'pcs',
        costPerUnit: 950,
        supplier: 'EcoCup Packaging',
        usagePerServing: 1.0,
        lastUpdated: now,
        notes: 'Food Grade Biodegradable PLA Coating',
      ),
      StockItem(
        id: 'stock_cup_iced_12oz',
        name: 'Iced Cup PET Tebal 12oz + Strawless Lid',
        category: StockCategory.packaging,
        currentQty: 210,
        minQty: 60,
        unit: 'pcs',
        costPerUnit: 850,
        supplier: 'EcoCup Packaging',
        usagePerServing: 1.0,
        lastUpdated: now,
        notes: 'Khusus pesanan take away es kopi',
      ),
      StockItem(
        id: 'stock_paper_filter_v60',
        name: 'Paper Filter Hario V60-02 White Box',
        category: StockCategory.packaging,
        currentQty: 85,
        minQty: 30,
        unit: 'lembar',
        costPerUnit: 450,
        supplier: 'Hario Indonesia Official',
        usagePerServing: 1.0,
        lastUpdated: now,
        notes: 'Tabung akrilik bar seduh manual brew',
      ),
    ];
  }

  static List<StockMovementLog> getInitialSeedLogs() {
    final now = DateTime.now();
    return [
      StockMovementLog(
        id: 'log_01',
        stockItemId: 'stock_bean_house_blend',
        itemName: 'House Blend Espresso (70/30)',
        deltaQty: 2000,
        unit: 'g',
        actionType: 'Restock',
        barista: 'Barista Utama',
        timestamp: now.subtract(const Duration(hours: 4)),
        note: 'Restock 2 pack 1kg fresh roast dari Roastery',
      ),
      StockMovementLog(
        id: 'log_02',
        stockItemId: 'stock_milk_pasteurized',
        itemName: 'Fresh Milk Pasteurisasi',
        deltaQty: -1500,
        unit: 'ml',
        actionType: 'Pemakaian',
        barista: 'Barista Shift Pagi',
        timestamp: now.subtract(const Duration(hours: 2)),
        note: 'Pemakaian 10 cup latte & cappuccino rush morning',
      ),
      StockMovementLog(
        id: 'log_03',
        stockItemId: 'stock_milk_oat',
        itemName: 'Oat Milk Barista Edition',
        deltaQty: -300,
        unit: 'ml',
        actionType: 'Waste/Tumpah',
        barista: 'Barista Shift Pagi',
        timestamp: now.subtract(const Duration(minutes: 50)),
        note: 'Kelebihan dial-in steaming pitcher pertama',
      ),
    ];
  }

  /// Memuat daftar stok lengkap (dari SharedPreferences terisolasi per-user).
  /// Data dummy awal HANYA dimuat untuk akun `rusdifn08`.
  static Future<List<StockItem>> loadStockItems() async {
    final info = await _resolveScope();
    if (_cachedScopeKey != info.scope) {
      _cachedScopeKey = info.scope;
      _memoryCache = null;
      _logsCache = null;
    }
    if (_memoryCache != null) return List.unmodifiable(_memoryCache!);

    try {
      final prefs = await SharedPreferences.getInstance();
      final rawJson = prefs.getString(info.stockKey);
      if (rawJson != null && rawJson.isNotEmpty) {
        final List decoded = json.decode(rawJson);
        _memoryCache = decoded.map((e) => StockItem.fromJson(e)).toList();
        return List.unmodifiable(_memoryCache!);
      }
    } catch (e) {
      debugPrint('Error loading stock items: $e');
    }

    if (info.isDemo) {
      _memoryCache = getInitialSeedStock();
      await _persistStockItems();
    } else {
      _memoryCache = <StockItem>[];
    }
    return List.unmodifiable(_memoryCache!);
  }

  static Future<void> _persistStockItems() async {
    if (_memoryCache == null) return;
    try {
      final info = await _resolveScope();
      final prefs = await SharedPreferences.getInstance();
      final raw = json.encode(_memoryCache!.map((e) => e.toJson()).toList());
      await prefs.setString(info.stockKey, raw);
    } catch (e) {
      debugPrint('Error persisting stock: $e');
    }
  }

  /// Menambahkan bahan baku baru milik kedai ke daftar inventaris.
  static Future<bool> addStockItem(StockItem item) async {
    await loadStockItems();
    _memoryCache = [item, ...(_memoryCache ?? const [])];
    await _persistStockItems();
    await _recordLog(StockMovementLog(
      id: 'log_${DateTime.now().millisecondsSinceEpoch}',
      stockItemId: item.id,
      itemName: item.name,
      deltaQty: item.currentQty,
      unit: item.unit,
      actionType: 'Bahan Baru',
      barista: 'Owner / Barista',
      timestamp: DateTime.now(),
      note: item.notes.isEmpty ? 'Registrasi bahan baku baru' : item.notes,
    ));
    return true;
  }

  /// Catat penambahan stok (Restock)
  static Future<bool> restockItem({
    required String itemId,
    required double addQty,
    required String barista,
    required String note,
  }) async {
    final items = await loadStockItems();
    final index = items.indexWhere((i) => i.id == itemId);
    if (index == -1) return false;

    final current = items[index];
    final updated = current.copyWith(
      currentQty: current.currentQty + addQty,
      lastUpdated: DateTime.now(),
    );

    _memoryCache![index] = updated;
    await _persistStockItems();

    await _recordLog(StockMovementLog(
      id: 'log_${DateTime.now().millisecondsSinceEpoch}',
      stockItemId: itemId,
      itemName: current.name,
      deltaQty: addQty,
      unit: current.unit,
      actionType: 'Restock',
      barista: barista,
      timestamp: DateTime.now(),
      note: note.isEmpty ? 'Penambahan stok inventaris' : note,
    ));

    return true;
  }

  /// Catat pengurangan stok (Pemakaian rutin atau Waste/Tumpah)
  static Future<bool> recordUsage({
    required String itemId,
    required double deductQty,
    required String barista,
    required String note,
    bool isWaste = false,
  }) async {
    final items = await loadStockItems();
    final index = items.indexWhere((i) => i.id == itemId);
    if (index == -1) return false;

    final current = items[index];
    final newQty = (current.currentQty - deductQty).clamp(0.0, 9999999.0);
    final updated = current.copyWith(
      currentQty: newQty,
      lastUpdated: DateTime.now(),
    );

    _memoryCache![index] = updated;
    await _persistStockItems();

    await _recordLog(StockMovementLog(
      id: 'log_${DateTime.now().millisecondsSinceEpoch}',
      stockItemId: itemId,
      itemName: current.name,
      deltaQty: -deductQty,
      unit: current.unit,
      actionType: isWaste ? 'Waste/Tumpah' : 'Pemakaian',
      barista: barista,
      timestamp: DateTime.now(),
      note: note.isEmpty ? (isWaste ? 'Pencatatan waste barista' : 'Pemakaian operasional bar') : note,
    ));

    return true;
  }

  /// Perbarui parameter item stok (misal minQty, nama, harga satuan)
  static Future<bool> updateItem(StockItem updated) async {
    final items = await loadStockItems();
    final index = items.indexWhere((i) => i.id == updated.id);
    if (index == -1) return false;

    _memoryCache![index] = updated.copyWith(lastUpdated: DateTime.now());
    await _persistStockItems();
    return true;
  }

  /// Memuat riwayat pergerakan stok
  static Future<List<StockMovementLog>> loadRecentLogs() async {
    final info = await _resolveScope();
    if (_cachedScopeKey != info.scope) {
      _cachedScopeKey = info.scope;
      _memoryCache = null;
      _logsCache = null;
    }
    if (_logsCache != null) return List.unmodifiable(_logsCache!);

    try {
      final prefs = await SharedPreferences.getInstance();
      final rawJson = prefs.getString(info.logsKey);
      if (rawJson != null && rawJson.isNotEmpty) {
        final List decoded = json.decode(rawJson);
        _logsCache = decoded.map((e) => StockMovementLog.fromJson(e)).toList();
        return List.unmodifiable(_logsCache!);
      }
    } catch (e) {
      debugPrint('Error loading stock logs: $e');
    }

    if (info.isDemo) {
      _logsCache = getInitialSeedLogs();
      await _persistLogs();
    } else {
      _logsCache = <StockMovementLog>[];
    }
    return List.unmodifiable(_logsCache!);
  }

  static Future<void> _recordLog(StockMovementLog log) async {
    final logs = await loadRecentLogs();
    final mutable = List<StockMovementLog>.from(logs);
    mutable.insert(0, log);
    if (mutable.length > 50) {
      mutable.removeRange(50, mutable.length);
    }
    _logsCache = mutable;
    await _persistLogs();
  }

  static Future<void> _persistLogs() async {
    if (_logsCache == null) return;
    try {
      final info = await _resolveScope();
      final prefs = await SharedPreferences.getInstance();
      final raw = json.encode(_logsCache!.map((e) => e.toJson()).toList());
      await prefs.setString(info.logsKey, raw);
    } catch (e) {
      debugPrint('Error persisting stock logs: $e');
    }
  }

  /// Menghitung estimasi total cangkir kopi yang bisa disajikan hari ini
  /// berdasarkan bahan pembatas utama (Biji Kopi House Blend & Cup)
  static int calculateTotalBrewCapacity(List<StockItem> items) {
    int beanCapacity = 0;
    int cupCapacity = 0;

    for (final item in items) {
      if (item.category == StockCategory.beans) {
        beanCapacity += item.estimatedServingsRemaining;
      } else if (item.category == StockCategory.packaging && item.unit == 'pcs') {
        cupCapacity += item.currentQty.toInt();
      }
    }

    if (beanCapacity == 0 && cupCapacity == 0) return 0;
    if (cupCapacity == 0) return beanCapacity;
    if (beanCapacity == 0) return cupCapacity;
    return beanCapacity < cupCapacity ? beanCapacity : cupCapacity;
  }

  /// Pengurangan stok otomatis (BOM resep kafe) setiap kali transaksi POS Kasir berhasil.
  /// Mengembalikan daftar peringatan bahan baku yang mencapai atau di bawah `minQty`.
  static Future<List<String>> deductStockForPosOrder({
    required String orderNumber,
    required String barista,
    required List<({String name, String category, int quantity})> items,
  }) async {
    final stockList = await loadStockItems();
    if (stockList.isEmpty || items.isEmpty) return const [];

    final deltas = <String, double>{};
    void addDeduct(StockItem item, double amount) {
      if (amount <= 0) return;
      deltas[item.id] = (deltas[item.id] ?? 0.0) + amount;
    }

    StockItem? findByTokens(List<String> tokens, {StockCategory? category}) {
      for (final s in stockList) {
        if (category != null && s.category != category) continue;
        final lower = s.name.toLowerCase();
        if (tokens.any(lower.contains)) return s;
      }
      return null;
    }

    for (final line in items) {
      final qty = line.quantity <= 0 ? 1 : line.quantity;
      final lower = '${line.name} ${line.category}'.toLowerCase();
      final isFilter = RegExp(
        r'\b(v60|filter|manual|kalita|chemex|aeropress|japanese|pour|syphon|origami)\b',
      ).hasMatch(lower);
      final isCoffee = isFilter ||
          RegExp(
            r'\b(espresso|americano|long black|latte|cappuccino|magic|flat white|mocha|macchiato|kopi|coffee|cortado|piccolo|affogato|cold brew)\b',
          ).hasMatch(lower);
      final isMilkBased = RegExp(
        r'\b(latte|cappuccino|susu|flat white|macchiato|mocha|magic|cortado|piccolo)\b',
      ).hasMatch(lower);

      if (isFilter) {
        final bean = findByTokens(
              ['single origin', 'filter', 'ethiopia', 'geisha', 'v60', 'arabica'],
              category: StockCategory.beans,
            ) ??
            findByTokens([''], category: StockCategory.beans);
        if (bean != null) {
          addDeduct(bean, (bean.usagePerServing > 0 ? bean.usagePerServing : 15.0) * qty);
        }
      } else if (isCoffee) {
        final bean = findByTokens(
              ['house blend', 'espresso', 'robusta', 'blend'],
              category: StockCategory.beans,
            ) ??
            findByTokens([''], category: StockCategory.beans);
        if (bean != null) {
          addDeduct(bean, (bean.usagePerServing > 0 ? bean.usagePerServing : 18.0) * qty);
        }
      }

      if (isMilkBased) {
        final isOat = lower.contains('oat');
        final milk = isOat
            ? (findByTokens(['oat'], category: StockCategory.dairy) ??
                findByTokens(['fresh milk', 'milk', 'susu'], category: StockCategory.dairy))
            : findByTokens(['fresh milk', 'pasteurisasi', 'milk', 'susu'],
                category: StockCategory.dairy);
        if (milk != null) {
          addDeduct(milk, (milk.usagePerServing > 0 ? milk.usagePerServing : 150.0) * qty);
        }
        if (lower.contains('kopi susu') || lower.contains('aren')) {
          final sweet = findByTokens(['krimer', 'kental', 'carnation', 'gula aren']);
          if (sweet != null) {
            addDeduct(sweet, (sweet.usagePerServing > 0 ? sweet.usagePerServing : 25.0) * qty);
          }
        }
      }

      for (final token in const [
        'vanilla',
        'hazelnut',
        'caramel',
        'aren',
        'matcha',
        'chocolate',
        'cokelat',
      ]) {
        if (lower.contains(token)) {
          final flavor = findByTokens([token]);
          if (flavor != null) {
            addDeduct(
              flavor,
              (flavor.usagePerServing > 0 ? flavor.usagePerServing : 20.0) * qty,
            );
          }
        }
      }

      // Kemasan cup (jika tersedia item packaging ber-satuan pcs)
      final cup = stockList.where((s) {
        final n = s.name.toLowerCase();
        return s.unit.toLowerCase() == 'pcs' &&
            (n.contains('cup') || n.contains('gelas') || n.contains('lid'));
      }).firstOrNull;
      if (cup != null) {
        addDeduct(cup, qty.toDouble());
      }
    }

    if (deltas.isEmpty) return const [];

    final lowAlerts = <String>[];
    final mutable = List<StockItem>.from(_memoryCache ?? stockList);
    for (final entry in deltas.entries) {
      final idx = mutable.indexWhere((i) => i.id == entry.key);
      if (idx == -1) continue;
      final cur = mutable[idx];
      final nextQty = (cur.currentQty - entry.value).clamp(0.0, 9999999.0);
      mutable[idx] = cur.copyWith(
        currentQty: nextQty,
        lastUpdated: DateTime.now(),
      );
      await _recordLog(StockMovementLog(
        id: 'log_pos_${DateTime.now().microsecondsSinceEpoch}_$idx',
        stockItemId: cur.id,
        itemName: cur.name,
        deltaQty: -entry.value,
        unit: cur.unit,
        actionType: 'Penjualan POS',
        barista: barista,
        timestamp: DateTime.now(),
        note: 'Auto-deduct Kasir $orderNumber',
      ));
      if (nextQty <= cur.minQty) {
        lowAlerts.add('${cur.name} menipis (${nextQty.toStringAsFixed(0)} ${cur.unit})');
      }
    }
    _memoryCache = mutable;
    await _persistStockItems();
    return lowAlerts;
  }

  /// Menghitung jumlah item yang stoknya menipis atau habis
  static int getLowStockAlertCount(List<StockItem> items) {
    return items.where((i) => i.status == StockStatus.low || i.status == StockStatus.outOfStock).length;
  }

  static Future<bool> deleteItem(String itemId) async {
    final items = await loadStockItems();
    final next = items.where((i) => i.id != itemId).toList();
    if (next.length == items.length) return false;
    _memoryCache = next;
    await _persistStockItems();
    return true;
  }

  static Future<List<String>> loadCustomCategories() async {
    try {
      final info = await _resolveScope();
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('${info.scope}_custom_stock_cats_v1');
      if (raw == null || raw.isEmpty) return const [];
      final decoded = json.decode(raw);
      if (decoded is List) {
        return decoded
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  static Future<void> addCustomCategory(String name) async {
    final clean = name.trim();
    if (clean.length < 2) return;
    final current = List<String>.from(await loadCustomCategories());
    if (!current.any((c) => c.toLowerCase() == clean.toLowerCase())) {
      current.add(clean);
      final info = await _resolveScope();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '${info.scope}_custom_stock_cats_v1',
        json.encode(current),
      );
    }
  }

  static Future<void> removeCustomCategory(String name) async {
    final current = List<String>.from(await loadCustomCategories())
      ..removeWhere((c) => c.toLowerCase() == name.toLowerCase());
    final info = await _resolveScope();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '${info.scope}_custom_stock_cats_v1',
      json.encode(current),
    );
  }

  static Future<int> loadGridColumns() async {
    try {
      final info = await _resolveScope();
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getInt('${info.scope}_stock_grid_cols_v1') ?? 3).clamp(1, 4);
    } catch (_) {
      return 3;
    }
  }

  static Future<void> saveGridColumns(int cols) async {
    try {
      final info = await _resolveScope();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('${info.scope}_stock_grid_cols_v1', cols.clamp(1, 4));
    } catch (_) {}
  }
}
