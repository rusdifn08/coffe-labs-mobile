import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../models/business_pos_models.dart';
import '../../../providers/pos_cart_provider.dart';
import '../../../providers/workspace_mode_provider.dart';
import '../../../services/business_pos_api_service.dart';
import '../../business_security/models/business_security_models.dart';
import '../../business_security/services/business_security_service.dart';
import '../../qris_billing/domain/services/emvco_qris_converter.dart';
import '../services/business_stock_service.dart';
import '../services/thermal_receipt_service.dart';
import '../widgets/add_menu_item_modal.dart';
import '../widgets/manage_menu_modal.dart';
import '../widgets/menu_category_manager_dialog.dart';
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
  String _tableLabel = 'Meja 01';

  @override
  void initState() {
    super.initState();
    BusinessPosApiService.menuChangeNotifier.addListener(_onCatalogOrConfigChanged);
    BusinessPosApiService.storeConfigChangeNotifier.addListener(_onCatalogOrConfigChanged);
    _loadData();
  }

  @override
  void dispose() {
    BusinessPosApiService.menuChangeNotifier.removeListener(_onCatalogOrConfigChanged);
    BusinessPosApiService.storeConfigChangeNotifier.removeListener(_onCatalogOrConfigChanged);
    super.dispose();
  }

  void _onCatalogOrConfigChanged() {
    _loadData(silent: true);
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) {
      setState(() => _isLoading = true);
    }
    final localFuture = BusinessPosApiService.loadLocalMenuItems();
    final confFuture = BusinessPosApiService.fetchStoreConfig();
    final itemsFuture = BusinessPosApiService.fetchMenuList();

    final localItems = await localFuture;
    if (mounted && _menuItems.isEmpty && localItems.isNotEmpty) {
      setState(() {
        _menuItems = localItems;
        _isLoading = false;
      });
    }

    final results = await Future.wait([confFuture, itemsFuture]);
    final conf = results[0] as BusinessStoreConfig?;
    final items = results[1] as List<BusinessMenuItem>;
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

  Future<void> _showKasirLayoutModal() async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup pengaturan layout kasir',
      barrierColor: Colors.black.withValues(alpha: 0.22),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogCtx, _, _) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
        child: Consumer(
          builder: (ctx, innerRef, _) {
            final ent = innerRef.watch(businessEnterpriseProvider);
            final notifier = innerRef.read(businessEnterpriseProvider.notifier);
            final cols = ent.settings.posMenuColumns;
            final cartPct = ent.settings.posCartWidthPercent;
            return Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  key: const Key('kasir_layout_customizer_dialog'),
                  width: MediaQuery.of(ctx).size.width > 520 ? 480 : double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: BusinessTheme.cardBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: BusinessTheme.borderSubtle),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF231710).withValues(alpha: 0.14),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: BusinessTheme.espressoPrimary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.view_quilt_rounded,
                              color: BusinessTheme.espressoPrimary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kustomisasi Layout Kasir',
                                  style: TextStyle(
                                    color: BusinessTheme.textLight,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  'Atur ukuran grid menu & lebar panel pesanan aktif',
                                  style: TextStyle(
                                    color: BusinessTheme.textMuted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(dialogCtx),
                            icon: const Icon(
                              CupertinoIcons.xmark_circle_fill,
                              color: BusinessTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Ukuran Tampilan Menu (Jumlah Kolom Desktop/Tablet)',
                        style: TextStyle(
                          color: BusinessTheme.espressoPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [2, 3, 4, 5].map((c) {
                          final active = cols == c;
                          final label = c == 2
                              ? '2 Kolom (Besar)'
                              : (c == 5 ? '5 Kolom (Padat)' : '$c Kolom');
                          return ChoiceChip(
                            label: Text(
                              label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: active ? Colors.white : BusinessTheme.textSecondary,
                              ),
                            ),
                            selected: active,
                            selectedColor: BusinessTheme.espressoPrimary,
                            backgroundColor: BusinessTheme.bgDark,
                            onSelected: (_) => notifier.setPosLayout(menuColumns: c),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Lebar Panel Pesanan Kasir Aktif',
                              style: TextStyle(
                                color: BusinessTheme.espressoPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '${(cartPct * 100).round()}%',
                            style: const TextStyle(
                              color: BusinessTheme.textLight,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: cartPct.clamp(0.28, 0.48),
                        min: 0.28,
                        max: 0.48,
                        divisions: 10,
                        activeColor: BusinessTheme.espressoPrimary,
                        onChanged: (v) => notifier.setPosLayout(cartWidthPercent: v),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(dialogCtx);
                                showMenuCategoryManagerDialog(context);
                              },
                              icon: const Icon(Icons.category_rounded, size: 16),
                              label: const Text('Kategori Menu'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: BusinessTheme.espressoPrimary,
                                side: const BorderSide(color: BusinessTheme.borderHighlighted),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => Navigator.pop(dialogCtx),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: BusinessTheme.espressoPrimary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                              ),
                              child: const Text('Terapkan', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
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

  Future<bool> _showDynamicQrisPaymentDialog({
    required String dynamicPayload,
    required int amountRp,
    required String merchantName,
    required String merchantCity,
    required String baristaName,
    required String shiftName,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: BusinessTheme.cardElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: BusinessTheme.goldAccent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.qr_code_2_rounded,
                color: BusinessTheme.goldAccent,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pembayaran QRIS Dinamis',
                    style: TextStyle(
                      color: BusinessTheme.textLight,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Nominal otomatis terkunci pada QR',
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
            children: [
              Text(
                merchantName.isNotEmpty ? merchantName : _config.storeName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: BusinessTheme.textLight,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (merchantCity.isNotEmpty)
                Text(
                  merchantCity,
                  style: const TextStyle(
                    color: BusinessTheme.textMuted,
                    fontSize: 11,
                  ),
                ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: BusinessTheme.borderHighlighted,
                  ),
                ),
                child: QrImageView(
                  data: dynamicPayload,
                  size: 210,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                ThermalReceiptService.formatCurrency(amountRp),
                style: const TextStyle(
                  color: BusinessTheme.espressoPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Kasir: $baristaName${shiftName.isNotEmpty ? ' • $shiftName' : ''}',
                style: const TextStyle(
                  color: BusinessTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF15803D),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.check_circle_rounded, size: 17),
            label: const Text(
              'Konfirmasi Lunas & Cetak Struk',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _processCheckout() async {
    final cart = ref.read(posCartProvider);
    if (cart.items.isEmpty) return;

    final entSettings = ref.read(businessEnterpriseProvider).settings;
    final subtotal = cart.subtotal;
    final pb1Nominal = (subtotal * entSettings.taxPercent / 100.0).round();
    final serviceNominal =
        (subtotal * entSettings.serviceChargePercent / 100.0).round();
    final taxNominal = pb1Nominal + serviceNominal;
    final finalTotal =
        (subtotal - _discountAmount + taxNominal).clamp(0, 999999999);

    if (cart.paymentMethod == 'QRIS' &&
        entSettings.cafeStaticQris.trim().isNotEmpty &&
        finalTotal > 0) {
      final rawStatic = entSettings.cafeStaticQris.trim();
      if (EmvcoQrisConverter.verifyQrisCrc16(rawStatic)) {
        try {
          final dynamicQris = EmvcoQrisConverter.buildDynamicQris(
            finalTotal,
            staticQris: rawStatic,
          );
          String merchantName = _config.storeName;
          String merchantCity = '';
          for (final (tag, val) in EmvcoQrisConverter.parseEmvcoTlv(rawStatic)) {
            if (tag == '59' && val.trim().isNotEmpty) merchantName = val.trim();
            if (tag == '60' && val.trim().isNotEmpty) merchantCity = val.trim();
          }
          final confirmed = await _showDynamicQrisPaymentDialog(
            dynamicPayload: dynamicQris,
            amountRp: finalTotal,
            merchantName: merchantName,
            merchantCity: merchantCity,
            baristaName: entSettings.activeBaristaName,
            shiftName: entSettings.activeShiftName,
          );
          if (!confirmed || !mounted) return;
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('QRIS Dinamis gagal dibuat: $e'),
                backgroundColor: BusinessTheme.statusDanger,
              ),
            );
          }
          return;
        }
      }
    }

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

        // Pengurangan stok otomatis (BOM) & peringatan bahan menipis
        final lowStockAlerts = await BusinessStockService.deductStockForPosOrder(
          orderNumber: generatedOrderNumber,
          barista: entSettings.activeBaristaName,
          items: cart.items
              .map((i) => (
                    name: i.menuItem.name,
                    category: i.menuItem.category,
                    quantity: i.quantity,
                  ))
              .toList(),
        );
        if (mounted && lowStockAlerts.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Stok menipis: ${lowStockAlerts.take(2).join(', ')}',
              ),
              backgroundColor: const Color(0xFFB45309),
              duration: const Duration(seconds: 4),
            ),
          );
        }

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

        final resolvedAddress = entSettings.storeAddress.trim().isNotEmpty
            ? entSettings.storeAddress.trim()
            : _config.storeTagline;
        final resolvedFooter = _discountReason.isNotEmpty
            ? 'Promo: $_discountReason\n${entSettings.receiptFooter}'
            : entSettings.receiptFooter;

        // Susun data struk termal konsisten dengan Pengaturan Kafe
        final receiptData = ThermalReceiptData(
          storeName: _config.storeName,
          storeLogoType: _config.logoIconType,
          storeCustomLogoUrl: _config.customLogoUrl,
          storeAddress: resolvedAddress,
          cashierName: entSettings.activeBaristaName,
          shiftName: entSettings.activeShiftName,
          customerName: cart.customerName ?? '$_orderType • $_tableLabel',
          orderNumber: generatedOrderNumber,
          orderTime: DateTime.now(),
          items: cart.items,
          subtotal: subtotal,
          discount: _discountAmount,
          tax: pb1Nominal,
          serviceCharge: serviceNominal,
          taxPercent: entSettings.taxPercent,
          servicePercent: entSettings.serviceChargePercent,
          grandTotal: finalTotal,
          paymentMethod: cart.paymentMethod,
          footerNote: resolvedFooter,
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
    final entSettings = ref.watch(businessEnterpriseProvider).settings;
    final cartPercent = (entSettings.posCartWidthPercent * 100).round().clamp(28, 48);
    final menuPercent = 100 - cartPercent;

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
                child: BusinessSvgIcon.storeLogo(config: _config, size: 30),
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
            key: const Key('kasir_layout_customizer_btn'),
            icon: const Icon(Icons.view_quilt_rounded, color: BusinessTheme.espressoPrimary),
            tooltip: 'Kustomisasi Layout Kasir',
            onPressed: _showKasirLayoutModal,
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
          if (isTabletOrWide)
            IconButton(
              icon: const Icon(CupertinoIcons.slider_horizontal_3, color: BusinessTheme.textSecondary),
              tooltip: 'Konfigurasi Grid Display',
              onPressed: _openGridConfigModal,
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              onPressed: _launchCustomerAod,
              style: ElevatedButton.styleFrom(
                backgroundColor: BusinessTheme.espressoPrimary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: isTabletOrWide ? 12 : 9, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(CupertinoIcons.tv_fill, size: 15),
              label: Text(
                isTabletOrWide ? 'Layar Pelanggan' : 'Display',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CupertinoActivityIndicator(color: BusinessTheme.goldAccent))
          : isTabletOrWide
              ? Row(
                  children: [
                    // Sisi Kiri: Menu Grid (Lebar Kustom)
                    Expanded(
                      flex: menuPercent,
                      child: _buildMenuCatalogSection(),
                    ),
                    const VerticalDivider(width: 1, color: BusinessTheme.borderSubtle),
                    // Sisi Kanan: Live Receipt & Cart (Lebar Kustom)
                    Expanded(
                      flex: cartPercent,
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
    // Hanya tampilkan menu aktif yang tidak dihapus dan dicentang tampil di Kasir POS
    final posItems = _menuItems
        .where((m) => m.showInPos && !m.isDeleted && m.isAvailable)
        .toList();
    final entSettings = ref.watch(businessEnterpriseProvider).settings;
    final catSet = <String>{'All'};
    final categories = <String>['All'];
    for (final c in [...entSettings.availableMenuCategories, ...posItems.map((m) => m.category)]) {
      final clean = c.trim();
      if (clean.isEmpty) continue;
      if (catSet.add(clean)) categories.add(clean);
    }
    final effectiveCategory =
        categories.contains(_selectedCategory) ? _selectedCategory : 'All';

    // Filter menu berdasarkan Scope di dalam katalog Kasir (Semua Kasir vs Kasir+AOD vs Kasir Saja)
    List<BusinessMenuItem> scopeFiltered = posItems;
    if (_selectedScope == 'aod') {
      scopeFiltered = posItems.where((m) => m.showInAod).toList();
    } else if (_selectedScope == 'pos') {
      scopeFiltered = posItems.where((m) => !m.showInAod).toList();
    }

    final filtered = effectiveCategory == 'All'
        ? scopeFiltered
        : scopeFiltered.where((m) => m.category == effectiveCategory).toList();

    return Column(
      children: [
        // Action Bar Top-Right Bersih (Tanpa PIN Kiosk Clutter)
        Container(
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BusinessTheme.cardDecoration(borderRadius: 14),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: BusinessTheme.statusSuccess,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${posItems.length} Menu Kasir Aktif',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: BusinessTheme.textLight,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => showMenuCategoryManagerDialog(context),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: BusinessTheme.bgDark,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: BusinessTheme.borderSubtle),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.category_rounded, size: 13, color: BusinessTheme.espressoPrimary),
                      SizedBox(width: 4),
                      Text(
                        'Kategori',
                        style: TextStyle(color: BusinessTheme.textLight, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: _openManageMenuModal,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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
                        style: TextStyle(color: BusinessTheme.textLight, fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                key: const Key('kasir_top_right_add_menu_btn'),
                onTap: _openAddMenuModal,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
                        style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Scope Switcher Tabs (Semua Kasir vs Kasir + AOD vs Kasir Saja)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
          child: Row(
            children: [
              _buildScopeTab('Semua Kasir', 'All', posItems.length),
              const SizedBox(width: 8),
              _buildScopeTab('Kasir & AOD', 'aod', posItems.where((m) => m.showInAod).length),
              const SizedBox(width: 8),
              _buildScopeTab('Kasir Saja', 'pos', posItems.where((m) => !m.showInAod).length),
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
              final isSel = cat == effectiveCategory;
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
                            : (posItems.isEmpty
                                ? 'Tidak ada menu yang diaktifkan untuk Kasir.\nBuka tab Menu di sidebar dan centang toggle "Kasir".'
                                : (_selectedScope == 'aod'
                                    ? 'Belum ada menu Kasir yang juga tayang di Display AOD.'
                                    : 'Tidak ada menu pada kategori ini.')),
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
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final desired = entSettings.posMenuColumns;
                    final responsiveCols = w >= 720
                        ? desired
                        : (w >= 480 ? (desired > 3 ? 3 : desired) : 2);
                    return GridView.builder(
                      padding: const EdgeInsets.all(14),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: responsiveCols,
                        mainAxisExtent: responsiveCols >= 5 ? 190 : 206,
                        crossAxisSpacing: 11,
                        mainAxisSpacing: 11,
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
                  if (!mounted) return;
                  final verified = await BusinessSecurityService.guardScope(
                    context,
                    scope: SecurityScope.deleteData,
                    actionLabel: 'Hapus Menu "${item.name}"',
                  );
                  if (!verified || !mounted) return;
                  await BusinessPosApiService.deleteMenuItem(
                    item.id,
                    itemSnapshot: item,
                  );
                  _loadData();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openTablePickerSheet() async {
    final seats = ref.read(liveBrewMirrorProvider).seats;
    final customCtrl = TextEditingController(text: _tableLabel);
    final defaults = List.generate(
      12,
      (i) => 'Meja ${(i + 1).toString().padLeft(2, '0')}',
    );
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: BusinessTheme.cardBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          16,
          18,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih Meja Aktif',
              style: TextStyle(
                color: BusinessTheme.textLight,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            if (seats.isNotEmpty) ...[
              const Text(
                'Meja Live Brew Tersinkron',
                style: TextStyle(
                  color: BusinessTheme.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: seats.map((s) {
                  final active = _tableLabel == s.seatLabel;
                  return ChoiceChip(
                    label: Text(s.seatLabel),
                    selected: active,
                    onSelected: (_) {
                      ref
                          .read(liveBrewMirrorProvider.notifier)
                          .selectSeatForBroadcast(s.id);
                      Navigator.pop(ctx, s.seatLabel);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
            ],
            const Text(
              'Nomor Meja Cepat',
              style: TextStyle(
                color: BusinessTheme.textMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: defaults.map((label) {
                return ChoiceChip(
                  label: Text(label),
                  selected: _tableLabel == label,
                  onSelected: (_) => Navigator.pop(ctx, label),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: customCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Meja Kustom',
                      hintText: 'Contoh: VIP Bar / Outdoor 02',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: BusinessTheme.espressoPrimary,
                  ),
                  onPressed: () {
                    final v = customCtrl.text.trim();
                    Navigator.pop(ctx, v.isEmpty ? 'Meja 01' : v);
                  },
                  child: const Text('Pakai'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    customCtrl.dispose();
    if (chosen != null && chosen.trim().isNotEmpty && mounted) {
      setState(() => _tableLabel = chosen.trim());
    }
  }

  Widget _buildLiveReceiptSection() {
    final cart = ref.watch(posCartProvider);
    final entState = ref.watch(businessEnterpriseProvider);
    final parkedCount = entState.parkedOrders.length;
    final subtotal = cart.subtotal;
    final pb1Nominal =
        (subtotal * entState.settings.taxPercent / 100.0).round();
    final serviceNominal =
        (subtotal * entState.settings.serviceChargePercent / 100.0).round();
    final taxNominal = pb1Nominal + serviceNominal;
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
                final icon = type == 'Dine-In'
                    ? Icons.restaurant_rounded
                    : (type == 'Takeaway'
                        ? Icons.shopping_bag_rounded
                        : Icons.delivery_dining_rounded);
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: type == 'Delivery' ? 0 : 6),
                    child: InkWell(
                      onTap: () => setState(() => _orderType = type),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: sel
                              ? BusinessTheme.espressoPrimary
                              : BusinessTheme.bgDark,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: sel
                                ? BusinessTheme.espressoPrimary
                                : BusinessTheme.borderSubtle,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icon,
                                size: 13.5,
                                color: sel
                                    ? Colors.white
                                    : BusinessTheme.espressoPrimary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                type,
                                style: TextStyle(
                                  color: sel
                                      ? Colors.white
                                      : BusinessTheme.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          if (_orderType == 'Dine-In')
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: InkWell(
                key: const Key('pos_active_table_picker_btn'),
                onTap: _openTablePickerSheet,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: BusinessTheme.bgDark,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: BusinessTheme.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.table_restaurant_rounded,
                        size: 14,
                        color: BusinessTheme.goldAccent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Meja Aktif: $_tableLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: BusinessTheme.textLight,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Text(
                        'Ganti Meja',
                        style: TextStyle(
                          color: BusinessTheme.goldAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: BusinessTheme.goldAccent,
                      ),
                    ],
                  ),
                ),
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
    final pb1Nominal =
        (subtotal * entState.settings.taxPercent / 100.0).round();
    final serviceNominal =
        (subtotal * entState.settings.serviceChargePercent / 100.0).round();
    final taxNominal = pb1Nominal + serviceNominal;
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
