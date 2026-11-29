import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/table_order_models.dart';
import '../controllers/live_brew_mirror_controller.dart';
import 'add_table_order_item_sheet.dart';

/// Tab 2 (`Meja & Pesanan`): Multi-Item Kitchen/Bar/ManualBrew KDS & Live ETA Control.
class TableOrdersKdsTab extends ConsumerStatefulWidget {
  final ValueChanged<TableOrderItemModel> onLaunchBrewForOrderItem;
  final VoidCallback onOpenActiveTimer;

  const TableOrdersKdsTab({
    super.key,
    required this.onLaunchBrewForOrderItem,
    required this.onOpenActiveTimer,
  });

  @override
  ConsumerState<TableOrdersKdsTab> createState() => _TableOrdersKdsTabState();
}

class _TableOrdersKdsTabState extends ConsumerState<TableOrdersKdsTab> {
  final ValueNotifier<int> _clockNotifier =
      ValueNotifier<int>(DateTime.now().millisecondsSinceEpoch);
  Timer? _tick;
  int _filterIdx = 0; // 0: Semua, 1: Diproses, 2: Live Brew, 3: Siap

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final offset = ref.read(liveBrewMirrorProvider).clockOffsetMs;
      _clockNotifier.value = DateTime.now().millisecondsSinceEpoch + offset;
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _clockNotifier.dispose();
    super.dispose();
  }

  List<TableOrderItemModel> _applyFilter(List<TableOrderItemModel> items) {
    switch (_filterIdx) {
      case 1:
        return items.where((i) => i.status.isProcessing).toList();
      case 2:
        return items
            .where((i) => i.stationKind == OrderItemStationKind.manualBrewLive)
            .toList();
      case 3:
        return items
            .where((i) =>
                i.status == TableOrderItemStatus.readyToServe ||
                i.status == TableOrderItemStatus.served)
            .toList();
      default:
        return items;
    }
  }

  TableOrderItemStatus _nextQuickStatus(TableOrderItemModel item) {
    final flow = item.stationKind.statusFlow;
    final idx = flow.indexOf(item.status);
    if (idx == -1) return flow.first;
    if (idx + 1 < flow.length) return flow[idx + 1];
    return TableOrderItemStatus.served;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(liveBrewMirrorProvider);
    final ctrl = ref.read(liveBrewMirrorProvider.notifier);

    if (!state.isBusinessUser) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.restaurant_menu_rounded,
                  color: AppTheme.primaryBrown,
                  size: 38,
                ),
                SizedBox(height: 12),
                Text(
                  'Manajemen Pesanan Meja (Akun Business)',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.textDark,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Kelola status masakan dapur, minuman bar, & estimasi waktu tunggu per meja yang tampil live di HP pelanggan saat scan QR.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final filteredOrders = <({TableLiveOrderModel order, List<TableOrderItemModel> items})>[];
    for (final ord in state.tableOrders) {
      final list = _applyFilter(ord.items);
      if (list.isNotEmpty || _filterIdx == 0) {
        filteredOrders.add((order: ord, items: list));
      }
    }

    return Stack(
      children: [
        Column(
          children: [
            // Horizontal Filter Chips
            SizedBox(
              height: 46,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                scrollDirection: Axis.horizontal,
                children: [
                  _filterChip(0, 'Semua (${state.tableOrders.length})'),
                  const SizedBox(width: 6),
                  _filterChip(1, '🔥 Diproses (${state.activeProcessingItemsCount})'),
                  const SizedBox(width: 6),
                  _filterChip(2, '☕ Manual Brew'),
                  const SizedBox(width: 6),
                  _filterChip(3, '✅ Siap'),
                ],
              ),
            ),
            if (state.ordersError != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(
                  state.ordersError!,
                  style: const TextStyle(color: Color(0xFF991B1B), fontSize: 11.5),
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.primaryBrown,
                onRefresh: ctrl.refreshTableOrders,
                child: filteredOrders.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.fromLTRB(20, 48, 20, 100),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppTheme.borderWarm),
                            ),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.receipt_long_rounded,
                                  color: AppTheme.primaryBrown,
                                  size: 36,
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Belum Ada Pesanan Meja Aktif',
                                  style: TextStyle(
                                    color: AppTheme.textDark,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Ketuk "+ Pesanan Meja" untuk menambah makanan, minuman bar, atau kopi manual brew agar pelanggan dapat memantau estimasi waktunya secara live.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppTheme.textMuted,
                                    fontSize: 12,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                        itemCount: filteredOrders.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, idx) {
                          final entry = filteredOrders[idx];
                          return _TableOrderKdsCard(
                            order: entry.order,
                            visibleItems: entry.items,
                            clockNotifier: _clockNotifier,
                            onAddItem: () => AddTableOrderItemSheet.show(
                              context,
                              initialSeatId: entry.order.seatId,
                              initialCustomerName: entry.order.customerName,
                              lockSeat: true,
                            ),
                            onNextStatus: (it) => ctrl.updateOrderItem(
                              itemId: it.id,
                              status: _nextQuickStatus(it),
                            ),
                            onAdjustEta: (it, delta) => ctrl.updateOrderItem(
                              itemId: it.id,
                              deltaMinutes: delta,
                            ),
                            onCancelItem: (it) => ctrl.cancelOrderItem(it.id),
                            onStartBrewItem: (it) {
                              if (it.status == TableOrderItemStatus.brewingLive &&
                                  state.activeSession != null) {
                                widget.onOpenActiveTimer();
                              } else {
                                widget.onLaunchBrewForOrderItem(it);
                              }
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            heroTag: 'livebrew_add_table_order_fab',
            backgroundColor: AppTheme.primaryBrown,
            foregroundColor: Colors.white,
            onPressed: () => AddTableOrderItemSheet.show(context),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text(
              'Pesanan Meja',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _filterChip(int index, String label) {
    final active = _filterIdx == index;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: active ? Colors.white : AppTheme.textDark,
        ),
      ),
      selected: active,
      showCheckmark: false,
      backgroundColor: Colors.white,
      selectedColor: AppTheme.primaryBrown,
      side: BorderSide(color: active ? AppTheme.primaryBrown : AppTheme.borderWarm),
      onSelected: (_) => setState(() => _filterIdx = index),
    );
  }
}

class _TableOrderKdsCard extends StatelessWidget {
  final TableLiveOrderModel order;
  final List<TableOrderItemModel> visibleItems;
  final ValueNotifier<int> clockNotifier;
  final VoidCallback onAddItem;
  final ValueChanged<TableOrderItemModel> onNextStatus;
  final void Function(TableOrderItemModel, int) onAdjustEta;
  final ValueChanged<TableOrderItemModel> onCancelItem;
  final ValueChanged<TableOrderItemModel> onStartBrewItem;

  const _TableOrderKdsCard({
    required this.order,
    required this.visibleItems,
    required this.clockNotifier,
    required this.onAddItem,
    required this.onNextStatus,
    required this.onAdjustEta,
    required this.onCancelItem,
    required this.onStartBrewItem,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🪑 ${order.seatLabel ?? 'Meja'} • ${order.orderNumber}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textDark,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Tamu: ${order.customerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: onAddItem,
                icon: const Icon(Icons.add_rounded, size: 15),
                label: const Text(
                  'Item',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryBrown,
                  side: const BorderSide(color: AppTheme.borderWarm),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 16, color: AppTheme.borderWarm),
          ...visibleItems.map((it) {
            final isManual =
                it.stationKind == OrderItemStationKind.manualBrewLive;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppTheme.bgCream,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: AppTheme.borderWarm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${it.stationKind.emoji} ${it.quantity}x ${it.itemName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textDark,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: it.status.badgeColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          it.status.labelId,
                          style: TextStyle(
                            color: it.status.badgeColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (it.variantNotes != null && it.variantNotes!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      it.variantNotes!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  ValueListenableBuilder<int>(
                    valueListenable: clockNotifier,
                    builder: (_, nowMs, _) => Text(
                      it.etaDisplayLabel(nowMs),
                      style: TextStyle(
                        color: it.status == TableOrderItemStatus.readyToServe
                            ? const Color(0xFF16A34A)
                            : AppTheme.primaryBrown,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (!it.status.isTerminal)
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => onNextStatus(it),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryBrown,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              it.status == TableOrderItemStatus.readyToServe
                                  ? '✓ Diterima Tamu'
                                  : (it.status == TableOrderItemStatus.queued
                                      ? '▶ Mulai Proses'
                                      : '✅ Tandai Siap'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      if (it.hasCountdown) ...[
                        _miniStepBtn('-2m', () => onAdjustEta(it, -2)),
                        _miniStepBtn('+2m', () => onAdjustEta(it, 2)),
                      ],
                      if (isManual && !it.status.isTerminal)
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => onStartBrewItem(it),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDC2626),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              it.status == TableOrderItemStatus.brewingLive
                                  ? '🔴 Buka Timer Live'
                                  : '☕ Mulai Live Brew',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      if (!it.status.isTerminal)
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => onCancelItem(it),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            child: Icon(
                              CupertinoIcons.trash,
                              size: 14,
                              color: AppTheme.textMuted,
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
      ),
    );
  }

  Widget _miniStepBtn(String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.borderWarm),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppTheme.textDark,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
