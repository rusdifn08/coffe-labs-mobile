import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../models/business_pos_models.dart';
import '../../../providers/pos_cart_provider.dart';
import '../../../providers/workspace_mode_provider.dart';
import '../../../services/business_pos_api_service.dart';
import '../services/thermal_receipt_service.dart';
import '../widgets/add_menu_item_modal.dart';
import '../widgets/manage_menu_modal.dart';
import '../widgets/menu_grid_configurator_modal.dart';
import '../widgets/oled_compatibility_dialog.dart';
import '../widgets/kiosk_setup_checklist_modal.dart';
import '../widgets/pos_discount_modal.dart';
import '../widgets/receipt_preview_modal.dart';
import '../widgets/business_menu_asset_image.dart';
import '../widgets/business_svg_icons.dart';
import '../../../theme/business_theme.dart';
import '../models/business_enterprise_models.dart';
import '../providers/business_enterprise_provider.dart';
import '../../live_brew/presentation/controllers/barista_live_transmitter_controller.dart';
import '../../live_brew/presentation/controllers/live_brew_mirror_controller.dart';
import '../../live_brew/presentation/widgets/table_qr_manager_modal.dart';
import 'oled_diagnostic_screen.dart';
import 'shift_summary_screen.dart';

class BusinessCashierScreen extends ConsumerStatefulWidget {
  final bool isEmbeddedInTab;
  const BusinessCashierScreen({super.key, this.isEmbeddedInTab = false});

  @override
  ConsumerState<BusinessCashierScreen> createState() => _BusinessCashierScreenState();
}

