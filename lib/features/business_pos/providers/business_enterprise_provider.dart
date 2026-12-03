import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/storage/user_scoped_storage.dart';
import '../../../services/auth_service.dart';
import '../models/business_enterprise_models.dart';
import '../services/business_demo_policy.dart';

class BusinessEnterpriseState {
  final BusinessEnterpriseSettings settings;
  final List<BusinessHomeCardPref> cardPrefs;
  final List<BusinessFinanceEntry> entries;
  final List<ParkedPosOrder> parkedOrders;
  final bool baselineActive;
  final bool isDemoUser;
  final bool loaded;
  final bool isFinanceUnlocked;

  const BusinessEnterpriseState({
    this.settings = const BusinessEnterpriseSettings(),
    required this.cardPrefs,
    this.entries = const [],
    this.parkedOrders = const [],
    this.baselineActive = false,
    this.isDemoUser = false,
    this.loaded = false,
    this.isFinanceUnlocked = false,
  });

  bool get isHomeKpiMasked => settings.maskHomeKpiByDefault && !isFinanceUnlocked;

  bool get isFinanceLocked => settings.hasFinancePassword && !isFinanceUnlocked;

  factory BusinessEnterpriseState.initial() => BusinessEnterpriseState(
        cardPrefs: BusinessHomeCardPref.defaults(),
      );

  int get _baseSales => baselineActive ? 1845000 : 0;
  int get _baseOrders => baselineActive ? 48 : 0;
  int get _baseCups => baselineActive ? 62 : 0;
  int get _baseCash => baselineActive ? 720000 : 0;
  int get _baseQris => baselineActive ? 965000 : 0;
  int get _baseCard => baselineActive ? 160000 : 0;
  int get _baseDiscount => baselineActive ? 45000 : 0;
  int get _baseCogs => baselineActive ? 590400 : 0;
  int get _baseOpex => baselineActive ? 185000 : 0;

