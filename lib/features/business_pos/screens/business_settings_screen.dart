import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/router/app_router.dart';
import '../../../models/business_pos_models.dart';
import '../../../providers/workspace_mode_provider.dart';
import '../../../services/app_update_service.dart';
import '../../../services/business_pos_api_service.dart';
import '../../../theme/business_theme.dart';
import '../../business_security/models/business_security_models.dart';
import '../../business_security/screens/business_security_settings_screen.dart';
import '../../business_security/services/business_security_service.dart';
import '../../qris_billing/domain/services/emvco_qris_converter.dart';
import '../models/business_enterprise_models.dart';
import '../providers/business_enterprise_provider.dart';
import '../services/thermal_receipt_service.dart';
import '../widgets/add_menu_item_modal.dart';
import '../widgets/business_home_card_settings_sheet.dart';
import '../widgets/business_navbar_customizer_sheet.dart';
import '../widgets/business_store_profile_dialog.dart';
import '../widgets/business_svg_icons.dart';
import '../widgets/manage_menu_modal.dart';
import '../widgets/menu_category_manager_dialog.dart';
import '../widgets/receipt_preview_modal.dart';
import 'shift_summary_screen.dart';

class BusinessSettingsScreen extends ConsumerStatefulWidget {
  final VoidCallback? onSwitchToPersonal;

  const BusinessSettingsScreen({super.key, this.onSwitchToPersonal});

  @override
  ConsumerState<BusinessSettingsScreen> createState() =>
      _BusinessSettingsScreenState();
}

