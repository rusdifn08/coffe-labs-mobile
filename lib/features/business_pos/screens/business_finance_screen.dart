import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../services/business_pos_api_service.dart';
import '../../../theme/business_theme.dart';
import '../../business_security/models/business_security_models.dart';
import '../../business_security/screens/business_security_settings_screen.dart';
import '../../business_security/services/business_security_service.dart';
import '../models/business_enterprise_models.dart';
import '../providers/business_enterprise_provider.dart';
import '../services/business_stock_service.dart';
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
  DateTime? _specificDate;
  String _typeFilter = 'Semua'; // Semua, Pemasukan, Pengeluaran
  int _selectedSubTab = 0; // 0 = P&L & Buku Kas, 1 = Analitik & Jam Sibuk
  int _brewCapacity = 0;
  String _storeName = 'Kedai Coffee Labs';
  static const List<String> _periods = [
    'Hari Ini',
    'Kemarin',
    '7 Hari',
    '30 Hari',
    'Semua',
    'Tanggal',
  ];

  @override
  void initState() {
    super.initState();
    _loadCapacity();
  }

  Future<void> _loadCapacity() async {
    final stock = await BusinessStockService.loadStockItems();
    final cfg = await BusinessPosApiService.fetchStoreConfig();
    if (mounted) {
      setState(() {
        _brewCapacity = BusinessStockService.calculateTotalBrewCapacity(stock);
        if (cfg != null && cfg.storeName.trim().length >= 2) {
          _storeName = cfg.storeName.trim();
        }
      });
    }
  }

  Future<void> _pickSpecificDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _specificDate ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      helpText: 'Pilih Tanggal Laporan Keuangan',
    );
    if (picked != null && mounted) {
      setState(() {
        _specificDate = picked;
        _selectedPeriod = 'Tanggal';
      });
    }
  }

  String _activePeriodBadgeLabel() {
    final fmt = DateFormat('dd MMM yyyy');
    if (_selectedPeriod == 'Hari Ini') {
      return 'HARI INI • ${fmt.format(DateTime.now()).toUpperCase()}';
    }
    if (_selectedPeriod == 'Kemarin') {
      final y = DateTime.now().subtract(const Duration(days: 1));
      return 'KEMARIN • ${fmt.format(y).toUpperCase()}';
    }
    if (_selectedPeriod == 'Tanggal' && _specificDate != null) {
      return 'TANGGAL • ${fmt.format(_specificDate!).toUpperCase()}';
    }
    return 'PROFIT & LOSS • ${_selectedPeriod.toUpperCase()}';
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

    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup catat pengeluaran',
      barrierColor: Colors.black.withValues(alpha: 0.22),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (ctx, _, _) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
        child: StatefulBuilder(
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
      ),
    );
  }

  Future<void> _confirmDeleteFinanceEntry(BusinessFinanceEntry entry) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BusinessTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Hapus Catatan Pengeluaran?',
          style: TextStyle(
            color: BusinessTheme.textLight,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'Catatan "${entry.title}" akan dihapus dari Buku Kas & Profit/Loss.',
          style: const TextStyle(color: BusinessTheme.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.statusDanger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final verified = await BusinessSecurityService.guardScope(
      context,
      scope: SecurityScope.deleteData,
      actionLabel: 'Hapus Catatan Keuangan',
    );
    if (!verified || !mounted) return;
    await ref.read(businessEnterpriseProvider.notifier).deleteEntry(entry.id);
  }

  Future<void> _copyOwnerReport() async {
    final notifier = ref.read(businessEnterpriseProvider.notifier);
    final report = notifier.buildOwnerReportText(_storeName);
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

  final TextEditingController _gatePwdCtrl = TextEditingController();
  bool _gateObscure = true;
  String? _gateError;

  @override
  void dispose() {
    _gatePwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _unlockFinanceScreen() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final ok = await ref
        .read(businessEnterpriseProvider.notifier)
        .verifyAndUnlockFinance(_gatePwdCtrl.text);
    if (!mounted) return;
    if (!ok) {
      setState(() => _gateError = 'Password owner salah. Silakan coba lagi.');
      return;
    }
    _gatePwdCtrl.clear();
    setState(() => _gateError = null);
  }

  Widget _buildFinancePasswordGate(BusinessEnterpriseState state) {
    final hint = state.settings.financePasswordHint.trim();
    return Center(
      key: const Key('finance_password_gate'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BusinessTheme.cardDecoration(borderRadius: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: BusinessTheme.goldAccent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.lock_shield_fill,
                    size: 30,
                    color: BusinessTheme.goldAccent,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Laporan Keuangan Terkunci',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: BusinessTheme.textLight,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Masukkan password keuangan yang telah diatur oleh Owner kafe untuk mengakses P&L, omset, & riwayat kas.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: BusinessTheme.textMuted,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                if (hint.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: BusinessTheme.bgDark,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: BusinessTheme.borderSubtle),
                    ),
                    child: Text(
                      'Petunjuk: $hint',
                      style: const TextStyle(
                        color: BusinessTheme.espressoPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  key: const Key('finance_gate_password_input'),
                  controller: _gatePwdCtrl,
                  obscureText: _gateObscure,
                  onSubmitted: (_) => _unlockFinanceScreen(),
                  decoration: InputDecoration(
                    labelText: 'Password Keuangan Owner',
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _gateObscure
                            ? CupertinoIcons.eye
                            : CupertinoIcons.eye_slash,
                        size: 18,
                      ),
                      onPressed: () =>
                          setState(() => _gateObscure = !_gateObscure),
                    ),
                  ),
                ),
                if (_gateError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _gateError!,
                    style: const TextStyle(
                      color: BusinessTheme.statusDanger,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    key: const Key('finance_gate_unlock_btn'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BusinessTheme.espressoPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _unlockFinanceScreen,
                    icon: const Icon(CupertinoIcons.lock_open_fill, size: 17),
                    label: const Text(
                      'Buka Laporan Keuangan',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(businessEnterpriseProvider);
    final locked = state.isFinanceLocked;
    final nf = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    final summary = state.summaryForPeriod(
      _selectedPeriod,
      specificDate: _specificDate,
    );
    final sales = summary.salesRp;
    final cogs = summary.cogsRp;
    final opex = summary.opexRp;
    final netProfit = summary.netProfitRp;
    final marginPct = summary.marginPercent;

    final cashTotal = summary.cashRp;
    final qrisTotal = summary.qrisRp;
    final cardTotal = summary.cardRp;
    final maxFlow = [cashTotal, qrisTotal, cardTotal, 1].reduce((a, b) => a > b ? a : b);

    final periodEntries = state
        .entriesForPeriod(_selectedPeriod, specificDate: _specificDate)
        .where((e) {
          if (_typeFilter == 'Pemasukan') return e.isIncome;
          if (_typeFilter == 'Pengeluaran') return !e.isIncome;
          return true;
        })
        .toList();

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
            tooltip: 'Keamanan PIN / Password / Pola',
            onPressed: () =>
                BusinessSecuritySettingsScreen.openProtected(context),
            icon: const Icon(
              CupertinoIcons.shield_lefthalf_fill,
              color: BusinessTheme.espressoPrimary,
            ),
          ),
          if (!locked && state.settings.hasFinancePassword)
            IconButton(
              key: const Key('finance_lock_btn'),
              tooltip: 'Kunci Laporan Keuangan',
              onPressed: () =>
                  ref.read(businessEnterpriseProvider.notifier).lockFinanceVault(),
              icon: const Icon(
                CupertinoIcons.lock_fill,
                color: BusinessTheme.espressoPrimary,
              ),
            ),
          if (!locked)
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
      body: locked
          ? _buildFinancePasswordGate(state)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                if (!state.settings.hasFinancePassword &&
                    !(BusinessSecurityService.cachedConfigSync
                            ?.isScopeProtected(SecurityScope.financeAccess) ??
                        false))
                  Container(
                    key: const Key('finance_setup_lock_banner'),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: BusinessTheme.cardBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: BusinessTheme.goldAccent.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          CupertinoIcons.lock_shield_fill,
                          size: 18,
                          color: BusinessTheme.goldAccent,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Belum ada kunci Keuangan. Pasang PIN, Password, atau Pola Owner?',
                            style: TextStyle(
                              color: BusinessTheme.textLight,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () =>
                              BusinessSecuritySettingsScreen.openProtected(
                            context,
                          ),
                          child: const Text(
                            'Atur Kunci',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
          // Period & Explicit Calendar Date Filter Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ..._periods.map((p) {
                  final active = _selectedPeriod == p;
                  final label = p == 'Tanggal' && _specificDate != null
                      ? DateFormat('dd MMM yy').format(_specificDate!)
                      : p;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('finance_period_$p'),
                      avatar: p == 'Tanggal'
                          ? Icon(
                              Icons.calendar_today_rounded,
                              size: 13.5,
                              color: active
                                  ? Colors.white
                                  : BusinessTheme.espressoPrimary,
                            )
                          : null,
                      label: Text(
                        label,
                        style: TextStyle(
                          color: active ? Colors.white : BusinessTheme.textSecondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      selected: active,
                      selectedColor: BusinessTheme.espressoPrimary,
                      backgroundColor: BusinessTheme.cardBg,
                      onSelected: (_) {
                        if (p == 'Tanggal') {
                          _pickSpecificDate();
                        } else {
                          setState(() => _selectedPeriod = p);
                        }
                      },
                    ),
                  );
                }),
              ],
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
                          _activePeriodBadgeLabel(),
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

          // Card-Based Arus Kas Metode Pembayaran
          LayoutBuilder(
            builder: (context, constraints) {
              final totalFlow = cashTotal + qrisTotal + cardTotal;
              final cards = [
                _PaymentChannelCard(
                  icon: CupertinoIcons.qrcode,
                  title: 'QRIS / E-Wallet',
                  amountStr: nf.format(qrisTotal),
                  ratio: qrisTotal / maxFlow,
                  sharePct: totalFlow > 0 ? (qrisTotal / totalFlow * 100) : 0,
                  accent: BusinessTheme.statusInfo,
                ),
                _PaymentChannelCard(
                  icon: CupertinoIcons.money_dollar_circle_fill,
                  title: 'Tunai (Cash)',
                  amountStr: nf.format(cashTotal),
                  ratio: cashTotal / maxFlow,
                  sharePct: totalFlow > 0 ? (cashTotal / totalFlow * 100) : 0,
                  accent: BusinessTheme.statusSuccess,
                ),
                _PaymentChannelCard(
                  icon: CupertinoIcons.creditcard_fill,
                  title: 'Kartu Debit / EDC',
                  amountStr: nf.format(cardTotal),
                  ratio: cardTotal / maxFlow,
                  sharePct: totalFlow > 0 ? (cardTotal / totalFlow * 100) : 0,
                  accent: BusinessTheme.goldAccent,
                ),
              ];
              final isWide = constraints.maxWidth >= 660;
              if (isWide) {
                return Row(
                  children: [
                    for (int i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(child: cards[i]),
                    ],
                  ],
                );
              }
              return Column(
                children: [
                  for (int i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    cards[i],
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // Header Buku Kas + Filter Pemasukan / Pengeluaran
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 600;
              final headerTitle = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Buku Kas & Jurnal Transaksi',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: BusinessTheme.textLight,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    '${periodEntries.length} catatan transaksi sesuai tanggal dipilih',
                    style: const TextStyle(
                      color: BusinessTheme.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              );
              final typePills = Wrap(
                spacing: 6,
                children: ['Semua', 'Pemasukan', 'Pengeluaran'].map((t) {
                  final active = _typeFilter == t;
                  return ChoiceChip(
                    label: Text(
                      t,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : BusinessTheme.textSecondary,
                      ),
                    ),
                    selected: active,
                    selectedColor: BusinessTheme.espressoPrimary,
                    backgroundColor: BusinessTheme.cardBg,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _typeFilter = t),
                  );
                }).toList(),
              );
              if (isWide) {
                return Row(
                  children: [
                    Expanded(child: headerTitle),
                    typePills,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  headerTitle,
                  const SizedBox(height: 8),
                  typePills,
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          if (periodEntries.isEmpty)
            Container(
              key: const Key('finance_ledger_empty_card'),
              padding: const EdgeInsets.all(22),
              decoration: BusinessTheme.cardDecoration(borderRadius: 18),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: BusinessTheme.espressoPrimary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      CupertinoIcons.doc_text_search,
                      color: BusinessTheme.espressoPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Belum ada transaksi pada periode "${_activePeriodBadgeLabel()}". Transaksi POS Kasir dan pengeluaran OpEx pada tanggal terkait akan muncul sebagai kartu di sini.',
                      style: const TextStyle(
                        color: BusinessTheme.textMuted,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final cols = w >= 1020 ? 3 : (w >= 640 ? 2 : 1);
                return GridView.builder(
                  key: const Key('finance_ledger_grid'),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    mainAxisExtent: 146,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: periodEntries.length > 30 ? 30 : periodEntries.length,
                  itemBuilder: (_, idx) {
                    final entry = periodEntries[idx];
                    return _FinanceEntryCard(
                      entry: entry,
                      nf: nf,
                      onDelete: !entry.isIncome
                          ? () => _confirmDeleteFinanceEntry(entry)
                          : null,
                    );
                  },
                );
              },
            ),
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

class _PaymentChannelCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String amountStr;
  final double ratio;
  final double sharePct;
  final Color accent;

  const _PaymentChannelCard({
    required this.icon,
    required this.title,
    required this.amountStr,
    required this.ratio,
    required this.sharePct,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BusinessTheme.cardDecoration(borderRadius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 17),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: BusinessTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${sharePct.toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            amountStr,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: BusinessTheme.textLight,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: BusinessTheme.bgSurface,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _FinanceEntryCard extends StatelessWidget {
  final BusinessFinanceEntry entry;
  final NumberFormat nf;
  final VoidCallback? onDelete;

  const _FinanceEntryCard({
    required this.entry,
    required this.nf,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final accent =
        entry.isIncome ? BusinessTheme.statusSuccess : BusinessTheme.statusDanger;
    final dateStr = DateFormat('dd MMM yyyy • HH:mm').format(entry.timestamp.toLocal());

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BusinessTheme.cardDecoration(borderRadius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      entry.isIncome
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      color: accent,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      entry.isIncome ? 'Pemasukan' : 'Pengeluaran',
                      style: TextStyle(
                        color: accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                dateStr,
                style: const TextStyle(
                  color: BusinessTheme.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            entry.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: BusinessTheme.textLight,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${entry.isIncome ? '+' : '-'}${nf.format(entry.amountRp)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _MiniMetaChip(text: entry.paymentMethod),
                    _MiniMetaChip(text: entry.category),
                    if (entry.cupsCount > 0)
                      _MiniMetaChip(text: '${entry.cupsCount} cup'),
                  ],
                ),
              ),
              if (onDelete != null)
                InkWell(
                  onTap: onDelete,
                  borderRadius: BorderRadius.circular(8),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      CupertinoIcons.trash,
                      size: 14,
                      color: BusinessTheme.textMuted,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniMetaChip extends StatelessWidget {
  final String text;
  const _MiniMetaChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: BusinessTheme.bgSurface,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: BusinessTheme.textSecondary,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