  static bool isSameLocalDate(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  /// Seluruh pemasukan dan pengeluaran **Hari Ini** (reset otomatis saat ganti tanggal).
  Iterable<BusinessFinanceEntry> get _incomeEntries {
    final now = DateTime.now();
    return entries.where((e) => e.isIncome && isSameLocalDate(e.timestamp, now));
  }

  Iterable<BusinessFinanceEntry> get _expenseEntries {
    final now = DateTime.now();
    return entries.where((e) => !e.isIncome && isSameLocalDate(e.timestamp, now));
  }

  List<BusinessFinanceEntry> entriesForPeriod(
    String period, {
    DateTime? specificDate,
    DateTime? referenceNow,
  }) {
    final now = (referenceNow ?? DateTime.now()).toLocal();
    final todayStart = DateTime(now.year, now.month, now.day);
    final list = entries.where((e) {
      final ts = e.timestamp.toLocal();
      switch (period) {
        case 'Hari Ini':
          return isSameLocalDate(ts, now);
        case 'Kemarin':
          final yesterday = todayStart.subtract(const Duration(days: 1));
          return isSameLocalDate(ts, yesterday);
        case '7 Hari':
          final cutoff = todayStart.subtract(const Duration(days: 6));
          return !ts.isBefore(cutoff);
        case '30 Hari':
          final cutoff = todayStart.subtract(const Duration(days: 29));
          return !ts.isBefore(cutoff);
        case 'Tanggal':
          final target = (specificDate ?? now).toLocal();
          return isSameLocalDate(ts, target);
        case 'Semua':
        default:
          return true;
      }
    }).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  ({
    int salesRp,
    int ordersCount,
    int cupsCount,
    int cogsRp,
    int opexRp,
    int cashRp,
    int qrisRp,
    int cardRp,
    int discountRp,
    int grossProfitRp,
    int netProfitRp,
    double marginPercent,
  }) summaryForPeriod(
    String period, {
    DateTime? specificDate,
    DateTime? referenceNow,
  }) {
    final now = (referenceNow ?? DateTime.now()).toLocal();
    final filtered = entriesForPeriod(
      period,
      specificDate: specificDate,
      referenceNow: now,
    );
    final includeDemoBaseline =
        baselineActive && isDemoUser && period == 'Hari Ini';
    final incomes = filtered.where((e) => e.isIncome).toList();
    final expenses = filtered.where((e) => !e.isIncome).toList();

    final salesRp = (includeDemoBaseline ? _baseSales : 0) +
        incomes.fold<int>(0, (s, e) => s + e.amountRp);
    final ordersCount = (includeDemoBaseline ? _baseOrders : 0) + incomes.length;
    final cupsCount = (includeDemoBaseline ? _baseCups : 0) +
        incomes.fold<int>(0, (s, e) => s + e.cupsCount);
    final cogsRp = (includeDemoBaseline ? _baseCogs : 0) +
        incomes.fold<int>(0, (s, e) => s + e.cogsRp);
    final opexRp = (includeDemoBaseline ? _baseOpex : 0) +
        expenses.fold<int>(0, (s, e) => s + e.amountRp);
    final cashRp = (includeDemoBaseline ? _baseCash : 0) +
        incomes
            .where((e) => e.paymentMethod.toLowerCase() == 'cash')
            .fold<int>(0, (s, e) => s + e.amountRp);
    final qrisRp = (includeDemoBaseline ? _baseQris : 0) +
        incomes
            .where((e) => e.paymentMethod.toLowerCase() == 'qris')
            .fold<int>(0, (s, e) => s + e.amountRp);
    final cardRp = (includeDemoBaseline ? _baseCard : 0) +
        incomes.where((e) {
          final pm = e.paymentMethod.toLowerCase();
          return pm != 'cash' && pm != 'qris';
        }).fold<int>(0, (s, e) => s + e.amountRp);
    final discountRp = (includeDemoBaseline ? _baseDiscount : 0) +
        incomes.fold<int>(0, (s, e) => s + e.discountRp);
    final gross = salesRp - cogsRp;
    final net = gross - opexRp;
    final margin = salesRp > 0 ? ((net / salesRp) * 100).clamp(-100.0, 100.0) : 0.0;

    return (
      salesRp: salesRp,
      ordersCount: ordersCount,
      cupsCount: cupsCount,
      cogsRp: cogsRp,
      opexRp: opexRp,
      cashRp: cashRp,
      qrisRp: qrisRp,
      cardRp: cardRp,
      discountRp: discountRp,
      grossProfitRp: gross,
      netProfitRp: net,
      marginPercent: margin.toDouble(),
    );
  }

  int get totalSalesRp =>
      _baseSales + _incomeEntries.fold<int>(0, (s, e) => s + e.amountRp);

  int get totalOrdersCount => _baseOrders + _incomeEntries.length;

  int get totalCupsSold =>
      _baseCups + _incomeEntries.fold<int>(0, (s, e) => s + e.cupsCount);

  int get averageTicketRp =>
      totalOrdersCount > 0 ? (totalSalesRp / totalOrdersCount).round() : 0;

  int get cashTotalRp =>
      _baseCash +
      _incomeEntries
          .where((e) => e.paymentMethod.toLowerCase() == 'cash')
          .fold<int>(0, (s, e) => s + e.amountRp);

  int get qrisTotalRp =>
      _baseQris +
      _incomeEntries
          .where((e) => e.paymentMethod.toLowerCase() == 'qris')
          .fold<int>(0, (s, e) => s + e.amountRp);

  int get cardTotalRp =>
      _baseCard +
      _incomeEntries
          .where((e) {
            final pm = e.paymentMethod.toLowerCase();
            return pm != 'cash' && pm != 'qris';
          })
          .fold<int>(0, (s, e) => s + e.amountRp);

  int get discountTotalRp =>
      _baseDiscount + _incomeEntries.fold<int>(0, (s, e) => s + e.discountRp);

  int get totalCogsRp =>
      _baseCogs + _incomeEntries.fold<int>(0, (s, e) => s + e.cogsRp);

  int get totalExpensesRp =>
      _baseOpex + _expenseEntries.fold<int>(0, (s, e) => s + e.amountRp);

  int get grossProfitRp => totalSalesRp - totalCogsRp;

  int get netProfitRp => grossProfitRp - totalExpensesRp;

  double get netMarginPercent =>
      totalSalesRp > 0 ? ((netProfitRp / totalSalesRp) * 100).clamp(-100.0, 100.0) : 0.0;

  double get targetProgress => settings.dailyTargetRp > 0
      ? (totalSalesRp / settings.dailyTargetRp).clamp(0.0, 1.5)
      : 0.0;

  List<BusinessHomeCardPref> get orderedAllCards {
    final sorted = List<BusinessHomeCardPref>.from(cardPrefs);
    sorted.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return a.order.compareTo(b.order);
    });
    return sorted;
  }

