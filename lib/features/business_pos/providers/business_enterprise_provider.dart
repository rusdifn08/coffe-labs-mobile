import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/business_enterprise_models.dart';

class BusinessEnterpriseState {
  final BusinessEnterpriseSettings settings;
  final List<BusinessHomeCardPref> cardPrefs;
  final List<BusinessFinanceEntry> entries;
  final List<ParkedPosOrder> parkedOrders;
  final bool baselineActive;
  final bool loaded;

  const BusinessEnterpriseState({
    this.settings = const BusinessEnterpriseSettings(),
    required this.cardPrefs,
    this.entries = const [],
    this.parkedOrders = const [],
    this.baselineActive = true,
    this.loaded = false,
  });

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

  Iterable<BusinessFinanceEntry> get _incomeEntries => entries.where((e) => e.isIncome);
  Iterable<BusinessFinanceEntry> get _expenseEntries => entries.where((e) => !e.isIncome);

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

  BusinessEnterpriseState copyWith({
    BusinessEnterpriseSettings? settings,
    List<BusinessHomeCardPref>? cardPrefs,
    List<BusinessFinanceEntry>? entries,
    List<ParkedPosOrder>? parkedOrders,
    bool? baselineActive,
    bool? loaded,
  }) {
    return BusinessEnterpriseState(
      settings: settings ?? this.settings,
      cardPrefs: cardPrefs ?? this.cardPrefs,
      entries: entries ?? this.entries,
      parkedOrders: parkedOrders ?? this.parkedOrders,
      baselineActive: baselineActive ?? this.baselineActive,
      loaded: loaded ?? this.loaded,
    );
  }
}

class BusinessEnterpriseNotifier extends Notifier<BusinessEnterpriseState> {
  static const String _storageKey = 'business_enterprise_state_v1';

  @override
  BusinessEnterpriseState build() {
    Future.microtask(_hydrate);
    return BusinessEnterpriseState.initial();
  }

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) {
        state = state.copyWith(loaded: true);
        return;
      }
      final map = json.decode(raw) as Map<String, dynamic>;
      final settings = map['settings'] is Map
          ? BusinessEnterpriseSettings.fromJson(
              Map<String, dynamic>.from(map['settings'] as Map),
            )
          : const BusinessEnterpriseSettings();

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

      state = state.copyWith(
        settings: settings,
        cardPrefs: cardPrefs,
        entries: entries,
        parkedOrders: parkedOrders,
        baselineActive: map['baselineActive'] != false,
        loaded: true,
      );
    } catch (_) {
      state = state.copyWith(loaded: true);
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = {
        'settings': state.settings.toJson(),
        'cardPrefs': state.cardPrefs.map((c) => c.toJson()).toList(),
        'entries': state.entries.map((e) => e.toJson()).toList(),
        'parkedOrders': state.parkedOrders.map((o) => o.toJson()).toList(),
        'baselineActive': state.baselineActive,
      };
      await prefs.setString(_storageKey, json.encode(payload));
    } catch (_) {}
  }

  Future<void> updateSettings(BusinessEnterpriseSettings next) async {
    state = state.copyWith(settings: next);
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
