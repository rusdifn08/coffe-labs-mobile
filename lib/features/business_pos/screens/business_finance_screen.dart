import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../theme/business_theme.dart';
import '../providers/business_enterprise_provider.dart';
import '../services/business_stock_service.dart';
import '../services/thermal_receipt_service.dart';
import '../widgets/business_home_card_settings_sheet.dart';
import 'shift_summary_screen.dart';

class BusinessFinanceScreen extends ConsumerStatefulWidget {
  const BusinessFinanceScreen({super.key});

  @override
  ConsumerState<BusinessFinanceScreen> createState() =>
      _BusinessFinanceScreenState();
}

class _BusinessFinanceScreenState extends ConsumerState<BusinessFinanceScreen> {
  String _selectedPeriod = 'Hari Ini';
  int _selectedSubTab = 0; // 0 = P&L & Buku Kas, 1 = Analitik & Jam Sibuk
  int _brewCapacity = 0;
  static const List<String> _periods = [
    'Hari Ini',
    'Shift Aktif',
    '7 Hari',
    '30 Hari',
  ];

  @override
  void initState() {
    super.initState();
    _loadCapacity();
  }

  Future<void> _loadCapacity() async {
    final stock = await BusinessStockService.loadStockItems();
    if (mounted) {
      setState(() {
        _brewCapacity = BusinessStockService.calculateTotalBrewCapacity(stock);
      });
    }
  }