  List<BusinessHomeCardPref> get orderedVisibleCards =>
      orderedAllCards.where((c) => c.isVisible).toList();

  /// Analisis jam sibuk: hanya menampilkan baseline demo untuk akun `rusdifn08`,
  /// sedangkan akun bisnis lain murni dihitung dari transaksi nyata.
  List<({String hour, int orders, bool isPeak})> get peakHoursData {
    const slots = [7, 8, 10, 12, 14, 17, 19, 21];
    final countsBySlot = <int, int>{
      for (final h in slots) h: 0,
    };

    if (baselineActive && isDemoUser) {
      countsBySlot[7] = 12;
      countsBySlot[8] = 44;
      countsBySlot[10] = 21;
      countsBySlot[12] = 38;
      countsBySlot[14] = 24;
      countsBySlot[17] = 31;
      countsBySlot[19] = 42;
      countsBySlot[21] = 18;
    }

    for (final entry in _incomeEntries) {
      final h = entry.timestamp.hour;
      int nearest = slots.first;
      int minDiff = (h - nearest).abs();
      for (final s in slots) {
        final d = (h - s).abs();
        if (d < minDiff) {
          minDiff = d;
          nearest = s;
        }
      }
      countsBySlot[nearest] = (countsBySlot[nearest] ?? 0) + 1;
    }

    final maxOrders = countsBySlot.values.fold<int>(0, (a, b) => a > b ? a : b);
    return slots.map((h) {
      final orders = countsBySlot[h] ?? 0;
      final label = '${h.toString().padLeft(2, '0')}:00';
      return (
        hour: label,
        orders: orders,
        isPeak: maxOrders > 0 && orders >= (maxOrders * 0.85).ceil(),
      );
    }).toList();
  }

  /// Top menu terlaris: demo hanya untuk `rusdifn08`, akun lain dari order nyata.
  List<({String name, String meta, int cups, int revenueRp})> get topMenuData {
    if (baselineActive && isDemoUser) {
      return const [
        (
          name: 'Geisha Panama Pour Over',
          meta: 'Filter • Geisha Specialty',
          cups: 18,
          revenueRp: 630000,
        ),
        (
          name: 'Iced Oat Flat White (Oatside)',
          meta: 'Espresso • Oatmilk',
          cups: 15,
          revenueRp: 720000,
        ),
        (
          name: 'Single Origin Filter V60 Ethiopia',
          meta: 'Manual Brew • Floral Jasmine',
          cups: 11,
          revenueRp: 462000,
        ),
        (
          name: 'Cappucino Double Ristretto',
          meta: 'Espresso • Fresh Milk',
          cups: 9,
          revenueRp: 225000,
        ),
      ];
    }

    final grouped = <String, ({int cups, int rev, String pm})>{};
    for (final e in _incomeEntries) {
      final cleanTitle = e.title.trim().isEmpty ? 'Order Kedai' : e.title.trim();
      final prev = grouped[cleanTitle];
      grouped[cleanTitle] = (
        cups: (prev?.cups ?? 0) + (e.cupsCount > 0 ? e.cupsCount : 1),
        rev: (prev?.rev ?? 0) + e.amountRp,
        pm: e.paymentMethod,
      );
    }

    final list = grouped.entries
        .map((kv) => (
              name: kv.key,
              meta: 'Pembayaran ${kv.value.pm}',
              cups: kv.value.cups,
              revenueRp: kv.value.rev,
            ))
        .toList()
      ..sort((a, b) => b.revenueRp.compareTo(a.revenueRp));
    return list.take(5).toList();
  }