class _BusinessCashierScreenState extends ConsumerState<BusinessCashierScreen> {
  BusinessStoreConfig _config = BusinessStoreConfig.defaultBarConfig();
  List<BusinessMenuItem> _menuItems = [];
  String _selectedCategory = 'All';
  String _selectedScope = 'All'; // 'All', 'aod', 'pos'
  bool _isLoading = true;
  int _discountAmount = 0;
  String _discountReason = '';
  String _orderType = 'Dine-In';
  final String _tableLabel = 'Meja 01';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final conf = await BusinessPosApiService.fetchStoreConfig();
    final items = await BusinessPosApiService.fetchMenuList();
    if (mounted) {
      setState(() {
        if (conf != null) _config = conf;
        _menuItems = items;
        _isLoading = false;
      });
    }
  }

  void _openGridConfigModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MenuGridConfiguratorModal(
        config: _config,
        onConfigUpdated: _loadData,
      ),
    );
  }

  void _openAddMenuModal() {
    AddMenuItemModal.show(context, onMenuAdded: _loadData);
  }

  void _openManageMenuModal() {
    ManageMenuModal.show(context, menuItems: _menuItems, onMenuChanged: _loadData);
  }

  void _openOledDiagnostics() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const OledDiagnosticScreen()),
    );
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
          onResetShift: () {
            ref.read(businessEnterpriseProvider.notifier).resetShiftCounters();
          },
        ),
      ),
    );
  }

  Future<void> _parkCurrentOrder() async {
    final cart = ref.read(posCartProvider);
    if (cart.items.isEmpty) return;

    final order = ParkedPosOrder(
      id: 'hold_${DateTime.now().microsecondsSinceEpoch}',
      tableLabel: _orderType == 'Dine-In' ? _tableLabel : _orderType,
      orderType: _orderType,
      customerName: cart.customerName ?? 'Tamu $_tableLabel',
      itemsJson: cart.items.map((i) => i.toJson()).toList(),
      discountAmount: _discountAmount,
      totalEstimateRp: (cart.subtotal - _discountAmount).clamp(0, 999999999),
      createdAt: DateTime.now(),
    );
    await ref.read(businessEnterpriseProvider.notifier).parkOrder(order);
    ref.read(posCartProvider.notifier).clearCart();
    setState(() {
      _discountAmount = 0;
      _discountReason = '';
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order ${order.tableLabel} disimpan sementara (Hold)!'),
          backgroundColor: BusinessTheme.goldAccent,
        ),
      );
    }
  }

  void _openParkedOrdersSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final parked = ref.watch(businessEnterpriseProvider).parkedOrders;
          return Container(
            decoration: const BoxDecoration(
              color: BusinessTheme.modalBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Antrian Order Tersimpan (Hold)',
                  style: TextStyle(
                    color: BusinessTheme.textLight,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                if (parked.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'Belum ada order yang di-hold.',
                      style: TextStyle(color: BusinessTheme.textMuted),
                    ),
                  )
                else
                  ...parked.map((o) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BusinessTheme.cardDecoration(borderRadius: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${o.tableLabel} • ${o.customerName}',
                                  style: const TextStyle(
                                    color: BusinessTheme.textLight,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  '${o.itemsJson.length} jenis item • ${ThermalReceiptService.formatCurrency(o.totalEstimateRp)}',
                                  style: const TextStyle(
                                    color: BusinessTheme.textMuted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: BusinessTheme.espressoPrimary,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () {
                              final cartCtrl = ref.read(posCartProvider.notifier);
                              cartCtrl.clearCart();
                              for (final raw in o.itemsJson) {
                                final parsed = PosCartItem.fromJson(raw);
                                for (int q = 0; q < parsed.quantity; q++) {
                                  cartCtrl.addItem(
                                    parsed.menuItem,
                                    modifiers: parsed.modifiers,
                                  );
                                }
                              }
                              cartCtrl.setCustomerName(o.customerName);
                              setState(() {
                                _orderType = o.orderType;
                                _discountAmount = o.discountAmount;
                              });
                              ref
                                  .read(businessEnterpriseProvider.notifier)
                                  .removeParkedOrder(o.id);
                              Navigator.pop(ctx);
                            },
                            child: const Text('Muat ke Kasir'),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }

  void _launchCustomerAod() {
    // Validasi panel layar OLED/AMOLED sebelum masuk mode kiosk
    OledCompatibilityDialog.checkAndShowIfNeeded(
      context,
      onProceed: () {
        ref.read(workspaceModeProvider.notifier).forceSetMode(WorkspaceMode.customerAodDisplay);
        KioskSetupChecklistModal.show(
          context,
          config: _config,
          menuItems: _menuItems,
        );
      },
      onOpenDiagnostic: _openOledDiagnostics,
    );
  }

  Future<void> _processCheckout() async {
    final cart = ref.read(posCartProvider);
    if (cart.items.isEmpty) return;

    final entSettings = ref.read(businessEnterpriseProvider).settings;
    final subtotal = cart.subtotal;
    final taxAndServiceRate =
        (entSettings.taxPercent + entSettings.serviceChargePercent) / 100.0;
    final taxNominal = (subtotal * taxAndServiceRate).round();
    final finalTotal = (subtotal - _discountAmount + taxNominal).clamp(0, 999999999);

    final success = await BusinessPosApiService.submitPosOrder({
      'customer_name': cart.customerName ?? '$_orderType ($_tableLabel)',
      'payment_method': cart.paymentMethod,
      'items': cart.items
          .map((i) => {
                'menu_item_id': i.menuItem.id,
                'item_name': i.menuItem.name,
                'quantity': i.quantity,
                'unit_price_cents': i.menuItem.priceCents,
                'modifiers_json': i.modifiers,
              })
          .toList(),
    });

    if (mounted) {
      if (success) {
        final generatedOrderNumber =
            '#${(DateTime.now().millisecondsSinceEpoch % 9000) + 1000}';
        final itemsSummary = cart.items
            .map((e) => '${e.quantity}x ${e.menuItem.name}')
            .join(', ');
        final totalCups = cart.items.fold<int>(0, (s, i) => s + i.quantity);

        await ref.read(businessEnterpriseProvider.notifier).recordPosSale(
              orderNumber: generatedOrderNumber,
              customerOrTable: cart.customerName ?? '$_orderType • $_tableLabel',
              paymentMethod: cart.paymentMethod,
              totalRp: finalTotal,
              discountRp: _discountAmount,
              cupsCount: totalCups,
              summaryTitle: itemsSummary.isNotEmpty
                  ? '$generatedOrderNumber ($itemsSummary)'
                  : 'Order Kasir $generatedOrderNumber',
            );

        // Sinkronisasi POS -> Live Brewing 2.0 (Seat Binding & Real Mirror Session)
        String? liveBrewUrl;
        try {
          final mirrorState = ref.read(liveBrewMirrorProvider);
          final mirrorCtrl = ref.read(liveBrewMirrorProvider.notifier);
          final selectedSeatId = mirrorState.selectedSeatId;
          final customerName = cart.customerName ?? 'Pelanggan Meja Bar';

          if (selectedSeatId != null && selectedSeatId.isNotEmpty) {
            await mirrorCtrl.bindPosOrderToSeat(
              seatId: selectedSeatId,
              orderNumber: generatedOrderNumber,
              customerName: customerName,
              itemsSummary: itemsSummary.isNotEmpty
                  ? itemsSummary
                  : 'Handcrafted Coffee',
            );
            final seat = mirrorState.seats
                .where((s) => s.id == selectedSeatId)
                .firstOrNull;
            if (seat != null && seat.brandedUrl.isNotEmpty) {
              liveBrewUrl = seat.brandedUrl;
            }
          }

          if (liveBrewUrl == null) {
            final started = await mirrorCtrl.startRealSession(
              seatId: selectedSeatId,
              posOrderNumber: generatedOrderNumber,
              customerName: customerName,
            );
            if (started) {
              liveBrewUrl = ref.read(liveBrewMirrorProvider).activeSession?.shareUrl;
            }
          }

          // Fallback kompatibilitas v1 jika sesi v2 belum terinisialisasi
          if (liveBrewUrl == null) {
            final firstItemName = cart.items.isNotEmpty
                ? cart.items.first.menuItem.name
                : 'Handcrafted Coffee';
            final snap = await ref
                .read(baristaLiveTransmitterProvider.notifier)
                .startLiveSession(
                  recipe: {
                    'title': firstItemName,
                    'method': 'V60',
                    'coffeeWeightGrams': 15,
                    'totalWaterWeightGrams': 225,
                    'waterTempCelsius': 92,
                  },
                  weightSampler: () => 0.0,
                  customerName: customerName,
                );
            liveBrewUrl = snap?.livebrewUrl;
          }
        } catch (_) {}

        // Susun data struk termal
        final receiptData = ThermalReceiptData(
          storeName: _config.storeName,
          storeAddress: entSettings.storeAddress,
          cashierName: entSettings.activeBaristaName,
          customerName: cart.customerName ?? '$_orderType • $_tableLabel',
          orderNumber: generatedOrderNumber,
          orderTime: DateTime.now(),
          items: cart.items,
          subtotal: subtotal,
          discount: _discountAmount,
          tax: taxNominal,
          grandTotal: finalTotal,
          paymentMethod: cart.paymentMethod,
          footerNote: _discountReason.isNotEmpty
              ? 'Promo: $_discountReason'
              : entSettings.receiptFooter,
          liveBrewUrl: liveBrewUrl,
        );

        // Reset keranjang belanja & diskon
        ref.read(posCartProvider.notifier).clearCart();
        setState(() {
          _discountAmount = 0;
          _discountReason = '';
        });

        // Munculkan preview struk termal autentik
        if (!mounted) return;
        ReceiptPreviewModal.show(
          context,
          data: receiptData,
          onNewTransaction: () {
            // Siap melayani pesanan berikutnya
          },
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTabletOrWide = screenWidth >= 750;

    return Scaffold(
      backgroundColor: BusinessTheme.bgDark,
      appBar: AppBar(
        backgroundColor: BusinessTheme.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: widget.isEmbeddedInTab
            ? Container(
                margin: const EdgeInsets.only(left: 12),
                alignment: Alignment.center,
                child: BusinessSvgIcon.cafeEmblem(logoType: _config.logoIconType, size: 30),
              )
            : IconButton(
                icon: const Icon(CupertinoIcons.back, color: BusinessTheme.textLight),
                onPressed: () {
                  ref.read(workspaceModeProvider.notifier).forceSetMode(WorkspaceMode.personalBrewer);
                  Navigator.pop(context);
                },
              ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: BusinessTheme.goldAccent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: BusinessTheme.goldAccent, width: 0.8),
              ),
              child: const Text(
                'POS KASIR',
                style: TextStyle(color: BusinessTheme.goldAccent, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _config.storeName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: BusinessTheme.textLight, fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.plus_circle_fill, color: BusinessTheme.goldAccent),
            tooltip: 'Tambah Menu (Pajangan / Kasir)',
            onPressed: _openAddMenuModal,
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.square_grid_2x2_fill, color: BusinessTheme.textSecondary),
            tooltip: 'Kelola & Urutkan Menu',
            onPressed: _openManageMenuModal,
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_2_rounded, color: BusinessTheme.goldAccent),
            tooltip: 'Kelola Meja QR & Live Brew',
            onPressed: () => TableQrManagerModal.show(context),
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.chart_bar_square_fill, color: BusinessTheme.goldAccent),
            tooltip: 'Rekap Kasir & Tutup Shift',
            onPressed: _openShiftSummary,
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.waveform_path_ecg, color: BusinessTheme.textSecondary),
            tooltip: 'Diagnostik Layar OLED / AMOLED',
            onPressed: _openOledDiagnostics,
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.slider_horizontal_3, color: BusinessTheme.textSecondary),
            tooltip: 'Konfigurasi Grid AOD',
            onPressed: _openGridConfigModal,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              onPressed: _launchCustomerAod,
              style: ElevatedButton.styleFrom(
                backgroundColor: BusinessTheme.espressoPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(CupertinoIcons.tv_fill, size: 16),
              label: const Text('Mode Pajangan (AOD)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CupertinoActivityIndicator(color: BusinessTheme.goldAccent))
          : isTabletOrWide
              ? Row(
                  children: [
                    // Sisi Kiri: Menu Grid (60% Lebar)
                    Expanded(
                      flex: 60,
                      child: _buildMenuCatalogSection(),
                    ),
                    const VerticalDivider(width: 1, color: BusinessTheme.borderSubtle),
                    // Sisi Kanan: Live Receipt & Cart (40% Lebar)
                    Expanded(
                      flex: 40,
                      child: _buildLiveReceiptSection(),
                    ),
                  ],
                )
              : Column(
                  children: [
                    Expanded(child: _buildMenuCatalogSection()),
                    _buildMobileCartSummary(),
                  ],
                ),
    );
  }

  Widget _buildMenuCatalogSection() {
    final categories = ['All', ...{..._menuItems.map((m) => m.category)}];

    // Filter menu berdasarkan Scope (Semua vs Pajangan AOD vs Kasir Saja)
    List<BusinessMenuItem> scopeFiltered = _menuItems;
    if (_selectedScope == 'aod') {
      scopeFiltered = _menuItems.where((m) => m.showInAod).toList();
    } else if (_selectedScope == 'pos') {
      scopeFiltered = _menuItems.where((m) => m.showInPos).toList();
    }

    final filtered = _selectedCategory == 'All'
        ? scopeFiltered
        : scopeFiltered.where((m) => m.category == _selectedCategory).toList();

    return Column(
      children: [
        // Barista Quick Action Strip
        Container(
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BusinessTheme.cardDecoration(borderRadius: 14),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: BusinessTheme.goldAccent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_menuItems.length} Total Menu',
                style: const TextStyle(color: BusinessTheme.textLight, fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 6),
              const Flexible(
                child: Text(
                  '• PIN Kiosk: 1234',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: BusinessTheme.goldAccent, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: _openAddMenuModal,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: BusinessTheme.espressoPrimary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.plus, size: 13, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'Tambah Menu',
                        style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _openManageMenuModal,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: BusinessTheme.bgSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: BusinessTheme.borderSubtle),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.square_grid_2x2, size: 13, color: BusinessTheme.goldAccent),
                      SizedBox(width: 4),
                      Text(
                        'Kelola',
                        style: TextStyle(color: BusinessTheme.textLight, fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Scope Switcher Tabs (Semua vs Pajangan AOD vs Kasir Saja)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
          child: Row(
            children: [
              _buildScopeTab('Semua Menu', 'All', _menuItems.length),
              const SizedBox(width: 8),
              _buildScopeTab('Pajangan AOD', 'aod', _menuItems.where((m) => m.showInAod).length),
              const SizedBox(width: 8),
              _buildScopeTab('Kasir Saja', 'pos', _menuItems.where((m) => m.showInPos).length),
            ],
          ),
        ),

        // Category Filter Horizontal List
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: categories.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final cat = categories[i];
              final isSel = cat == _selectedCategory;
              return ChoiceChip(
                label: Text(
                  cat,
                  style: TextStyle(
                    color: isSel ? Colors.white : BusinessTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                selected: isSel,
                selectedColor: BusinessTheme.espressoPrimary,
                backgroundColor: BusinessTheme.cardBg,
                side: BorderSide(color: isSel ? BusinessTheme.espressoPrimary : BusinessTheme.borderSubtle),
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            },
          ),
        ),

        // Menu Cards Grid
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(CupertinoIcons.tray, color: BusinessTheme.textMutedDark, size: 40),
                      const SizedBox(height: 10),
                      Text(
                        _menuItems.isEmpty
                            ? 'Belum ada menu kedai.\nTambahkan menu pertama Anda agar siap transaksi di POS Kasir.'
                            : (_selectedScope == 'aod'
                                ? 'Belum ada menu yang diatur untuk tayang di AOD.\nBuka "Kelola" dan nyalakan switch AOD.'
                                : 'Tidak ada menu pada kategori ini.'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: BusinessTheme.textMuted, fontSize: 12),
                      ),
                      if (_menuItems.isEmpty) ...[
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: _openAddMenuModal,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: BusinessTheme.espressoPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(CupertinoIcons.plus, size: 15),
                          label: const Text('Tambah Menu Pertama'),
                        ),
                      ],
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 180,
                    mainAxisExtent: 205,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final item = filtered[i];
                    return InkWell(
                      onTap: () {
                        ref.read(posCartProvider.notifier).addItem(item);
                      },
                      onLongPress: () {
                        _showQuickMenuSheet(item);
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BusinessTheme.cardDecoration(borderRadius: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Badges (AOD / POS Scope)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (item.showInAod)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFD4AF37).withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'AOD DISPLAY',
                                      style: TextStyle(color: Color(0xFFD4AF37), fontSize: 8.5, fontWeight: FontWeight.bold),
                                    ),
                                  )
                                else
                                  const SizedBox.shrink(),
                                if (!item.isAvailable)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.redAccent.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'HABIS',
                                      style: TextStyle(color: Colors.redAccent, fontSize: 8.5, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),

                            Expanded(
                              child: Center(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: BusinessMenuAssetImage(
                                    assetUrl: item.assetUrl,
                                    assetFormat: item.assetFormat,
                                    fit: (item.hasVerifiedTransparency || item.assetUrl.startsWith('data:image/'))
                                        ? BoxFit.contain
                                        : BoxFit.cover,
                                    fallbackIconSize: 36,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Center(
                              child: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: BusinessTheme.textLight, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Center(
                              child: Text(
                                item.formattedPrice,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: BusinessTheme.goldAccent, fontWeight: FontWeight.w800, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildScopeTab(String label, String scopeKey, int count) {
    final isSel = _selectedScope == scopeKey;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedScope = scopeKey),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSel ? BusinessTheme.goldAccent.withValues(alpha: 0.14) : BusinessTheme.cardBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSel ? BusinessTheme.goldAccent : BusinessTheme.borderSubtle,
              width: isSel ? 1.2 : 0.8,
            ),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isSel ? BusinessTheme.espressoPrimary : BusinessTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: isSel ? BusinessTheme.goldAccent : BusinessTheme.bgSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: isSel ? Colors.white : BusinessTheme.textMuted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showQuickMenuSheet(BusinessMenuItem item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: BusinessTheme.modalBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.name, style: const TextStyle(color: BusinessTheme.textLight, fontSize: 16, fontWeight: FontWeight.bold)),
              Text(item.formattedPrice, style: const TextStyle(color: BusinessTheme.goldAccent, fontSize: 13, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              ListTile(
                leading: Icon(
                  item.showInAod ? CupertinoIcons.tv_fill : CupertinoIcons.tv,
                  color: BusinessTheme.goldAccent,
                ),
                title: Text(item.showInAod ? 'Sembunyikan dari Layar AOD' : 'Tampilkan di Layar AOD', style: const TextStyle(color: BusinessTheme.textLight)),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await BusinessPosApiService.updateMenuItem(item.id, {
                    'show_in_aod': !item.showInAod,
                  });
                  _loadData();
                },
              ),
              ListTile(
                leading: const Icon(CupertinoIcons.trash, color: Colors.redAccent),
                title: const Text('Hapus Menu Ini', style: TextStyle(color: Colors.redAccent)),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await BusinessPosApiService.deleteMenuItem(item.id);
                  _loadData();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveReceiptSection() {
    final cart = ref.watch(posCartProvider);
    final entState = ref.watch(businessEnterpriseProvider);
    final parkedCount = entState.parkedOrders.length;
    final subtotal = cart.subtotal;
    final taxRate =
        (entState.settings.taxPercent + entState.settings.serviceChargePercent) /
            100.0;
    final taxNominal = (subtotal * taxRate).round();
    final finalTotal = (subtotal - _discountAmount + taxNominal).clamp(0, 999999999);

    final formattedFinalTotal = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(finalTotal);

    final formattedDiscount = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(_discountAmount);

    return Container(
      color: BusinessTheme.cardBg,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(CupertinoIcons.doc_text_fill, color: BusinessTheme.goldAccent, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Pesanan Kasir Aktif',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: BusinessTheme.textLight, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
              if (parkedCount > 0)
                TextButton.icon(
                  onPressed: _openParkedOrdersSheet,
                  icon: const Icon(Icons.pause_circle_filled_rounded, size: 15, color: BusinessTheme.goldAccent),
                  label: Text(
                    'Hold ($parkedCount)',
                    style: const TextStyle(color: BusinessTheme.goldAccent, fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                ),
              if (cart.items.isNotEmpty)
                TextButton(
                  onPressed: () {
                    ref.read(posCartProvider.notifier).clearCart();
                    setState(() {
                      _discountAmount = 0;
                      _discountReason = '';
                    });
                  },
                  child: const Text('Kosongkan', style: TextStyle(color: BusinessTheme.statusDanger, fontSize: 12)),
                ),
            ],
          ),

          // Order Type & Table Strip (Enterprise)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: ['Dine-In', 'Takeaway', 'Delivery'].map((type) {
                final sel = _orderType == type;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: type == 'Delivery' ? 0 : 6),
                    child: InkWell(
                      onTap: () => setState(() => _orderType = type),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: sel
                              ? BusinessTheme.espressoPrimary
                              : BusinessTheme.bgSurface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          type,
                          style: TextStyle(
                            color: sel ? Colors.white : BusinessTheme.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // Metode Pembayaran Bar Kasir
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: BusinessTheme.bgSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                _buildPaymentTab('Cash', cart.paymentMethod == 'Cash'),
                _buildPaymentTab('QRIS', cart.paymentMethod == 'QRIS'),
                _buildPaymentTab('EDC', cart.paymentMethod == 'EDC'),
              ],
            ),
          ),

          const Divider(color: BusinessTheme.borderSubtle),

          Expanded(
            child: cart.items.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(CupertinoIcons.cart, color: BusinessTheme.textMutedDark, size: 40),
                        SizedBox(height: 10),
                        Text(
                          'Pilih menu di sebelah kiri untuk menambah ke pesanan kasir.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: BusinessTheme.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    itemCount: cart.items.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) {
                      final cItem = cart.items[i];
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: BusinessTheme.bgDark,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: BusinessTheme.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cItem.menuItem.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: BusinessTheme.textLight, fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                  Text(
                                    cItem.menuItem.formattedPrice,
                                    style: const TextStyle(color: BusinessTheme.textMuted, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(CupertinoIcons.minus_circle_fill, size: 20, color: BusinessTheme.textMuted),
                                  onPressed: () => ref.read(posCartProvider.notifier).decrementItem(cItem.menuItem.id),
                                ),
                                Text('${cItem.quantity}', style: const TextStyle(color: BusinessTheme.textLight, fontWeight: FontWeight.bold)),
                                IconButton(
                                  icon: const Icon(CupertinoIcons.plus_circle_fill, size: 20, color: BusinessTheme.goldAccent),
                                  onPressed: () => ref.read(posCartProvider.notifier).addItem(cItem.menuItem),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          const Divider(color: BusinessTheme.borderSubtle),

          // Subtotal & Tombol Diskon
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Subtotal:', style: TextStyle(color: BusinessTheme.textSecondary, fontSize: 12)),
              Text(cart.formattedTotal, style: const TextStyle(color: BusinessTheme.textLight, fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),

          if (taxNominal > 0) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Pajak & Service (${(entState.settings.taxPercent + entState.settings.serviceChargePercent).toStringAsFixed(0)}%):',
                  style: const TextStyle(color: BusinessTheme.textSecondary, fontSize: 12),
                ),
                Text(
                  '+${ThermalReceiptService.formatCurrency(taxNominal)}',
                  style: const TextStyle(color: BusinessTheme.textLight, fontWeight: FontWeight.w600, fontSize: 12.5),
                ),
              ],
            ),
          ],

          if (_discountAmount > 0) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(CupertinoIcons.tag_fill, size: 12, color: BusinessTheme.statusSuccess),
                    const SizedBox(width: 4),
                    Text(
                      _discountReason.isNotEmpty ? _discountReason : 'Diskon',
                      style: const TextStyle(color: BusinessTheme.statusSuccess, fontSize: 12),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: () => setState(() {
                        _discountAmount = 0;
                        _discountReason = '';
                      }),
                      child: const Icon(CupertinoIcons.clear_circled, size: 14, color: BusinessTheme.textMuted),
                    ),
                  ],
                ),
                Text('-$formattedDiscount', style: const TextStyle(color: BusinessTheme.statusSuccess, fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
          ],

          const SizedBox(height: 6),

          // Diskon + Hold Order Row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: cart.items.isEmpty
                      ? null
                      : () {
                          PosDiscountModal.show(
                            context,
                            subtotal: subtotal,
                            onApply: (discountAmount, reason) {
                              setState(() {
                                _discountAmount = discountAmount;
                                _discountReason = reason;
                              });
                            },
                          );
                        },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: BusinessTheme.goldAccent, width: 0.9),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(CupertinoIcons.tag, size: 13, color: BusinessTheme.goldAccent),
                  label: Text(
                    _discountAmount > 0 ? 'Ubah Diskon' : 'Diskon',
                    style: const TextStyle(color: BusinessTheme.goldAccent, fontSize: 11.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: cart.items.isEmpty ? null : _parkCurrentOrder,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: BusinessTheme.borderHighlighted),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.pause_rounded, size: 14, color: BusinessTheme.espressoPrimary),
                label: const Text(
                  'Hold',
                  style: TextStyle(color: BusinessTheme.espressoPrimary, fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Total Pembayaran Akhir
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Pembayaran:', style: TextStyle(color: BusinessTheme.textSecondary, fontSize: 13)),
              Text(
                formattedFinalTotal,
                style: const TextStyle(color: BusinessTheme.espressoPrimary, fontWeight: FontWeight.w900, fontSize: 18),
              ),
            ],
          ),
          const SizedBox(height: 12),

          ElevatedButton.icon(
            onPressed: cart.items.isEmpty ? null : _processCheckout,
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.espressoPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(CupertinoIcons.printer_fill, size: 18),
            label: const Text('Bayar & Cetak Struk', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentTab(String method, bool isSelected) {
    return Expanded(
      child: InkWell(
        onTap: () => ref.read(posCartProvider.notifier).setPaymentMethod(method),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? BusinessTheme.espressoPrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            method,
            style: TextStyle(
              color: isSelected ? Colors.white : BusinessTheme.textSecondary,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileCartSummary() {
    final cart = ref.watch(posCartProvider);
    if (cart.items.isEmpty) return const SizedBox.shrink();

    final entState = ref.watch(businessEnterpriseProvider);
    final subtotal = cart.subtotal;
    final taxRate =
        (entState.settings.taxPercent + entState.settings.serviceChargePercent) /
            100.0;
    final taxNominal = (subtotal * taxRate).round();
    final finalTotal = (subtotal - _discountAmount + taxNominal).clamp(0, 999999999);
    final formattedFinalTotal = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(finalTotal);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: BusinessTheme.cardBg,
        border: Border(top: BorderSide(color: BusinessTheme.borderSubtle)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${cart.items.length} Menu Terpilih • ${cart.paymentMethod}', style: const TextStyle(color: BusinessTheme.textMuted, fontSize: 12)),
              Text(formattedFinalTotal, style: const TextStyle(color: BusinessTheme.espressoPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          ElevatedButton.icon(
            onPressed: _processCheckout,
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.espressoPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(CupertinoIcons.printer_fill, size: 16),
            label: const Text('Bayar & Struk', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