class _BusinessSettingsScreenState
    extends ConsumerState<BusinessSettingsScreen> {
  BusinessStoreConfig _config = BusinessStoreConfig.defaultBarConfig();
  List<BusinessMenuItem> _menuItems = [];
  BusinessSecurityConfig _securityConfig = const BusinessSecurityConfig();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    BusinessPosApiService.storeConfigChangeNotifier.addListener(_onExternalUpdate);
    BusinessPosApiService.menuChangeNotifier.addListener(_onExternalUpdate);
    BusinessSecurityService.changeNotifier.addListener(_onSecurityUpdated);
    _loadSettings();
  }

  @override
  void dispose() {
    BusinessPosApiService.storeConfigChangeNotifier.removeListener(_onExternalUpdate);
    BusinessPosApiService.menuChangeNotifier.removeListener(_onExternalUpdate);
    BusinessSecurityService.changeNotifier.removeListener(_onSecurityUpdated);
    super.dispose();
  }

  void _onExternalUpdate() {
    _loadSettings(silent: true);
  }

  Future<void> _onSecurityUpdated() async {
    final sec = await BusinessSecurityService.loadConfig();
    if (mounted) setState(() => _securityConfig = sec);
  }

  Future<void> _loadSettings({bool silent = false}) async {
    if (!silent) {
      setState(() => _isLoading = true);
    }
    final conf = await BusinessPosApiService.fetchStoreConfig();
    final items = await BusinessPosApiService.fetchMenuList();
    final sec = await BusinessSecurityService.loadConfig();
    if (mounted) {
      setState(() {
        if (conf != null) _config = conf;
        _menuItems = items;
        _securityConfig = sec;
        _isLoading = false;
      });
    }
  }

  void _printTestReceipt() {
    final ent = ref.read(businessEnterpriseProvider).settings;
    final sampleItem = _menuItems.isNotEmpty
        ? _menuItems.first
        : const BusinessMenuItem(
            id: 'test',
            storeId: 'default',
            name: 'Cappuccino Artisan',
            description: '',
            category: 'Milk Based',
            priceCents: 35000,
            assetUrl: '',
            assetFormat: 'PNG',
          );
    final qty = _menuItems.isNotEmpty ? 2 : 1;
    final subtotal = sampleItem.priceCents * qty;
    final taxNominal = (subtotal * ent.taxPercent / 100.0).round();
    final svcNominal = (subtotal * ent.serviceChargePercent / 100.0).round();
    final grandTotal = subtotal + taxNominal + svcNominal;

    final dummyReceipt = ThermalReceiptData(
      storeName: _config.storeName,
      storeLogoType: _config.logoIconType,
      storeCustomLogoUrl: _config.customLogoUrl,
      storeAddress: ent.storeAddress.trim().isNotEmpty
          ? ent.storeAddress.trim()
          : _config.storeTagline,
      cashierName: ent.activeBaristaName,
      shiftName: ent.activeShiftName,
      customerName: 'Pelanggan Meja Bar #01',
      orderNumber: '#TEST-01',
      orderTime: DateTime.now(),
      items: [
        PosCartItem(menuItem: sampleItem, quantity: qty),
      ],
      subtotal: subtotal,
      discount: 0,
      tax: taxNominal,
      serviceCharge: svcNominal,
      taxPercent: ent.taxPercent,
      servicePercent: ent.serviceChargePercent,
      grandTotal: grandTotal,
      paymentMethod: 'QRIS',
      footerNote: ent.receiptFooter,
    );

    ReceiptPreviewModal.show(
      context,
      data: dummyReceipt,
      onNewTransaction: () {},
    );
  }

  void _openManageMenu() {
    ManageMenuModal.show(context, menuItems: _menuItems, onMenuChanged: _loadSettings);
  }

  void _openAddMenu() {
    AddMenuItemModal.show(context, onMenuAdded: _loadSettings);
  }

  void _openShiftSummary() {
    final ent = ref.read(businessEnterpriseProvider);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BusinessTheme.bgDark,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: BusinessTheme.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Row(
          children: [
            Icon(CupertinoIcons.gear_alt_fill, color: BusinessTheme.goldAccent, size: 20),
            SizedBox(width: 8),
            Text(
              'Pengaturan Bisnis',
              style: TextStyle(
                color: BusinessTheme.textLight,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: BusinessTheme.goldAccent),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Outlet, Foto Toko & Struk
                  _buildStoreProfileCard(),
                  const SizedBox(height: 18),

                  // 2. Pengaturan QRIS Kafe (Statis -> Dinamis Otomatis)
                  _buildCafeQrisSettingsCard(),
                  const SizedBox(height: 18),

                  // 3. Kontrol Enterprise Kedai, Shift & Barista
                  _buildEnterpriseControlsCard(),
                  const SizedBox(height: 18),

                  // 4. Perangkat, Katalog, Audit Shift & OTA (Card Tombol Grid)
                  _buildOperationsAndSystemCard(),
                  const SizedBox(height: 36),
                ],
              ),
            ),
    );
  }

  Widget _buildResponsiveActionGrid(List<Widget> cards, {int maxDesktopCols = 3}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = w >= 960 ? maxDesktopCols : (w >= 540 ? 2 : 1);
        const spacing = 10.0;
        final cardWidth = (w - (spacing * (cols - 1))) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((c) => SizedBox(width: cardWidth, child: c))
              .toList(),
        );
      },
    );
  }

  Widget _buildEnterpriseControlsCard() {
    final ent = ref.watch(businessEnterpriseProvider);
    final notifier = ref.read(businessEnterpriseProvider.notifier);
    final nf = ThermalReceiptService.formatCurrency;

    final controlCards = <Widget>[
      _SettingsActionCardButton(
        icon: Icons.flag_rounded,
        accent: BusinessTheme.statusSuccess,
        title: 'Target Omset Harian',
        subtitle: nf(ent.settings.dailyTargetRp),
        badgeText: 'Ubah',
        onTap: () => _showEditAmountDialog(
          title: 'Ubah Target Omset Harian',
          label: 'Target Omset Harian (Rp)',
          initialValue: ent.settings.dailyTargetRp,
          onSave: (val) => notifier.updateSettings(
            ent.settings.copyWith(dailyTargetRp: val),
          ),
        ),
      ),
      _SettingsActionCardButton(
        icon: Icons.account_balance_wallet_outlined,
        accent: BusinessTheme.espressoPrimary,
        title: 'Modal Laci Awal',
        subtitle: nf(ent.settings.openingCashRp),
        badgeText: 'Atur',
        onTap: () => _showEditAmountDialog(
          title: 'Ubah Modal Laci Awal',
          label: 'Nominal Petty Cash Awal Shift (Rp)',
          initialValue: ent.settings.openingCashRp,
          onSave: (val) => notifier.updateSettings(
            ent.settings.copyWith(openingCashRp: val),
          ),
        ),
      ),
      _SettingsActionCardButton(
        icon: CupertinoIcons.percent,
        accent: BusinessTheme.goldAccent,
        title: 'Pajak PB1 & Service',
        subtitle:
            'PB1 ${_formatPct(ent.settings.taxPercent)}% • Service ${_formatPct(ent.settings.serviceChargePercent)}%',
        badgeText: 'Edit %',
        onTap: _showEditTaxServiceDialog,
      ),
      _SettingsActionCardButton(
        icon: Icons.tune_rounded,
        accent: BusinessTheme.statusInfo,
        title: 'Tampilan Kartu Home',
        subtitle: 'Susunan, pin & visibilitas modul',
        badgeText: 'Atur',
        onTap: () => showBusinessHomeCardSettingsSheet(context),
      ),
    ];

    return Container(
      decoration: BusinessTheme.cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'KONTROL ENTERPRISE KEDAI & SHIFT',
            style: TextStyle(
              color: BusinessTheme.goldAccent,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          _buildResponsiveActionGrid(controlCards, maxDesktopCols: 2),
          const Divider(height: 24, color: BusinessTheme.borderSubtle),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Shift Operasional Aktif',
                  style: TextStyle(
                    color: BusinessTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _showAddShiftDialog,
                icon: const Icon(CupertinoIcons.plus_circle_fill, size: 14),
                label: const Text(
                  'Tambah Shift',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: BusinessTheme.espressoPrimary,
                  backgroundColor: BusinessTheme.bgDark,
                  side: const BorderSide(color: BusinessTheme.borderHighlighted),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: ent.settings.shiftOptions.map((shift) {
              final active = ent.settings.activeShiftName == shift;
              return ChoiceChip(
                label: Text(
                  shift,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : BusinessTheme.textSecondary,
                  ),
                ),
                selected: active,
                selectedColor: BusinessTheme.espressoPrimary,
                backgroundColor: BusinessTheme.bgDark,
                onSelected: (_) => notifier.updateSettings(
                  ent.settings.copyWith(activeShiftName: shift),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Barista Bertugas Saat Ini',
                  style: TextStyle(
                    color: BusinessTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _showAddBaristaDialog,
                icon: const Icon(CupertinoIcons.person_badge_plus_fill, size: 14),
                label: const Text(
                  'Tambah Barista',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: BusinessTheme.espressoPrimary,
                  backgroundColor: BusinessTheme.bgDark,
                  side: const BorderSide(color: BusinessTheme.borderHighlighted),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: ent.settings.baristaRoster.map((name) {
              final active = ent.settings.activeBaristaName == name;
              final canDelete = ent.settings.baristaRoster.length > 1;
              return InputChip(
                label: Text(
                  name,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : BusinessTheme.textSecondary,
                  ),
                ),
                selected: active,
                selectedColor: BusinessTheme.espressoPrimary,
                backgroundColor: BusinessTheme.bgDark,
                checkmarkColor: Colors.white,
                onSelected: (_) => notifier.updateSettings(
                  ent.settings.copyWith(activeBaristaName: name),
                ),
                onDeleted: canDelete
                    ? () async {
                        final verified =
                            await BusinessSecurityService.guardScope(
                          context,
                          scope: SecurityScope.deleteData,
                          actionLabel: 'Hapus Barista "$name"',
                        );
                        if (!verified) return;
                        notifier.removeBaristaFromRoster(name);
                      }
                    : null,
                deleteIconColor: active ? Colors.white70 : BusinessTheme.textMuted,
              );
            }).toList(),
          ),
          const Divider(height: 20, color: BusinessTheme.borderSubtle),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              dense: true,
              activeTrackColor: BusinessTheme.statusSuccess,
              title: const Text(
                'Auto-Deduct Stok Saat Checkout POS',
                style: TextStyle(
                  color: BusinessTheme.textLight,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: const Text(
                'Kurangi stok biji kopi & susu otomatis setiap transaksi lunas',
                style: TextStyle(color: BusinessTheme.textMuted, fontSize: 11),
              ),
              value: ent.settings.autoDeductStock,
              onChanged: (v) => notifier.updateSettings(
                ent.settings.copyWith(autoDeductStock: v),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatPct(double pct) {
    return pct == pct.roundToDouble()
        ? pct.toStringAsFixed(0)
        : pct.toStringAsFixed(1);
  }

  void _showEditAmountDialog({
    required String title,
    required String label,
    required int initialValue,
    required Future<void> Function(int value) onSave,
  }) {
    final ctrl = TextEditingController(text: initialValue.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BusinessTheme.cardElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          title,
          style: const TextStyle(
            color: BusinessTheme.textLight,
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          style: const TextStyle(
            color: BusinessTheme.textLight,
            fontWeight: FontWeight.bold,
          ),
          decoration: InputDecoration(
            labelText: label,
            prefixText: 'Rp ',
            filled: true,
            fillColor: BusinessTheme.bgDark,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final clean = ctrl.text.replaceAll(RegExp(r'[^0-9]'), '');
              final parsed = int.tryParse(clean) ?? 0;
              Navigator.pop(ctx);
              await onSave(parsed);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.espressoPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showEditTaxServiceDialog() {
    final ent = ref.read(businessEnterpriseProvider).settings;
    final pb1Ctrl = TextEditingController(text: _formatPct(ent.taxPercent));
    final svcCtrl = TextEditingController(
      text: _formatPct(ent.serviceChargePercent),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BusinessTheme.cardElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Pajak PB1 & Service Charge',
          style: TextStyle(
            color: BusinessTheme.textLight,
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pb1Ctrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Pajak Restoran / PB1 (%)',
                suffixText: '%',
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
              controller: svcCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Service Charge (%)',
                suffixText: '%',
                filled: true,
                fillColor: BusinessTheme.bgDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final pb1 =
                  (double.tryParse(pb1Ctrl.text.replaceAll(',', '.')) ?? 0.0)
                      .clamp(0.0, 50.0);
              final svc =
                  (double.tryParse(svcCtrl.text.replaceAll(',', '.')) ?? 0.0)
                      .clamp(0.0, 50.0);
              Navigator.pop(ctx);
              await ref.read(businessEnterpriseProvider.notifier).updateSettings(
                    ent.copyWith(
                      taxPercent: pb1,
                      serviceChargePercent: svc,
                    ),
                  );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.espressoPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showAddBaristaDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BusinessTheme.cardElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Tambah Barista ke Shift',
          style: TextStyle(
            color: BusinessTheme.textLight,
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: ctrl,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Nama barista (mis. Raka, Nadia, Budi)...',
            filled: true,
            fillColor: BusinessTheme.bgDark,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              await ref
                  .read(businessEnterpriseProvider.notifier)
                  .addBaristaToRoster(name);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.espressoPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Tambahkan'),
          ),
        ],
      ),
    );
  }

  void _showAddShiftDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BusinessTheme.cardElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Tambah Nama Shift',
          style: TextStyle(
            color: BusinessTheme.textLight,
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: TextField(
          controller: ctrl,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Contoh: Weekend Full, Slow Bar Malam...',
            filled: true,
            fillColor: BusinessTheme.bgDark,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              await ref
                  .read(businessEnterpriseProvider.notifier)
                  .addCustomShift(name);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.espressoPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Tambahkan'),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreProfileCard() {
    final ent = ref.watch(businessEnterpriseProvider).settings;
    final displayAddress = ent.storeAddress.trim().isNotEmpty
        ? ent.storeAddress.trim()
        : _config.storeTagline;

    final profileCards = <Widget>[
      _SettingsActionCardButton(
        icon: CupertinoIcons.photo_camera_solid,
        accent: BusinessTheme.espressoPrimary,
        title: 'Foto & Logo Toko',
        subtitle: _config.customLogoUrl.isNotEmpty
            ? 'Foto custom PNG transparan aktif'
            : 'Atur logo, remove background & emblem',
        badgeText: 'Logo',
        onTap: _showEditStoreDialog,
      ),
      _SettingsActionCardButton(
        icon: CupertinoIcons.location_solid,
        accent: BusinessTheme.goldAccent,
        title: 'Nama & Alamat Struk',
        subtitle: displayAddress,
        badgeText: 'Edit',
        onTap: _showEditStoreDialog,
      ),
      _SettingsActionCardButton(
        icon: CupertinoIcons.doc_text_fill,
        accent: BusinessTheme.statusInfo,
        title: 'Catatan Footer Struk',
        subtitle: ent.receiptFooter,
        badgeText: 'Ubah',
        onTap: _showEditStoreDialog,
      ),
    ];

    return Container(
      decoration: BusinessTheme.cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'PROFIL OUTLET, FOTO & STRUK',
                  style: TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: BusinessTheme.goldAccent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'BUSINESS SUITE AKTIF',
                  style: TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              InkWell(
                onTap: _showEditStoreDialog,
                borderRadius: BorderRadius.circular(30),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    BusinessSvgIcon.storeLogo(config: _config, size: 54),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: BusinessTheme.espressoPrimary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          CupertinoIcons.camera_fill,
                          color: Colors.white,
                          size: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _config.storeName,
                      style: const TextStyle(
                        color: BusinessTheme.textLight,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _config.storeTagline,
                      style: const TextStyle(
                        color: BusinessTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildResponsiveActionGrid(profileCards, maxDesktopCols: 3),
        ],
      ),
    );
  }

  Widget _buildCafeQrisSettingsCard() {
    final ent = ref.watch(businessEnterpriseProvider).settings;
    final rawQris = ent.cafeStaticQris.trim();
    final isConfigured = rawQris.isNotEmpty;
    final isValidCrc = isConfigured && EmvcoQrisConverter.verifyQrisCrc16(rawQris);

    String merchantName = '-';
    String merchantCity = '';
    if (isValidCrc) {
      try {
        final tags = EmvcoQrisConverter.parseEmvcoTlv(rawQris);
        for (final (tag, val) in tags) {
          if (tag == '59' && val.trim().isNotEmpty) merchantName = val.trim();
          if (tag == '60' && val.trim().isNotEmpty) merchantCity = val.trim();
        }
      } catch (_) {}
    }

    final qrisCards = <Widget>[
      _SettingsActionCardButton(
        icon: Icons.qr_code_scanner_rounded,
        accent: BusinessTheme.espressoPrimary,
        title: isValidCrc ? 'Ubah QRIS Statis Kafe' : 'Pasang QRIS Statis Kafe',
        subtitle: isValidCrc
            ? '$merchantName${merchantCity.isNotEmpty ? ' • $merchantCity' : ''}'
            : 'Konversi QRIS statis ke QRIS dinamis otomatis',
        badgeText: isValidCrc ? 'Ganti' : 'Pasang',
        onTap: _showCafeQrisConfigDialog,
      ),
      if (isValidCrc)
        _SettingsActionCardButton(
          icon: Icons.qr_code_2_rounded,
          accent: BusinessTheme.statusSuccess,
          title: 'Uji QRIS Dinamis',
          subtitle: 'Simulasi scan QR nominal terkunci Rp 25.000',
          badgeText: 'Simulasi',
          onTap: () => _showDynamicQrisTestDialog(rawQris),
        ),
      if (isConfigured)
        _SettingsActionCardButton(
          icon: CupertinoIcons.trash,
          accent: BusinessTheme.statusDanger,
          title: 'Nonaktifkan QRIS Kafe',
          subtitle: 'Hapus konfigurasi payload QRIS statis saat ini',
          badgeText: 'Hapus',
          onTap: () async {
            await ref
                .read(businessEnterpriseProvider.notifier)
                .updateSettings(ent.copyWith(cafeStaticQris: ''));
          },
        ),
    ];

    return Container(
      decoration: BusinessTheme.cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'QRIS KAFE (STATIS → DINAMIS OTOMATIS)',
                  style: TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isValidCrc
                          ? BusinessTheme.statusSuccess
                          : BusinessTheme.textMuted)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isValidCrc
                      ? 'DINAMIS SIAP'
                      : (isConfigured ? 'CRC TIDAK VALID' : 'BELUM DIATUR'),
                  style: TextStyle(
                    color: isValidCrc
                        ? BusinessTheme.statusSuccess
                        : BusinessTheme.textMuted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Tempel string QRIS Statis milik kedai Anda. Saat kasir memilih metode bayar QRIS, Coffee Labs mengonversi QRIS Statis Anda menjadi QRIS Dinamis ber-nominal presisi + CRC-16 EMVCo secara otomatis.',
            style: TextStyle(
              color: BusinessTheme.textMuted,
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          _buildResponsiveActionGrid(qrisCards, maxDesktopCols: 3),
        ],
      ),
    );
  }

  void _showCafeQrisConfigDialog() {
    final ent = ref.read(businessEnterpriseProvider).settings;
    final ctrl = TextEditingController(text: ent.cafeStaticQris);
    String? validationError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          backgroundColor: BusinessTheme.cardElevated,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Konfigurasi QRIS Statis Kafe',
            style: TextStyle(
              color: BusinessTheme.textLight,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tempel payload string EMVCo dari QRIS Statis kafe Anda (berawalan 000201...6304XXXX).',
                  style: TextStyle(
                    color: BusinessTheme.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  minLines: 4,
                  maxLines: 6,
                  style: const TextStyle(
                    color: BusinessTheme.textLight,
                    fontFamily: 'monospace',
                    fontSize: 11.5,
                  ),
                  onChanged: (_) {
                    if (validationError != null) {
                      setDlgState(() => validationError = null);
                    }
                  },
                  decoration: InputDecoration(
                    hintText: '000201010211...6304XXXX',
                    errorText: validationError,
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () {
                      ctrl.text = EmvcoQrisConverter.defaultCoffeelabsStaticQris;
                      setDlgState(() => validationError = null);
                    },
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 15),
                    label: const Text(
                      'Isi Contoh Format QRIS Valid',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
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
              onPressed: () async {
                final candidate = ctrl.text.trim();
                if (candidate.isEmpty) {
                  Navigator.pop(ctx);
                  await ref
                      .read(businessEnterpriseProvider.notifier)
                      .updateSettings(ent.copyWith(cafeStaticQris: ''));
                  return;
                }
                if (!EmvcoQrisConverter.verifyQrisCrc16(candidate)) {
                  setDlgState(() {
                    validationError =
                        'Checksum CRC-16 EMVCo QRIS tidak valid. Periksa kembali string QRIS statis.';
                  });
                  return;
                }
                try {
                  EmvcoQrisConverter.parseEmvcoTlv(candidate);
                } catch (e) {
                  setDlgState(() => validationError = 'Format TLV tidak valid: $e');
                  return;
                }
                Navigator.pop(ctx);
                await ref
                    .read(businessEnterpriseProvider.notifier)
                    .updateSettings(ent.copyWith(cafeStaticQris: candidate));
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: BusinessTheme.espressoPrimary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Simpan & Aktifkan'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDynamicQrisTestDialog(String staticQris) {
    String dynamicPayload;
    try {
      dynamicPayload = EmvcoQrisConverter.buildDynamicQris(
        25000,
        staticQris: staticQris,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat uji QRIS Dinamis: $e')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BusinessTheme.cardElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Simulasi QRIS Dinamis (Rp 25.000)',
          style: TextStyle(
            color: BusinessTheme.textLight,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: QrImageView(
                data: dynamicPayload,
                size: 190,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Nominal terkunci otomatis menjadi Rp 25.000 (Tag 01=12, Tag 54=25000, CRC-16 valid).',
              textAlign: TextAlign.center,
              style: TextStyle(color: BusinessTheme.textSecondary, fontSize: 11.5),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.espressoPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditStoreDialog() async {
    final updated = await showBusinessStoreProfileDialog(
      context,
      ref: ref,
      currentConfig: _config,
    );
    if (mounted && updated != null) {
      setState(() => _config = updated);
    }
  }

  Widget _buildOperationsAndSystemCard() {
    final s = ref.watch(businessEnterpriseProvider).settings;
    final leftLbl = BusinessNavSlotOption.byTabIndex(
      s.navSlotLeftIndex,
      fallbackIndex: 1,
    ).label;
    final centerLbl = BusinessNavSlotOption.byTabIndex(
      s.navSlotCenterIndex,
      fallbackIndex: 2,
    ).label;
    final rightLbl = BusinessNavSlotOption.byTabIndex(
      s.navSlotRightIndex,
      fallbackIndex: 3,
    ).label;
    final opCards = <Widget>[
      _SettingsActionCardButton(
        icon: Icons.space_dashboard_rounded,
        accent: BusinessTheme.goldAccent,
        title: 'Customisasi Navbar Bawah',
        subtitle: 'Slot aktif: $leftLbl • $centerLbl • $rightLbl',
        badgeText: 'Atur',
        onTap: () => showBusinessNavbarCustomizerSheet(context),
      ),
      _SettingsActionCardButton(
        key: const Key('settings_finance_password_card'),
        icon: CupertinoIcons.lock_shield_fill,
        accent: _securityConfig.isActive
            ? BusinessTheme.statusSuccess
            : const Color(0xFF0F766E),
        title: 'Keamanan Mode, Keuangan & Hapus',
        subtitle: _securityConfig.isActive
            ? 'Aktif (${_securityConfig.method.label}) • ${_securityConfig.activeProtectedScopeCount} proteksi${s.maskHomeKpiByDefault ? ' • Omset ***' : ''}'
            : 'Atur PIN, Password atau Pola untuk Mode, Keuangan & Hapus Data',
        badgeText: _securityConfig.isActive
            ? _securityConfig.method.label
            : 'Atur',
        onTap: () => BusinessSecuritySettingsScreen.openProtected(context),
      ),
      _SettingsActionCardButton(
        key: const Key('settings_switch_personal_btn'),
        icon: CupertinoIcons.person_crop_circle_fill,
        accent: BusinessTheme.espressoPrimary,
        title: 'Kembali ke Mode Personal',
        subtitle: 'Beralih ke Mode Brewer / Home & Social Coffee pribadi',
        badgeText: 'Mode Personal',
        onTap: () async {
          if (widget.onSwitchToPersonal != null) {
            widget.onSwitchToPersonal!.call();
            return;
          }
          final verified = await BusinessSecurityService.guardScope(
            context,
            scope: SecurityScope.exitToPersonalMode,
          );
          if (!verified || !mounted) return;
          await ref
              .read(workspaceModeProvider.notifier)
              .forceSetMode(WorkspaceMode.personalBrewer);
          if (!mounted) return;
          final rootNav = Navigator.of(context, rootNavigator: true);
          if (rootNav.canPop()) {
            rootNav.pop();
            return;
          }
          GoRouter.maybeOf(context)?.go(AppRoutes.home);
        },
      ),
      _SettingsActionCardButton(
        icon: CupertinoIcons.printer_fill,
        accent: BusinessTheme.goldAccent,
        title: 'Test Print Struk 58mm',
        subtitle: 'Pratinjau & uji cetak printer thermal Bluetooth',
        badgeText: 'Test Print',
        onTap: _printTestReceipt,
      ),
      _SettingsActionCardButton(
        icon: CupertinoIcons.square_grid_2x2_fill,
        accent: BusinessTheme.espressoPrimary,
        title: 'Kelola & Urutkan Menu',
        subtitle: 'Atur urutan tampil, toggle Kasir/AOD & harga',
        badgeText: 'Kelola',
        onTap: _openManageMenu,
      ),
      _SettingsActionCardButton(
        icon: CupertinoIcons.plus_circle_fill,
        accent: BusinessTheme.statusSuccess,
        title: 'Tambah Menu Baru',
        subtitle: 'Upload aset foto transparan ke Kasir POS',
        badgeText: 'Tambah',
        onTap: _openAddMenu,
      ),
      _SettingsActionCardButton(
        icon: Icons.category_rounded,
        accent: const Color(0xFF0F766E),
        title: 'Kategori Menu Kedai',
        subtitle: 'Atur Food, Coffee, Cemilan atau buat kategori custom',
        badgeText:
            '${ref.watch(businessEnterpriseProvider).settings.availableMenuCategories.length} Aktif',
        onTap: () => showMenuCategoryManagerDialog(context),
      ),
      _SettingsActionCardButton(
        icon: CupertinoIcons.doc_text_fill,
        accent: const Color(0xFFDB2777),
        title: 'Laporan Shift Hari Ini',
        subtitle: 'Rincian omset Cash, QRIS Dinamis, EDC & diskon',
        badgeText: 'Laporan',
        onTap: _openShiftSummary,
      ),
      _SettingsActionCardButton(
        icon: CupertinoIcons.lock_shield_fill,
        accent: BusinessTheme.statusInfo,
        title: 'Keamanan PIN Kiosk Display',
        subtitle: 'PIN aktif: 1234 (tekan lama logo pada Display)',
        badgeText: 'PIN 1234',
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PIN keluar Display Kiosk: 1234 (atau 0000 saat darurat).'),
            ),
          );
        },
      ),
      _SettingsActionCardButton(
        icon: CupertinoIcons.arrow_clockwise_circle_fill,
        accent: const Color(0xFF059669),
        title: 'Pembaruan Sistem (OTA)',
        subtitle: 'v2.5.5 Enterprise • Shorebird 2.x aktif',
        badgeText: 'Cek Update',
        onTap: () =>
            AppUpdateService.checkForUpdate(context: context, isManual: true),
      ),
    ];

    return Container(
      decoration: BusinessTheme.cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'PERANGKAT, KATALOG, AUDIT & OTA',
                  style: TextStyle(
                    color: BusinessTheme.goldAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'OTA AKTIF • v2.5.5',
                  style: TextStyle(
                    color: Color(0xFF059669),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildResponsiveActionGrid(opCards, maxDesktopCols: 3),
        ],
      ),
    );
  }
}

class _SettingsActionCardButton extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final String badgeText;
  final VoidCallback onTap;

  const _SettingsActionCardButton({
    super.key,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BusinessTheme.bgDark,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accent.withValues(alpha: 0.28),
              width: 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: accent, size: 19),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: BusinessTheme.textLight,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: BusinessTheme.textMuted,
                        fontSize: 11,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      badgeText,
                      style: TextStyle(
                        color: accent,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      CupertinoIcons.chevron_right,
                      size: 11,
                      color: accent,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