  BusinessEnterpriseState copyWith({
    BusinessEnterpriseSettings? settings,
    List<BusinessHomeCardPref>? cardPrefs,
    List<BusinessFinanceEntry>? entries,
    List<ParkedPosOrder>? parkedOrders,
    bool? baselineActive,
    bool? isDemoUser,
    bool? loaded,
    bool? isFinanceUnlocked,
  }) {
    return BusinessEnterpriseState(
      settings: settings ?? this.settings,
      cardPrefs: cardPrefs ?? this.cardPrefs,
      entries: entries ?? this.entries,
      parkedOrders: parkedOrders ?? this.parkedOrders,
      baselineActive: baselineActive ?? this.baselineActive,
      isDemoUser: isDemoUser ?? this.isDemoUser,
      loaded: loaded ?? this.loaded,
      isFinanceUnlocked: isFinanceUnlocked ?? this.isFinanceUnlocked,
    );
  }
}

class BusinessEnterpriseNotifier extends Notifier<BusinessEnterpriseState> {
  static const String _storageBaseKey = 'business_enterprise_state_v2';
  Completer<void>? _hydrateCompleter;

  @override
  BusinessEnterpriseState build() {
    void onSessionChanged() {
      unawaited(reloadForActiveUser());
    }

    AuthService.changeNotifier.addListener(onSessionChanged);
    ref.onDispose(() {
      AuthService.changeNotifier.removeListener(onSessionChanged);
    });

    Future.microtask(_ensureHydrated);
    return BusinessEnterpriseState.initial();
  }

  Future<void> _ensureHydrated() async {
    if (state.loaded) return;
    if (_hydrateCompleter != null) {
      await _hydrateCompleter!.future;
      return;
    }
    await _hydrate();
  }

  Future<void> reloadForActiveUser() => _hydrate();

  Future<String> _resolveScopedStorageKey() async {
    final user = await AuthService.getCurrentUser();
    final uid = (user != null && user.id.trim().isNotEmpty)
        ? user.id
        : (user?.username.trim().isNotEmpty == true
            ? 'usr_${user!.username.trim()}'
            : null);
    return UserScopedStorage.scopedKeyAsync(_storageBaseKey, userId: uid);
  }

