import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_theme.dart';
import '../../../marketplace/utils/currency_formatter.dart';
import '../../domain/seller_store_models.dart';
import '../controllers/seller_store_controller.dart';

class SellerOrdersScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const SellerOrdersScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends ConsumerState<SellerOrdersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _openShipDialog(
    SellerOrderModel order,
    SellerStoreNotifier ctrl,
  ) async {
    final resi = await showDialog<String>(
      context: context,
      builder: (_) => _ShipOrderDialog(order: order),
    );
    if (resi == null || resi.isEmpty) return;
    await ctrl.shipOrder(order.id, resi);
  }

  Future<void> _confirmCancel(
    SellerOrderModel order,
    SellerStoreNotifier ctrl,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Batalkan Pesanan?'),
        content: Text(
          'Pesanan #${order.orderNumber} atas nama ${order.buyerName} akan ditandai dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgCtx).pop(false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
            ),
            onPressed: () => Navigator.of(dlgCtx).pop(true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ctrl.cancelOrder(order.id);
    }
  }

  List<SellerOrderModel> _byStatus(
    List<SellerOrderModel> orders,
    String status,
  ) {
    return orders.where((o) => o.fulfillmentStatus == status).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sellerStoreControllerProvider);
    final ctrl = ref.read(sellerStoreControllerProvider.notifier);

    final toShip = _byStatus(state.orders, 'TO_SHIP');
    final shipping = _byStatus(state.orders, 'SHIPPING');
    final completed = _byStatus(state.orders, 'COMPLETED');
    final cancelled = _byStatus(state.orders, 'CANCELLED');

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Pesanan Toko',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: const Color(0xFFC2410C),
          indicatorColor: const Color(0xFFC2410C),
          tabs: [
            Tab(text: 'Perlu Kirim (${toShip.length})'),
            Tab(text: 'Dikirim (${shipping.length})'),
            Tab(text: 'Selesai (${completed.length})'),
            Tab(text: 'Dibatalkan (${cancelled.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _OrderListPane(
            orders: toShip,
            emptyText: 'Belum ada pesanan baru yang perlu dikemas.',
            onShip: (o) => _openShipDialog(o, ctrl),
            onCancel: (o) => _confirmCancel(o, ctrl),
          ),
          _OrderListPane(
            orders: shipping,
            emptyText: 'Belum ada pesanan dalam pengiriman.',
            onComplete: (o) => ctrl.completeOrder(o.id),
          ),
          _OrderListPane(
            orders: completed,
            emptyText: 'Belum ada pesanan selesai.',
          ),
          _OrderListPane(
            orders: cancelled,
            emptyText: 'Tidak ada pesanan yang dibatalkan.',
          ),
        ],
      ),
    );
  }
}

class _OrderListPane extends StatelessWidget {
  final List<SellerOrderModel> orders;
  final String emptyText;
  final Future<void> Function(SellerOrderModel)? onShip;
  final Future<void> Function(SellerOrderModel)? onComplete;
  final Future<void> Function(SellerOrderModel)? onCancel;

  const _OrderListPane({
    required this.orders,
    required this.emptyText,
    this.onShip,
    this.onComplete,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            emptyText,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textMuted),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final o = orders[i];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFECE2D6)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '#${o.orderNumber} • ${o.buyerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      o.courierCode,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFC2410C),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (o.shippingAddressText.isNotEmpty)
                Text(
                  o.shippingAddressText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMuted,
                  ),
                ),
              if (o.trackingResiNumber != null &&
                  o.trackingResiNumber!.isNotEmpty) ...[
                const SizedBox(height: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () async {
                    await Clipboard.setData(
                      ClipboardData(text: o.trackingResiNumber!),
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Resi ${o.trackingResiNumber} disalin!'),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Resi: ${o.trackingResiNumber}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF047857),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(
                          Icons.copy_rounded,
                          size: 13,
                          color: Color(0xFF047857),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Total: ${CurrencyFormatter.formatRp(o.grandTotalIdr)}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFC2410C),
                ),
              ),
              if (o.fulfillmentStatus == 'TO_SHIP' &&
                  (onShip != null || onCancel != null)) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (onShip != null)
                      FilledButton.icon(
                        key: Key('ship_order_${o.id}'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFC2410C),
                        ),
                        onPressed: () => onShip!(o),
                        icon: const Icon(Icons.local_shipping_outlined, size: 17),
                        label: const Text('Input Resi & Kirim'),
                      ),
                    if (onCancel != null)
                      OutlinedButton(
                        key: Key('cancel_order_${o.id}'),
                        onPressed: () => onCancel!(o),
                        child: const Text('Batalkan'),
                      ),
                  ],
                ),
              ],
              if (o.fulfillmentStatus == 'SHIPPING' && onComplete != null) ...[
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: Key('complete_order_${o.id}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF047857),
                  ),
                  onPressed: () => onComplete!(o),
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                  label: const Text('Tandai Selesai'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ShipOrderDialog extends StatefulWidget {
  final SellerOrderModel order;
  const _ShipOrderDialog({required this.order});

  @override
  State<_ShipOrderDialog> createState() => _ShipOrderDialogState();
}

class _ShipOrderDialogState extends State<_ShipOrderDialog> {
  final _resiCtrl = TextEditingController();

  @override
  void dispose() {
    _resiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Kirim Pesanan #${widget.order.orderNumber}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kurir: ${widget.order.courierCode}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('resi_input_field'),
              controller: _resiCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Nomor Resi Pengiriman',
                hintText: 'Mis. JNE0091827364',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('confirm_ship_btn'),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFC2410C),
          ),
          onPressed: () {
            final text = _resiCtrl.text.trim();
            if (text.isEmpty) return;
            Navigator.of(context).pop(text);
          },
          child: const Text('Kirim Sekarang'),
        ),
      ],
    );
  }
}