  void _openAddExpenseDialog() {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String selectedCat = 'Bahan Baku & Susu';
    String paymentMethod = 'Cash';
    const categories = [
      'Bahan Baku & Susu',
      'Biji Kopi Roastery',
      'Packaging & Gelas',
      'Listrik & Internet',
      'Gaji & Bonus Barista',
      'Lainnya',
    ];

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: BusinessTheme.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Text(
            'Catat Pengeluaran Operasional',
            style: TextStyle(
              color: BusinessTheme.textLight,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('finance_exp_title_input'),
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: 'Keterangan Biaya',
                    hintText: 'Contoh: Beli 6L Fresh Milk & Es Kristal',
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('finance_exp_amount_input'),
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Nominal Biaya (Rp)',
                    hintText: '125000',
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCat,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Kategori Pengeluaran',
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedCat = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: ['Cash', 'QRIS', 'Transfer'].map((pm) {
                    final active = paymentMethod == pm;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(pm),
                          selected: active,
                          onSelected: (_) =>
                              setModalState(() => paymentMethod = pm),
                          selectedColor:
                              BusinessTheme.goldAccent.withValues(alpha: 0.2),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              key: const Key('finance_exp_submit_btn'),
              style: ElevatedButton.styleFrom(
                backgroundColor: BusinessTheme.espressoPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                final title = titleCtrl.text.trim();
                final amt = int.tryParse(amountCtrl.text.trim()) ?? 0;
                if (title.isEmpty || amt <= 0) return;
                await ref.read(businessEnterpriseProvider.notifier).recordExpense(
                      title: title,
                      category: selectedCat,
                      amountRp: amt,
                      paymentMethod: paymentMethod,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan Pengeluaran'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyOwnerReport() async {
    final notifier = ref.read(businessEnterpriseProvider.notifier);
    final report = notifier.buildOwnerReportText('Coffee Labs Bar & Roastery');
    await Clipboard.setData(ClipboardData(text: report));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ringkasan P&L Owner disalin ke clipboard (siap kirim WA)!'),
          backgroundColor: BusinessTheme.statusSuccess,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(businessEnterpriseProvider);
    final nf = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    final multiplier = _selectedPeriod == '7 Hari'
        ? 6
        : (_selectedPeriod == '30 Hari' ? 26 : 1);
    final sales = state.totalSalesRp * multiplier;
    final cogs = state.totalCogsRp * multiplier;
    final opex = state.totalExpensesRp * multiplier;
    final netProfit = sales - cogs - opex;
    final marginPct = sales > 0 ? ((netProfit / sales) * 100) : 0.0;

    final cashTotal = state.cashTotalRp * multiplier;
    final qrisTotal = state.qrisTotalRp * multiplier;
    final cardTotal = state.cardTotalRp * multiplier;
    final maxFlow = [cashTotal, qrisTotal, cardTotal, 1].reduce((a, b) => a > b ? a : b);

    return Scaffold(
      backgroundColor: BusinessTheme.bgDark,
      appBar: AppBar(
        backgroundColor: BusinessTheme.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Laporan Keuangan & P&L Kedai',
          style: TextStyle(
            color: BusinessTheme.textLight,
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Salin Laporan WA Owner',
            onPressed: _copyOwnerReport,
            icon: const Icon(
              Icons.share_rounded,
              color: BusinessTheme.goldAccent,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // Period Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _periods.map((p) {
                final active = _selectedPeriod == p;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      p,
                      style: TextStyle(
                        color: active ? Colors.white : BusinessTheme.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    selected: active,
                    selectedColor: BusinessTheme.espressoPrimary,
                    backgroundColor: BusinessTheme.cardBg,
                    onSelected: (_) => setState(() => _selectedPeriod = p),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // Sub-Tab Switcher: P&L & Buku Kas vs Analitik & Jam Sibuk
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: BusinessTheme.bgSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: BusinessTheme.borderSubtle),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    key: const Key('finance_tab_pnl'),
                    onTap: () => setState(() => _selectedSubTab = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: _selectedSubTab == 0
                            ? BusinessTheme.cardBg
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: _selectedSubTab == 0
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'P&L & Buku Kas',
                        style: TextStyle(
                          color: _selectedSubTab == 0
                              ? BusinessTheme.espressoPrimary
                              : BusinessTheme.textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    key: const Key('finance_tab_analytics'),
                    onTap: () => setState(() => _selectedSubTab = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: _selectedSubTab == 1
                            ? BusinessTheme.cardBg
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: _selectedSubTab == 1
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Analitik & Jam Sibuk',
                        style: TextStyle(
                          color: _selectedSubTab == 1
                              ? BusinessTheme.espressoPrimary
                              : BusinessTheme.textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (_selectedSubTab == 1) ...[
            _buildPeakHoursAnalyticsCard(state),
            const SizedBox(height: 14),
            _buildTopMenuAnalyticsCard(state, nf),
            const SizedBox(height: 14),
            _buildOperationalStatusAnalyticsCard(state),
          ] else ...[

          // Hero P&L Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF065F46),
                  Color(0xFF047857),
                  Color(0xFF0D9488),
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF059669).withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'PROFIT & LOSS • ${_selectedPeriod.toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Margin ${marginPct.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          color: Color(0xFF065F46),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Estimasi Laba Bersih (Net Profit)',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  nf.format(netProfit),
                  key: const Key('finance_net_profit_text'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _HeroSubMetric(
                        label: 'Omset Kotor',
                        value: nf.format(sales),
                      ),
                    ),
                    Expanded(
                      child: _HeroSubMetric(
                        label: 'HPP / COGS',
                        value: '-${nf.format(cogs)}',
                      ),
                    ),
                    Expanded(
                      child: _HeroSubMetric(
                        label: 'Biaya OpEx',
                        value: '-${nf.format(opex)}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Quick Owner Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  key: const Key('finance_add_expense_btn'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BusinessTheme.espressoPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _openAddExpenseDialog,
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                  label: const Text(
                    'Catat Biaya OpEx',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: BusinessTheme.espressoPrimary,
                    side: const BorderSide(color: BusinessTheme.borderHighlighted),
                    backgroundColor: BusinessTheme.cardBg,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ShiftSummaryScreen(
                          totalSales: state.totalSalesRp,
                          totalOrders: state.totalOrdersCount,
                          cashTotal: state.cashTotalRp,
                          qrisTotal: state.qrisTotalRp,
                          cardTotal: state.cardTotalRp,
                          discountTotal: state.discountTotalRp,
                          onResetShift: () => ref
                              .read(businessEnterpriseProvider.notifier)
                              .resetShiftCounters(),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(CupertinoIcons.doc_text_fill, size: 17),
                  label: const Text(
                    'Rekap Tutup Shift',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Daily Target Tracker
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BusinessTheme.cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Pencapaian Target Harian',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: BusinessTheme.textLight,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => showBusinessHomeCardSettingsSheet(context),
                      child: const Text(
                        'Ubah Target',
                        style: TextStyle(
                          color: BusinessTheme.goldAccent,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: state.targetProgress.clamp(0.0, 1.0),
                    minHeight: 10,
                    backgroundColor: BusinessTheme.bgSurface,
                    valueColor: AlwaysStoppedAnimation(
                      state.targetProgress >= 1.0
                          ? BusinessTheme.statusSuccess
                          : BusinessTheme.goldAccent,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${nf.format(state.totalSalesRp)} dari target ${nf.format(state.settings.dailyTargetRp)} (${(state.targetProgress * 100).round()}%)',
                  style: const TextStyle(
                    color: BusinessTheme.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Cashflow Payment Breakdown
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BusinessTheme.cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Arus Kas Metode Pembayaran',
                  style: TextStyle(
                    color: BusinessTheme.textLight,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                _CashflowRow(
                  label: 'QRIS / E-Wallet',
                  amountStr: ThermalReceiptService.formatCurrency(qrisTotal),
                  ratio: qrisTotal / maxFlow,
                  color: BusinessTheme.statusInfo,
                ),
                const SizedBox(height: 10),
                _CashflowRow(
                  label: 'Tunai (Cash Drawer)',
                  amountStr: ThermalReceiptService.formatCurrency(cashTotal),
                  ratio: cashTotal / maxFlow,
                  color: BusinessTheme.statusSuccess,
                ),
                const SizedBox(height: 10),
                _CashflowRow(
                  label: 'Kartu Debit / Kredit',
                  amountStr: ThermalReceiptService.formatCurrency(cardTotal),
                  ratio: cardTotal / maxFlow,
                  color: BusinessTheme.goldAccent,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Ledger Entries
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Buku Kas & Catatan Transaksi Baru',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: BusinessTheme.textLight,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${state.entries.length} Entri Live',
                style: const TextStyle(
                  color: BusinessTheme.textMuted,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (state.entries.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BusinessTheme.cardDecoration(),
              child: const Text(
                'Transaksi POS Kasir baru dan pengeluaran OpEx yang Anda catat akan muncul otomatis di sini secara real-time.',
                style: TextStyle(
                  color: BusinessTheme.textMuted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            )
          else
            ...state.entries.take(15).map((entry) {
              final color = entry.isIncome
                  ? BusinessTheme.statusSuccess
                  : BusinessTheme.statusDanger;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(13),
                decoration: BusinessTheme.cardDecoration(borderRadius: 14),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        entry.isIncome
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded,
                        color: color,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: BusinessTheme.textLight,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${entry.category} • ${entry.paymentMethod}',
                            style: const TextStyle(
                              color: BusinessTheme.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${entry.isIncome ? '+' : '-'}${nf.format(entry.amountRp)}',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        if (!entry.isIncome)
                          GestureDetector(
                            onTap: () => ref
                                .read(businessEnterpriseProvider.notifier)
                                .deleteEntry(entry.id),
                            child: const Text(
                              'Hapus',
                              style: TextStyle(
                                color: BusinessTheme.textMuted,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildPeakHoursAnalyticsCard(BusinessEnterpriseState ent) {
    final slots = ent.peakHoursData;
    final maxOrders = slots.fold<int>(1, (a, b) => a > b.orders ? a : b.orders);

    return Container(
      key: const Key('finance_peak_hours_card'),
      padding: const EdgeInsets.all(16),
      decoration: BusinessTheme.cardDecoration(borderRadius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'ANALISIS JAM SIBUK (PEAK HOURS)',
                  style: TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BusinessTheme.badgeDecoration(
                  color: BusinessTheme.goldAccent,
                ),
                child: Text(
                  ent.totalOrdersCount == 0 ? 'Belum Ada Transaksi' : 'Pagi & Malam',
                  style: const TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 138,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: slots.map((h) {
                final pct = h.orders <= 0 ? 0.08 : (h.orders / maxOrders).clamp(0.12, 1.0);
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (h.isPeak && h.orders > 0)
                        Container(
                          margin: const EdgeInsets.only(bottom: 3),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: BusinessTheme.espressoPrimary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'PEAK',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 7,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        )
                      else
                        Text(
                          '${h.orders}',
                          style: const TextStyle(
                            color: BusinessTheme.textMuted,
                            fontSize: 9.5,
                          ),
                        ),
                      const SizedBox(height: 3),
                      Container(
                        width: 20,
                        height: 86 * pct,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: (h.isPeak && h.orders > 0)
                                ? [BusinessTheme.goldLight, BusinessTheme.goldAccent]
                                : [
                                    BusinessTheme.goldAccent.withValues(alpha: 0.45),
                                    BusinessTheme.goldAccent.withValues(alpha: 0.2),
                                  ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        h.hour,
                        style: TextStyle(
                          color: (h.isPeak && h.orders > 0)
                              ? BusinessTheme.textLight
                              : BusinessTheme.textMuted,
                          fontSize: 9,
                          fontWeight:
                              h.isPeak ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopMenuAnalyticsCard(BusinessEnterpriseState ent, NumberFormat nf) {
    final items = ent.topMenuData;
    return Container(
      key: const Key('finance_top_menu_card'),
      padding: const EdgeInsets.all(16),
      decoration: BusinessTheme.cardDecoration(borderRadius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TOP MENU TERLARIS HARI INI',
            style: TextStyle(
              color: BusinessTheme.goldAccent,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 12),
          if (items.isEmpty)
            const Text(
              'Belum ada penjualan tercatat hari ini. Lakukan transaksi di POS Kasir untuk melihat peringkat menu terlaris secara real-time.',
              style: TextStyle(
                color: BusinessTheme.textMuted,
                fontSize: 12,
                height: 1.4,
              ),
            )
          else
            ...items.asMap().entries.map((e) {
              final idx = e.key + 1;
              final it = e.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: idx == 1
                            ? BusinessTheme.goldAccent.withValues(alpha: 0.18)
                            : BusinessTheme.bgSurface,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$idx',
                        style: TextStyle(
                          color: idx == 1
                              ? BusinessTheme.goldAccent
                              : BusinessTheme.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            it.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: BusinessTheme.textLight,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            it.meta,
                            style: const TextStyle(
                              color: BusinessTheme.textMuted,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${it.cups} cup · ${nf.format(it.revenueRp)}',
                      style: const TextStyle(
                        color: BusinessTheme.goldAccent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildOperationalStatusAnalyticsCard(BusinessEnterpriseState ent) {
    final rows = [
      (
        icon: CupertinoIcons.person_crop_circle_badge_checkmark,
        label: 'Barista Bertugas',
        status: ent.settings.activeBaristaName,
      ),
      (
        icon: CupertinoIcons.printer,
        label: 'Printer Thermal',
        status: 'Bluetooth 58mm Siap',
      ),
      (
        icon: CupertinoIcons.cube_box,
        label: 'Kapasitas Stok Seduh',
        status: '~$_brewCapacity Cup Siap',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BusinessTheme.cardDecoration(borderRadius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'STATUS OPERASIONAL BAR',
            style: TextStyle(
              color: BusinessTheme.goldAccent,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 10),
          ...rows.map((r) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                children: [
                  Icon(r.icon, size: 15, color: BusinessTheme.goldAccent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      r.label,
                      style: const TextStyle(
                        color: BusinessTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    r.status,
                    style: const TextStyle(
                      color: BusinessTheme.textLight,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _HeroSubMetric extends StatelessWidget {
  final String label;
  final String value;

  const _HeroSubMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 10.5),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }
}

class _CashflowRow extends StatelessWidget {
  final String label;
  final String amountStr;
  final double ratio;
  final Color color;

  const _CashflowRow({
    required this.label,
    required this.amountStr,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: BusinessTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              amountStr,
              style: const TextStyle(
                color: BusinessTheme.textLight,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio.clamp(0.05, 1.0),
            minHeight: 7,
            backgroundColor: BusinessTheme.bgSurface,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}