  Future<void> _hydrate() async {
    final completer = Completer<void>();
    _hydrateCompleter = completer;
    try {
      final prefs = await SharedPreferences.getInstance();
      final user = await AuthService.getCurrentUser();
      final isDemo = BusinessDemoPolicy.isDemoUsername(user?.username);
      final key = await _resolveScopedStorageKey();
      final raw = prefs.getString(key);

      final defaultBarista = (user?.fullName.trim().isNotEmpty == true)
          ? user!.fullName.trim()
          : (isDemo ? 'Labs Business Demo' : 'Barista / Owner');
      final defaultSettings = isDemo
          ? const BusinessEnterpriseSettings(
              activeBaristaName: 'Labs Business Demo',
              baristaRoster: [
                'Labs Business Demo',
                'Barista Shift Pagi',
                'Barista Shift Sore',
              ],
              storeAddress: 'Coffee Labs Slow Bar & Roastery',
            )
          : BusinessEnterpriseSettings(
              openingCashRp: 0,
              activeBaristaName: defaultBarista,
              baristaRoster: [defaultBarista],
            );

      if (raw == null || raw.isEmpty) {
        state = BusinessEnterpriseState(
          settings: defaultSettings,
          cardPrefs: BusinessHomeCardPref.defaults(),
          entries: const [],
          parkedOrders: const [],
          baselineActive: isDemo,
          isDemoUser: isDemo,
          loaded: true,
        );
        return;
      }

      final map = json.decode(raw) as Map<String, dynamic>;
      final settings = map['settings'] is Map
          ? BusinessEnterpriseSettings.fromJson(
              Map<String, dynamic>.from(map['settings'] as Map),
            )
          : defaultSettings;

      final savedCardsRaw = map['cardPrefs'];
      var cardPrefs = BusinessHomeCardPref.defaults();
      if (savedCardsRaw is List && savedCardsRaw.isNotEmpty) {
        final parsed = savedCardsRaw
            .whereType<Map>()
            .map((m) => BusinessHomeCardPref.fromJson(Map<String, dynamic>.from(m)))
            .toList();
        final existingIds = parsed.map((c) => c.id).toSet();
        for (final def in BusinessHomeCardPref.defaults()) {
          if (!existingIds.contains(def.id)) {
            parsed.add(def.copyWith(order: parsed.length));
          }
        }
        cardPrefs = parsed;
      }

      final entriesRaw = map['entries'];
      final entries = entriesRaw is List
          ? entriesRaw
              .whereType<Map>()
              .map((m) => BusinessFinanceEntry.fromJson(Map<String, dynamic>.from(m)))
              .toList()
          : <BusinessFinanceEntry>[];

      final parkedRaw = map['parkedOrders'];
      final parkedOrders = parkedRaw is List
          ? parkedRaw
              .whereType<Map>()
              .map((m) => ParkedPosOrder.fromJson(Map<String, dynamic>.from(m)))
              .toList()
          : <ParkedPosOrder>[];

      state = BusinessEnterpriseState(
        settings: settings,
        cardPrefs: cardPrefs,
        entries: entries,
        parkedOrders: parkedOrders,
        baselineActive: isDemo ? (map['baselineActive'] != false) : false,
        isDemoUser: isDemo,
        loaded: true,
      );
    } catch (_) {
      state = state.copyWith(loaded: true);
    } finally {
      if (!completer.isCompleted) {
        completer.complete();
      }
      if (identical(_hydrateCompleter, completer)) {
        _hydrateCompleter = null;
      }
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await _resolveScopedStorageKey();
      final payload = {
        'settings': state.settings.toJson(),
        'cardPrefs': state.cardPrefs.map((c) => c.toJson()).toList(),
        'entries': state.entries.map((e) => e.toJson()).toList(),
        'parkedOrders': state.parkedOrders.map((o) => o.toJson()).toList(),
        'baselineActive': state.baselineActive,
      };
      await prefs.setString(key, json.encode(payload));
    } catch (_) {}
  }

  Future<void> updateSettings(BusinessEnterpriseSettings next) async {
    await _ensureHydrated();
    state = state.copyWith(settings: next);
    await _persist();
  }

  Future<void> setFinancePassword({
    required String password,
    String hint = '',
  }) async {
    final trimmed = password.trim();
    if (trimmed.length < 4) return;
    await _ensureHydrated();
    state = state.copyWith(
      settings: state.settings.copyWith(
        financePasswordHash: BusinessEnterpriseSettings.hashFinancePassword(trimmed),
        financePasswordHint: hint.trim(),
        maskHomeKpiByDefault: true,
      ),
      isFinanceUnlocked: true,
    );
    await _persist();
  }

  Future<bool> verifyAndUnlockFinance(String candidate) async {
    await _ensureHydrated();
    if (!state.settings.hasFinancePassword) {
      state = state.copyWith(isFinanceUnlocked: true);
      return true;
    }
    final valid = state.settings.verifyFinancePassword(candidate);
    if (valid) {
      state = state.copyWith(isFinanceUnlocked: true);
    }
    return valid;
  }

