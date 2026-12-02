import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../models/business_pos_models.dart';
import '../../../services/auth_service.dart';
import '../../../services/business_pos_api_service.dart';
import '../../../theme/business_theme.dart';
import '../../waiter_call/presentation/controllers/waiter_call_controller.dart';
import '../models/business_enterprise_models.dart';
import '../models/business_stock_models.dart';
import '../providers/business_enterprise_provider.dart';
import '../services/business_stock_service.dart';
import '../widgets/business_enterprise_feature_card.dart';
import '../widgets/business_home_card_settings_sheet.dart';
import '../widgets/business_svg_icons.dart';
import 'shift_summary_screen.dart';

class BusinessDashboardHomeScreen extends ConsumerStatefulWidget {
  final void Function(int tabIndex)? onNavigateToTab;
  final VoidCallback? onSwitchToPersonal;

  const BusinessDashboardHomeScreen({
    super.key,
    this.onNavigateToTab,
    this.onSwitchToPersonal,
  });

  @override
  ConsumerState<BusinessDashboardHomeScreen> createState() =>
      _BusinessDashboardHomeScreenState();
}

class _BusinessDashboardHomeScreenState
    extends ConsumerState<BusinessDashboardHomeScreen> {
  BusinessStoreConfig _config = BusinessStoreConfig.defaultBarConfig();
  List<StockItem> _stockItems = [];
  int _menuCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    AuthService.changeNotifier.addListener(_onAuthChanged);
    BusinessPosApiService.storeConfigChangeNotifier.addListener(_onAuthChanged);
    BusinessPosApiService.menuChangeNotifier.addListener(_onAuthChanged);
    _loadDashboardData();
  }

  @override
  void dispose() {
    AuthService.changeNotifier.removeListener(_onAuthChanged);
    BusinessPosApiService.storeConfigChangeNotifier.removeListener(_onAuthChanged);
    BusinessPosApiService.menuChangeNotifier.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) {
      _loadDashboardData();
    }
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    final conf = await BusinessPosApiService.fetchStoreConfig();
    final stock = await BusinessStockService.loadStockItems();
    final menus = await BusinessPosApiService.fetchMenuList();

    if (mounted) {
      setState(() {
        if (conf != null) _config = conf;
        _stockItems = stock;
        _menuCount = menus.length;
        _isLoading = false;
      });
    }
  }

  String _formatRp(int amount) {
    final s = NumberFormat('#,###', 'id_ID').format(amount);
    return 'Rp $s';
  }

  String _formatCompactK(int amount) {
    if (amount >= 1000000) {
      return 'Rp ${(amount / 1000000).toStringAsFixed(2)}jt';
    }
    return 'Rp ${(amount / 1000).toStringAsFixed(1)}k';
  }

  void _openShiftSummaryModal(BusinessEnterpriseState ent) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShiftSummaryScreen(
          totalSales: ent.totalSalesRp,
          totalOrders: ent.totalOrdersCount,
          cashTotal: ent.cashTotalRp,
          qrisTotal: ent.qrisTotalRp,
          cardTotal: ent.cardTotalRp,
          discountTotal: ent.discountTotalRp,
          onResetShift: () =>
              ref.read(businessEnterpriseProvider.notifier).resetShiftCounters(),
        ),
      ),
    );
  }

  void _showEditStoreDialog() {
    final nameController = TextEditingController(text: _config.storeName);
    final taglineController = TextEditingController(text: _config.storeTagline);
    String selectedLogo = _config.logoIconType;

    final logoOptions = [
      {'type': 'flame_bean', 'label': 'Roast Flame & Bean'},
      {'type': 'royal_portafilter', 'label': 'Royal Portafilter'},
      {'type': 'v60_dripper', 'label': 'V60 Origami Cone'},
      {'type': 'botanical_leaf', 'label': 'Arabica Branch'},
      {'type': 'geometric_cup', 'label': 'Modern Hexagon'},
      {'type': 'steaming_pitcher', 'label': 'Latte Pitcher'},
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: BusinessTheme.modalBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: BusinessTheme.goldAccent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  CupertinoIcons.pencil_circle_fill,
                  color: BusinessTheme.goldAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ubah Identitas Kafe / Resto',
                      style: TextStyle(
                        color: BusinessTheme.textLight,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Ubah nama dan pilih logo emblem unik kafe Anda',
                      style: TextStyle(
                        color: BusinessTheme.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NAMA KAFE / RESTO',
                  style: TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: nameController,
                  style: const TextStyle(
                    color: BusinessTheme.textLight,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Contoh: Kopi Kenangan Bar, Specialty Brew...',
                    hintStyle: const TextStyle(
                      color: BusinessTheme.textMutedDark,
                      fontSize: 13,
                    ),
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(
                      CupertinoIcons.building_2_fill,
                      color: BusinessTheme.goldAccent,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'DESKRIPSI / SLOGAN KAFE',
                  style: TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: taglineController,
                  style: const TextStyle(
                    color: BusinessTheme.textLight,
                    fontSize: 13,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Contoh: Specialty Coffee Bar & Artisan Bakery',
                    hintStyle: const TextStyle(
                      color: BusinessTheme.textMutedDark,
                      fontSize: 12,
                    ),
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(
                      CupertinoIcons.tag_fill,
                      color: BusinessTheme.goldAccent,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'PILIH LOGO EMBLEM SPESIAL KAFE',
                  style: TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: logoOptions.map((opt) {
                    final type = opt['type']!;
                    final isSelected = selectedLogo == type;
                    return InkWell(
                      onTap: () => setDialogState(() => selectedLogo = type),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? BusinessTheme.goldAccent.withValues(alpha: 0.14)
                              : BusinessTheme.bgDark,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? BusinessTheme.goldAccent
                                : BusinessTheme.borderSubtle,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            BusinessSvgIcon.cafeEmblem(logoType: type, size: 28),
                            const SizedBox(width: 8),
                            Text(
                              opt['label']!,
                              style: TextStyle(
                                color: isSelected
                                    ? BusinessTheme.espressoPrimary
                                    : BusinessTheme.textSecondary,
                                fontSize: 11,
                                fontWeight:
                                    isSelected ? FontWeight.bold : FontWeight.w500,
                              ),
                            ),
                          ],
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
              child: const Text(
                'Batal',
                style: TextStyle(color: BusinessTheme.textMuted),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final newName = nameController.text.trim();
                final newTagline = taglineController.text.trim();
                if (newName.isNotEmpty) {
                  Navigator.pop(ctx);
                  final updated = await BusinessPosApiService.updateStoreConfig({
                    'store_name': newName,
                    'store_tagline':
                        newTagline.isNotEmpty ? newTagline : _config.storeTagline,
                    'logo_icon_type': selectedLogo,
                  });
                  if (mounted && updated != null) {
                    setState(() => _config = updated);
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: BusinessTheme.espressoPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
              ),
              child: const Text(
                'Simpan Perubahan',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entState = ref.watch(businessEnterpriseProvider);
    final waiterCalls = ref.watch(
      waiterCallControllerProvider.select((s) => s.activeCalls.length),
    );
    final waiterShiftOnline = ref.watch(
      waiterCallControllerProvider.select((s) => s.isShiftOnline),
    );
    final lowStockCount = BusinessStockService.getLowStockAlertCount(_stockItems);
    final brewCapacity = BusinessStockService.calculateTotalBrewCapacity(_stockItems);
    final screenW = MediaQuery.of(context).size.width;
    final isWide = screenW >= 750;

    return Scaffold(
      backgroundColor: BusinessTheme.bgDark,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: BusinessTheme.goldAccent),
            )
          : SafeArea(
              child: RefreshIndicator(
                color: BusinessTheme.goldAccent,
                backgroundColor: BusinessTheme.cardBg,
                onRefresh: _loadDashboardData,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                  children: [
                    _buildHeader(isWide: isWide),
                    const SizedBox(height: 10),
                    if (lowStockCount > 0) ...[
                      _buildLowStockWarning(lowStockCount),
                      const SizedBox(height: 10),
                    ],
                    if (entState.settings.showKpiStrip) ...[
                      _buildUnifiedKpiRow(entState, isWide: isWide),
                      const SizedBox(height: 14),
                    ],
                    _buildFeatureSectionHeader(entState),
                    const SizedBox(height: 10),
                    _buildLargeFeatureCardsGrid(
                      entState: entState,
                      lowStockCount: lowStockCount,
                      brewCapacity: brewCapacity,
                      waiterCalls: waiterCalls,
                      waiterShiftOnline: waiterShiftOnline,
                      screenW: screenW,
                    ),
                    if (entState.settings.showOperationalInsights) ...[
                      const SizedBox(height: 16),
                      _buildInsightsSection(
                        entState: entState,
                        brewCapacity: brewCapacity,
                        isWide: isWide,
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeader({required bool isWide}) {
    return Row(
      children: [
        InkWell(
          onTap: _showEditStoreDialog,
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              BusinessSvgIcon.cafeEmblem(
                logoType: _config.logoIconType,
                size: 44,
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: BusinessTheme.espressoPrimary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.pencil,
                    size: 9,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: _showEditStoreDialog,
            borderRadius: BorderRadius.circular(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _config.storeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: BusinessTheme.textLight,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      CupertinoIcons.pencil,
                      color: BusinessTheme.textMutedDark,
                      size: 13,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: BusinessTheme.goldAccent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: BusinessTheme.goldAccent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Text(
                        'BUSINESS PRO',
                        style: TextStyle(
                          color: BusinessTheme.goldAccent,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    Text(
                      _config.storeTagline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: BusinessTheme.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (isWide) ...[
          OutlinedButton.icon(
            key: const Key('biz_home_header_customize_btn'),
            style: OutlinedButton.styleFrom(
              foregroundColor: BusinessTheme.espressoPrimary,
              backgroundColor: BusinessTheme.cardBg,
              side: const BorderSide(color: BusinessTheme.borderHighlighted),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onPressed: () => showBusinessHomeCardSettingsSheet(context),
            icon: const Icon(Icons.tune_rounded, size: 15),
            label: const Text(
              'Atur Kartu',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 8),
        ],
        InkWell(
          onTap: widget.onSwitchToPersonal,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: BusinessTheme.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: BusinessTheme.goldAccent.withValues(alpha: 0.45),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.person_crop_circle,
                  color: BusinessTheme.goldAccent,
                  size: 15,
                ),
                SizedBox(width: 5),
                Text(
                  'Mode Personal',
                  style: TextStyle(
                    color: BusinessTheme.espressoPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLowStockWarning(int count) {
    return InkWell(
      onTap: () => widget.onNavigateToTab?.call(3),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: BusinessTheme.statusWarning.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              CupertinoIcons.exclamationmark_triangle_fill,
              color: BusinessTheme.statusWarning,
              size: 17,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$count Bahan Baku Menipis — Tap untuk cek Stock Opname',
                style: const TextStyle(
                  color: BusinessTheme.textLight,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(
              CupertinoIcons.chevron_right,
              color: BusinessTheme.statusWarning,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnifiedKpiRow(
    BusinessEnterpriseState ent, {
    required bool isWide,
  }) {
    final targetPct = (ent.targetProgress * 100).round();
    final cards = [
      _KpiCardData(
        title: 'OMSET HARI INI',
        value: _formatRp(ent.totalSalesRp),
        sub: '${ent.totalOrdersCount} transaksi kasir lunas',
        badge: 'Target $targetPct%',
        accent: BusinessTheme.goldAccent,
        icon: Icons.payments_rounded,
      ),
      _KpiCardData(
        title: 'Transaksi',
        value: '${ent.totalOrdersCount} Order',
        sub: 'Margin ${ent.netMarginPercent.toStringAsFixed(0)}%',
        badge: 'Lunas',
        accent: BusinessTheme.statusInfo,
        icon: CupertinoIcons.doc_checkmark_fill,
      ),
      _KpiCardData(
        title: 'Cup Kopi',
        value: '${ent.totalCupsSold} Cup',
        sub: 'Terjual hari ini',
        badge: 'Live',
        accent: const Color(0xFF0F766E),
        icon: CupertinoIcons.flame_fill,
      ),
      _KpiCardData(
        title: 'Rata-rata',
        value: _formatCompactK(ent.averageTicketRp),
        sub: 'Per pelanggan',
        badge: 'Laba ${_formatCompactK(ent.netProfitRp)}',
        accent: BusinessTheme.statusSuccess,
        icon: Icons.trending_up_rounded,
      ),
    ];

    if (isWide) {
      return Row(
        children: List.generate(cards.length, (i) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == cards.length - 1 ? 0 : 10),
              child: _buildSingleKpiCard(cards[i]),
            ),
          );
        }),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 110,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: cards.length,
      itemBuilder: (_, i) => _buildSingleKpiCard(cards[i]),
    );
  }

  Widget _buildSingleKpiCard(_KpiCardData d) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BusinessTheme.cardDecoration(borderRadius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4.5),
                decoration: BoxDecoration(
                  color: d.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(d.icon, size: 13, color: d.accent),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  d.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: BusinessTheme.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              d.value,
              style: const TextStyle(
                color: BusinessTheme.textLight,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  d.sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: BusinessTheme.textMuted,
                    fontSize: 9.8,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: d.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      d.badge,
                      maxLines: 1,
                      style: TextStyle(
                        color: d.accent,
                        fontSize: 8.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureSectionHeader(BusinessEnterpriseState ent) {
    final visibleCount = ent.orderedVisibleCards.length;
    final presetLabel = switch (ent.settings.gridPreset) {
      BusinessGridPreset.compact5x2 => 'Grid 5×2',
      BusinessGridPreset.balanced4x3 => 'Grid 4×3',
      BusinessGridPreset.spacious3x4 => 'Grid 3×4',
    };

    final actionButtons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: BusinessTheme.bgSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: BusinessTheme.borderSubtle),
          ),
          child: Text(
            '$presetLabel · $visibleCount Modul',
            style: const TextStyle(
              color: BusinessTheme.textSecondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 6),
        TextButton.icon(
          key: const Key('biz_home_rekap_shift_btn'),
          style: TextButton.styleFrom(
            foregroundColor: BusinessTheme.espressoPrimary,
            backgroundColor: BusinessTheme.cardBg,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
              side: const BorderSide(color: BusinessTheme.borderSubtle),
            ),
          ),
          onPressed: () => _openShiftSummaryModal(ent),
          icon: const Icon(CupertinoIcons.doc_text, size: 13.5),
          label: const Text(
            'Rekap Shift',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 6),
        TextButton.icon(
          key: const Key('biz_home_customize_cards_btn'),
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: BusinessTheme.espressoPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          onPressed: () => showBusinessHomeCardSettingsSheet(context),
          icon: const Icon(Icons.tune_rounded, size: 13.5),
          label: const Text(
            'Atur Home',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 600;
        const titleBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Menu Operasional & Kendali Bisnis',
              style: TextStyle(
                color: BusinessTheme.textLight,
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.2,
              ),
            ),
            Text(
              'Pilih modul kerja atau ketuk ikon pengatur untuk kustomisasi tampilan Home',
              style: TextStyle(
                color: BusinessTheme.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        );
        if (narrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleBlock,
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: actionButtons,
              ),
            ],
          );
        }
        return Row(
          children: [
            const Expanded(child: titleBlock),
            const SizedBox(width: 8),
            actionButtons,
          ],
        );
      },
    );
  }

  Widget _buildLargeFeatureCardsGrid({
    required BusinessEnterpriseState entState,
    required int lowStockCount,
    required int brewCapacity,
    required int waiterCalls,
    required bool waiterShiftOnline,
    required double screenW,
  }) {
    final visibleCards = entState.orderedVisibleCards;
    final preset = entState.settings.gridPreset;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final int cols;
        final double extent;
        switch (preset) {
          case BusinessGridPreset.compact5x2:
            if (w >= 920) {
              cols = 5;
              extent = 152;
            } else if (w >= 680) {
              cols = 4;
              extent = 158;
            } else if (w >= 540) {
              cols = 3;
              extent = 158;
            } else {
              cols = 2;
              extent = 162;
            }
          case BusinessGridPreset.balanced4x3:
            if (w >= 760) {
              cols = 4;
              extent = 164;
            } else if (w >= 560) {
              cols = 3;
              extent = 166;
            } else {
              cols = 2;
              extent = 168;
            }
          case BusinessGridPreset.spacious3x4:
            if (w >= 860) {
              cols = 3;
              extent = 176;
            } else if (w >= 560) {
              cols = 2;
              extent = 178;
            } else {
              cols = 1;
              extent = 164;
            }
        }

        return GridView.builder(
          key: Key('biz_home_cards_grid_${cols}col'),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisExtent: extent,
            crossAxisSpacing: 11,
            mainAxisSpacing: 11,
          ),
          itemCount: visibleCards.length,
          itemBuilder: (_, idx) {
            return _buildFeatureCardForPref(
              pref: visibleCards[idx],
              ent: entState,
              lowStockCount: lowStockCount,
              brewCapacity: brewCapacity,
              waiterCalls: waiterCalls,
              waiterShiftOnline: waiterShiftOnline,
            );
          },
        );
      },
    );
  }

  Widget _buildFeatureCardForPref({
    required BusinessHomeCardPref pref,
    required BusinessEnterpriseState ent,
    required int lowStockCount,
    required int brewCapacity,
    required int waiterCalls,
    required bool waiterShiftOnline,
  }) {
    final meta = BusinessModuleMeta.byId(pref.id);
    final accent = BusinessTheme.featureAccentPalette[
        pref.accentIndex % BusinessTheme.featureAccentPalette.length];
    final subtitle = pref.customSubtitle.trim().isNotEmpty
        ? pref.customSubtitle.trim()
        : meta.defaultSubtitle;

    String statusBadge = 'Siap';
    Color statusColor = BusinessTheme.statusSuccess;
    String m1Label = 'Status';
    String m1Val = 'Siap';
    String m2Label = 'Mode';
    String m2Val = 'Enterprise';
    String actionLabel = 'Buka ${meta.title}';

    switch (pref.id) {
      case 'pos_kasir':
        statusBadge = ent.parkedOrders.isNotEmpty
            ? '${ent.parkedOrders.length} Hold'
            : 'Siap';
        statusColor = BusinessTheme.statusSuccess;
        m1Label = 'Menu';
        m1Val = '$_menuCount Item';
        m2Label = 'Pajak';
        m2Val = '${ent.settings.taxPercent.toStringAsFixed(0)}%';
        actionLabel = 'Buka Kasir';
        break;
      case 'live_brew':
        statusBadge = ent.totalCupsSold > 0 ? 'Live' : 'Standby';
        statusColor = const Color(0xFF0F766E);
        m1Label = 'Seduhan';
        m1Val = '${ent.totalCupsSold} Cup';
        m2Label = 'Barista';
        m2Val = ent.settings.activeBaristaName.split(' ').first;
        actionLabel = 'Kelola Live Brew';
        break;
      case 'waiter_call':
        statusBadge = waiterCalls > 0
            ? '$waiterCalls Call'
            : (waiterShiftOnline ? 'Online' : 'Standby');
        statusColor =
            waiterCalls > 0 ? BusinessTheme.statusDanger : BusinessTheme.statusWarning;
        m1Label = 'Antrian';
        m1Val = '$waiterCalls Aktif';
        m2Label = 'SLA';
        m2Val = '< ${ent.settings.waiterSlaSeconds} dtk';
        actionLabel = 'Panel Panggil Waiters';
        break;
      case 'radar_system':
        statusBadge = 'Radar';
        statusColor = BusinessTheme.statusInfo;
        m1Label = 'Kanal';
        m1Val = 'Cafe & Beans';
        m2Label = 'Jarak';
        m2Val = '1–10 km';
        actionLabel = 'Atur Radar Kedai';
        break;
      case 'finance_report':
        statusBadge = ent.totalSalesRp > 0
            ? '${ent.netMarginPercent.toStringAsFixed(0)}% Margin'
            : 'P&L + Jam';
        statusColor = BusinessTheme.statusSuccess;
        m1Label = 'Laba';
        m1Val = _formatCompactK(ent.netProfitRp);
        m2Label = 'OpEx';
        m2Val = _formatCompactK(ent.totalExpensesRp);
        actionLabel = 'Laporan & Jam Sibuk';
        break;
      case 'stock_opname':
        statusBadge = _stockItems.isEmpty
            ? 'Kosong'
            : (lowStockCount > 0 ? '$lowStockCount Low' : 'Aman');
        statusColor = _stockItems.isEmpty
            ? BusinessTheme.textMuted
            : (lowStockCount > 0
                ? BusinessTheme.statusWarning
                : BusinessTheme.statusSuccess);
        m1Label = 'Kapasitas';
        m1Val = '~$brewCapacity Cup';
        m2Label = 'Bahan';
        m2Val = '${_stockItems.length} Item';
        actionLabel = 'Cek Stock Opname';
        break;
      case 'display_kiosk':
        statusBadge = 'OLED';
        statusColor = accent;
        m1Label = 'Grid';
        m1Val = '${_config.aodGridColumns}×${_config.aodGridRows}';
        m2Label = 'Shift';
        m2Val = _config.pixelShiftEnabled ? 'Aktif' : 'Mati';
        actionLabel = 'Luncurkan Kiosk';
        break;
      case 'table_qr_suite':
        statusBadge = '3-in-1';
        statusColor = const Color(0xFF0F766E);
        m1Label = 'QR';
        m1Val = 'Brew·Waiter·Review';
        m2Label = 'Export';
        m2Val = 'PDF Siap';
        actionLabel = 'Cetak QR Meja';
        break;
      case 'seller_hub':
        statusBadge = 'Toko';
        statusColor = accent;
        m1Label = 'Katalog';
        m1Val = 'Biji & Produk';
        m2Label = 'Order';
        m2Val = 'Online';
        actionLabel = 'Kelola Seller Hub';
        break;
      case 'settings_staff':
        statusBadge = '${ent.settings.baristaRoster.length} Staff';
        statusColor = BusinessTheme.textSecondary;
        m1Label = 'Modal Laci';
        m1Val = _formatCompactK(ent.settings.openingCashRp);
        m2Label = 'Printer';
        m2Val = '58mm';
        actionLabel = 'Pengaturan';
        break;
    }

    return BusinessEnterpriseFeatureCard(
      cardId: pref.id,
      title: meta.title,
      subtitle: subtitle,
      icon: meta.icon,
      accentColor: accent,
      statusBadge: statusBadge,
      statusColor: statusColor,
      metric1Label: m1Label,
      metric1Value: m1Val,
      metric2Label: m2Label,
      metric2Value: m2Val,
      actionLabel: actionLabel,
      isPinned: pref.isPinned,
      cardStyle: ent.settings.cardStyle,
      iconStyle: ent.settings.iconStyle,
      showMetric: ent.settings.showCardMetric,
      isCompact: ent.settings.gridPreset == BusinessGridPreset.compact5x2,
      onTap: () => widget.onNavigateToTab?.call(meta.targetTabIndex),
      onConfigure: () =>
          showBusinessHomeCardSettingsSheet(context, focusCardId: pref.id),
    );
  }

  Widget _buildInsightsSection({
    required BusinessEnterpriseState entState,
    required int brewCapacity,
    required bool isWide,
  }) {
    final peakCard = _buildPeakHoursCard(entState);
    final topMenuCard = _buildTopMenuCard(entState);
    final statusCard = _buildOperationalStatusCard(entState, brewCapacity);

    if (isWide) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 5, child: peakCard),
            const SizedBox(width: 12),
            Expanded(flex: 4, child: topMenuCard),
            const SizedBox(width: 12),
            Expanded(flex: 4, child: statusCard),
          ],
        ),
      );
    }

    return Column(
      children: [
        peakCard,
        const SizedBox(height: 12),
        topMenuCard,
        const SizedBox(height: 12),
        statusCard,
      ],
    );
  }

  Widget _buildPeakHoursCard(BusinessEnterpriseState ent) {
    final slots = ent.peakHoursData;
    final maxOrders = slots.fold<int>(1, (a, b) => a > b.orders ? a : b.orders);

    return Container(
      padding: const EdgeInsets.all(14),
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
                    fontSize: 10.5,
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
                  ent.totalOrdersCount == 0 ? 'Belum Ada Data' : 'Pagi & Malam',
                  style: const TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 132,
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
                            fontSize: 9,
                          ),
                        ),
                      const SizedBox(height: 3),
                      Container(
                        width: 18,
                        height: 82 * pct,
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
                      const SizedBox(height: 5),
                      Text(
                        h.hour,
                        style: TextStyle(
                          color: (h.isPeak && h.orders > 0)
                              ? BusinessTheme.textLight
                              : BusinessTheme.textMuted,
                          fontSize: 8.5,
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

  Widget _buildTopMenuCard(BusinessEnterpriseState ent) {
    final items = ent.topMenuData;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BusinessTheme.cardDecoration(borderRadius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TOP MENU TERLARIS HARI INI',
            style: TextStyle(
              color: BusinessTheme.goldAccent,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Belum ada transaksi penjualan hari ini. Catat order di POS Kasir untuk melihat peringkat menu.',
                style: TextStyle(
                  color: BusinessTheme.textMuted,
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            )
          else
            ...items.asMap().entries.map((e) {
              final idx = e.key + 1;
              final it = e.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: idx == 1
                            ? BusinessTheme.goldAccent.withValues(alpha: 0.16)
                            : BusinessTheme.bgSurface,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$idx',
                        style: TextStyle(
                          color: idx == 1
                              ? BusinessTheme.goldAccent
                              : BusinessTheme.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        it.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: BusinessTheme.textLight,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${it.cups} cup · ${_formatCompactK(it.revenueRp)}',
                      style: const TextStyle(
                        color: BusinessTheme.goldAccent,
                        fontSize: 11,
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

  Widget _buildOperationalStatusCard(
    BusinessEnterpriseState ent,
    int brewCapacity,
  ) {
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
        status: '~$brewCapacity Cup Siap',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BusinessTheme.cardDecoration(borderRadius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'STATUS OPERASIONAL BAR',
            style: TextStyle(
              color: BusinessTheme.goldAccent,
              fontSize: 10.5,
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: BusinessTheme.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: BusinessTheme.statusSuccess,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      r.status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: BusinessTheme.textLight,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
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

class _KpiCardData {
  final String title;
  final String value;
  final String sub;
  final String badge;
  final Color accent;
  final IconData icon;

  const _KpiCardData({
    required this.title,
    required this.value,
    required this.sub,
    required this.badge,
    required this.accent,
    required this.icon,
  });
}