  /// Membuka gembok keuangan di sesi aktif setelah terverifikasi oleh BusinessSecurityService.
  void unlockFinanceVaultWithSecurity() {
    state = state.copyWith(isFinanceUnlocked: true);
  }

  Future<bool> changeFinancePassword({
    required String currentPassword,
    required String newPassword,
    String? hint,
  }) async {
    await _ensureHydrated();
    if (state.settings.hasFinancePassword &&
        !state.settings.verifyFinancePassword(currentPassword)) {
      return false;
    }
    final cleanNew = newPassword.trim();
    if (cleanNew.length < 4) return false;
    state = state.copyWith(
      settings: state.settings.copyWith(
        financePasswordHash:
            BusinessEnterpriseSettings.hashFinancePassword(cleanNew),
        financePasswordHint: hint?.trim() ?? state.settings.financePasswordHint,
      ),
      isFinanceUnlocked: true,
    );
    await _persist();
    return true;
  }

  Future<bool> removeFinancePassword(String currentPassword) async {
    await _ensureHydrated();
    if (state.settings.hasFinancePassword &&
        !state.settings.verifyFinancePassword(currentPassword)) {
      return false;
    }
    state = state.copyWith(
      settings: state.settings.copyWith(
        financePasswordHash: '',
        financePasswordHint: '',
      ),
      isFinanceUnlocked: false,
    );
    await _persist();
    return true;
  }

  void lockFinanceVault() {
    state = state.copyWith(isFinanceUnlocked: false);
  }

  Future<void> updateSocialProfile(BusinessSocialProfileConfig next) async {
    await _ensureHydrated();
    state = state.copyWith(
      settings: state.settings.copyWith(socialProfile: next),
    );
    await _persist();
  }

  Future<void> addBaristaToRoster(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _ensureHydrated();
    final roster = List<String>.from(state.settings.baristaRoster);
    final exists = roster.any((e) => e.toLowerCase() == trimmed.toLowerCase());
    if (!exists) {
      roster.add(trimmed);
    }
    state = state.copyWith(
      settings: state.settings.copyWith(
        baristaRoster: roster,
        activeBaristaName: trimmed,
      ),
    );
    await _persist();
  }

  Future<void> removeBaristaFromRoster(String name) async {
    await _ensureHydrated();
    final roster = List<String>.from(state.settings.baristaRoster);
    if (roster.length <= 1) return;
    roster.remove(name);
    final active = state.settings.activeBaristaName == name
        ? roster.first
        : state.settings.activeBaristaName;
    state = state.copyWith(
      settings: state.settings.copyWith(
        baristaRoster: roster,
        activeBaristaName: active,
      ),
    );
    await _persist();
  }

  Future<void> addCustomShift(String shiftName) async {
    final trimmed = shiftName.trim();
    if (trimmed.isEmpty) return;
    await _ensureHydrated();
    final shifts = List<String>.from(state.settings.shiftOptions);
    final exists = shifts.any((e) => e.toLowerCase() == trimmed.toLowerCase());
    if (!exists) {
      shifts.add(trimmed);
    }
    state = state.copyWith(
      settings: state.settings.copyWith(
        shiftOptions: shifts,
        activeShiftName: trimmed,
      ),
    );
    await _persist();
  }

  Future<void> setPosLayout({int? menuColumns, double? cartWidthPercent}) async {
    await _ensureHydrated();
    state = state.copyWith(
      settings: state.settings.copyWith(
        posMenuColumns: menuColumns ?? state.settings.posMenuColumns,
        posCartWidthPercent: cartWidthPercent ?? state.settings.posCartWidthPercent,
      ),
    );
    await _persist();
  }

  Future<void> toggleMenuCategory(String category) async {
    final trimmed = category.trim();
    if (trimmed.isEmpty) return;
    await _ensureHydrated();
    final enabled = List<String>.from(state.settings.enabledMenuCategories);
    final idx = enabled.indexWhere(
      (c) => c.toLowerCase() == trimmed.toLowerCase(),
    );
    if (idx >= 0) {
      if (enabled.length <= 1 && state.settings.customMenuCategories.isEmpty) {
        return; // sisakan minimal 1 kategori aktif
      }
      enabled.removeAt(idx);
    } else {
      enabled.add(trimmed);
    }
    state = state.copyWith(
      settings: state.settings.copyWith(enabledMenuCategories: enabled),
    );
    await _persist();
  }

  Future<void> addCustomMenuCategory(String category) async {
    final trimmed = category.trim();
    if (trimmed.length < 2) return;
    await _ensureHydrated();
    final custom = List<String>.from(state.settings.customMenuCategories);
    final enabled = List<String>.from(state.settings.enabledMenuCategories);
    final inCustom = custom.any((c) => c.toLowerCase() == trimmed.toLowerCase());
    final inEnabled = enabled.any((c) => c.toLowerCase() == trimmed.toLowerCase());
    if (!inCustom &&
        !BusinessEnterpriseSettings.allBuiltInMenuCategories
            .any((c) => c.toLowerCase() == trimmed.toLowerCase())) {
      custom.add(trimmed);
    } else if (!inEnabled) {
      enabled.add(trimmed);
    }
    state = state.copyWith(
      settings: state.settings.copyWith(
        enabledMenuCategories: enabled,
        customMenuCategories: custom,
      ),
    );
    await _persist();
  }

  Future<void> removeCustomMenuCategory(String category) async {
    await _ensureHydrated();
    final custom = List<String>.from(state.settings.customMenuCategories)
      ..removeWhere((c) => c.toLowerCase() == category.toLowerCase());
    final enabled = List<String>.from(state.settings.enabledMenuCategories)
      ..removeWhere((c) => c.toLowerCase() == category.toLowerCase());
    state = state.copyWith(
      settings: state.settings.copyWith(
        enabledMenuCategories: enabled.isEmpty
            ? BusinessEnterpriseSettings.defaultEnabledMenuCategories
            : enabled,
        customMenuCategories: custom,
      ),
    );
    await _persist();
  }

  Future<void> toggleCardVisibility(String cardId) async {
    final visibleCount = state.cardPrefs.where((c) => c.isVisible).length;
    final updated = state.cardPrefs.map((c) {
      if (c.id != cardId) return c;
      if (c.isVisible && visibleCount <= 1) return c;
      return c.copyWith(isVisible: !c.isVisible);
    }).toList();
    state = state.copyWith(cardPrefs: updated);
    await _persist();
  }

  Future<void> toggleCardPinned(String cardId) async {
    final updated = state.cardPrefs
        .map((c) => c.id == cardId ? c.copyWith(isPinned: !c.isPinned) : c)
        .toList();
    state = state.copyWith(cardPrefs: updated);
    await _persist();
  }

  Future<void> moveCard(String cardId, int delta) async {
    final sorted = List<BusinessHomeCardPref>.from(state.orderedAllCards);
    final idx = sorted.indexWhere((c) => c.id == cardId);
    if (idx == -1) return;
    final targetIdx = (idx + delta).clamp(0, sorted.length - 1);
    if (targetIdx == idx) return;

    final item = sorted.removeAt(idx);
    sorted.insert(targetIdx, item);
    final reindexed = List<BusinessHomeCardPref>.generate(
      sorted.length,
      (i) => sorted[i].copyWith(order: i),
    );
    state = state.copyWith(cardPrefs: reindexed);
    await _persist();
  }

  Future<void> updateCardStyle(
    String cardId, {
    int? accentIndex,
    String? customSubtitle,
  }) async {
    final updated = state.cardPrefs.map((c) {
      if (c.id != cardId) return c;
      return c.copyWith(
        accentIndex: accentIndex?.clamp(0, 5),
        customSubtitle: customSubtitle,
      );
    }).toList();
    state = state.copyWith(cardPrefs: updated);
    await _persist();
  }

  Future<void> resetCardsToDefault() async {
    state = state.copyWith(cardPrefs: BusinessHomeCardPref.defaults());
    await _persist();
  }

  Future<void> recordPosSale({
    required String orderNumber,
    required String customerOrTable,
    required String paymentMethod,
    required int totalRp,
    required int discountRp,
    required int cupsCount,
    required String summaryTitle,
  }) async {
    await _ensureHydrated();
    final entry = BusinessFinanceEntry(
      id: 'sale_${DateTime.now().microsecondsSinceEpoch}',
      title: summaryTitle,
      category: 'Penjualan POS',
      amountRp: totalRp,
      cogsRp: (totalRp * 0.32).round(),
      isIncome: true,
      paymentMethod: paymentMethod,
      customerOrTable: customerOrTable,
      orderNumber: orderNumber,
      cupsCount: cupsCount,
      discountRp: discountRp,
      timestamp: DateTime.now(),
    );
    state = state.copyWith(entries: [entry, ...state.entries]);
    await _persist();
  }

  Future<void> recordExpense({
    required String title,
    required String category,
    required int amountRp,
    String paymentMethod = 'Cash',
  }) async {
    await _ensureHydrated();
    final entry = BusinessFinanceEntry(
      id: 'exp_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      category: category,
      amountRp: amountRp,
      isIncome: false,
      paymentMethod: paymentMethod,
      timestamp: DateTime.now(),
    );
    state = state.copyWith(entries: [entry, ...state.entries]);
    await _persist();
  }

  Future<void> deleteEntry(String entryId) async {
    state = state.copyWith(
      entries: state.entries.where((e) => e.id != entryId).toList(),
    );
    await _persist();
  }

  Future<void> parkOrder(ParkedPosOrder order) async {
    await _ensureHydrated();
    state = state.copyWith(parkedOrders: [order, ...state.parkedOrders]);
    await _persist();
  }

  Future<void> removeParkedOrder(String id) async {
    state = state.copyWith(
      parkedOrders: state.parkedOrders.where((o) => o.id != id).toList(),
    );
    await _persist();
  }

  Future<void> resetShiftCounters() async {
    state = state.copyWith(entries: [], baselineActive: false);
    await _persist();
  }

  String buildOwnerReportText(String storeName) {
    final nf = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final dateStr = DateFormat('dd/MM/yyyy • HH:mm').format(DateTime.now());
    final expectedDrawer = state.settings.openingCashRp + state.cashTotalRp;
    return [
      '*LAPORAN OPERASIONAL KEDAI*',
      storeName,
      dateStr,
      '--------------------------------',
      'Omset Kotor : ${nf.format(state.totalSalesRp)}',
      'Total Order : ${state.totalOrdersCount} order (${state.totalCupsSold} cup)',
      'HPP / COGS  : -${nf.format(state.totalCogsRp)}',
      'Biaya OpEx  : -${nf.format(state.totalExpensesRp)}',
      '*Laba Bersih : ${nf.format(state.netProfitRp)} (${state.netMarginPercent.toStringAsFixed(1)}%)*',
      '--------------------------------',
      'Tunai : ${nf.format(state.cashTotalRp)}',
      'QRIS  : ${nf.format(state.qrisTotalRp)}',
      'Kartu : ${nf.format(state.cardTotalRp)}',
      'Ekspektasi Laci Kasir (Modal+Tunai): ${nf.format(expectedDrawer)}',
      'Barista Bertugas: ${state.settings.activeBaristaName}',
    ].join('\n');
  }
}

final businessEnterpriseProvider =
    NotifierProvider<BusinessEnterpriseNotifier, BusinessEnterpriseState>(
  BusinessEnterpriseNotifier.new,
);
