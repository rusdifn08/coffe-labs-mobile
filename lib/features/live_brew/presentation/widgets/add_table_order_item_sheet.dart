import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/live_brew_mirror_models.dart';
import '../../domain/table_order_models.dart';
import '../controllers/live_brew_mirror_controller.dart';

class AddTableOrderItemSheet extends ConsumerStatefulWidget {
  final String? initialSeatId;
  final String? initialCustomerName;
  final bool lockSeat;

  const AddTableOrderItemSheet({
    super.key,
    this.initialSeatId,
    this.initialCustomerName,
    this.lockSeat = false,
  });

  static Future<bool?> show(
    BuildContext context, {
    String? initialSeatId,
    String? initialCustomerName,
    bool lockSeat = false,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTableOrderItemSheet(
        initialSeatId: initialSeatId,
        initialCustomerName: initialCustomerName,
        lockSeat: lockSeat,
      ),
    );
  }

  @override
  ConsumerState<AddTableOrderItemSheet> createState() =>
      _AddTableOrderItemSheetState();
}

class _AddTableOrderItemSheetState
    extends ConsumerState<AddTableOrderItemSheet> {
  static const Map<OrderItemStationKind, List<String>> _presets = {
    OrderItemStationKind.kitchenFood: [
      'Truffle Carbonara',
      'Nasi Goreng Kampung',
      'Chicken Katsu',
      'French Fries',
    ],
    OrderItemStationKind.pastryBakery: [
      'Butter Croissant',
      'Pain au Chocolat',
      'Burnt Cheesecake',
    ],
    OrderItemStationKind.barDrink: [
      'Iced Oat Latte',
      'Cappuccino',
      'Matcha Latte',
      'Iced Americano',
    ],
    OrderItemStationKind.manualBrewLive: [
      'V60 Single Origin',
      'Kalita Wave Pour Over',
      'Japanese Iced V60',
      'Origami Pour Over',
    ],
  };

  static const List<int> _etaOptions = [3, 5, 10, 15, 20];

  final TextEditingController _customerCtrl = TextEditingController();
  final TextEditingController _itemNameCtrl = TextEditingController();
  final TextEditingController _notesCtrl = TextEditingController();

  String? _selectedSeatId;
  OrderItemStationKind _station = OrderItemStationKind.kitchenFood;
  int _qty = 1;
  int _etaMinutes = 10;
  bool _startProcessingImmediately = true;

  @override
  void initState() {
    super.initState();
    _selectedSeatId = widget.initialSeatId;
    _customerCtrl.text = widget.initialCustomerName ?? 'Tamu';
  }

  @override
  void dispose() {
    _customerCtrl.dispose();
    _itemNameCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  TableOrderItemStatus get _initialStatus {
    if (!_startProcessingImmediately) return TableOrderItemStatus.queued;
    switch (_station) {
      case OrderItemStationKind.kitchenFood:
        return TableOrderItemStatus.cooking;
      case OrderItemStationKind.pastryBakery:
      case OrderItemStationKind.barDrink:
        return TableOrderItemStatus.preparing;
      case OrderItemStationKind.manualBrewLive:
        return TableOrderItemStatus.queued;
    }
  }

  Future<void> _submit() async {
    final state = ref.read(liveBrewMirrorProvider);
    final ctrl = ref.read(liveBrewMirrorProvider.notifier);
    final seatId = _selectedSeatId ??
        (state.seats.isNotEmpty ? state.seats.first.id : null);
    if (seatId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Buat minimal 1 QR Meja terlebih dahulu di tab QR Meja.'),
        ),
      );
      return;
    }

    final itemName = _itemNameCtrl.text.trim();
    if (itemName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Masukkan atau pilih nama menu pesanan terlebih dahulu.'),
        ),
      );
      return;
    }

    final res = await ctrl.addOrderItemsToSeat(
      seatId: seatId,
      customerName: _customerCtrl.text.trim().isEmpty
          ? 'Tamu'
          : _customerCtrl.text.trim(),
      items: [
        {
          'station_kind': _station.apiValue,
          'item_name': itemName,
          'quantity': _qty,
          if (_notesCtrl.text.trim().isNotEmpty)
            'variant_notes': _notesCtrl.text.trim(),
          'estimated_minutes': _etaMinutes,
          'initial_status': _initialStatus.apiValue,
        },
      ],
    );
    if (!mounted) return;
    if (res != null) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(liveBrewMirrorProvider);
    final seats = state.seats;
    final effectiveSeatId =
        _selectedSeatId ?? (seats.isNotEmpty ? seats.first.id : null);
    final currentPresets = _presets[_station] ?? const [];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(
        18,
        12,
        18,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.bgCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.borderWarm,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Tambah Pesanan Meja',
                    style: TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    CupertinoIcons.xmark_circle_fill,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Seat + Customer row
            Row(
              children: [
                if (seats.isNotEmpty)
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: seats.any((s) => s.id == effectiveSeatId)
                          ? effectiveSeatId
                          : seats.first.id,
                      dropdownColor: Colors.white,
                      style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
                      decoration: _input('Pilih Meja / Kursi'),
                      items: seats
                          .map(
                            (CafeSeatModel s) => DropdownMenuItem<String>(
                              value: s.id,
                              child: Text(
                                s.seatLabel,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: widget.lockSeat
                          ? null
                          : (v) => setState(() => _selectedSeatId = v),
                    ),
                  ),
                if (seats.isNotEmpty) const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _customerCtrl,
                    style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
                    decoration: _input('Nama Tamu'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Station Category Selector
            const Text(
              'Kategori Stasiun',
              style: TextStyle(
                color: AppTheme.textDark,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: OrderItemStationKind.values.map((st) {
                final active = _station == st;
                return ChoiceChip(
                  label: Text(
                    '${st.emoji} ${st.labelId}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : AppTheme.textDark,
                    ),
                  ),
                  selected: active,
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: AppTheme.primaryBrown,
                  side: BorderSide(
                    color: active ? AppTheme.primaryBrown : AppTheme.borderWarm,
                  ),
                  onSelected: (_) {
                    setState(() {
                      _station = st;
                      _etaMinutes = st.defaultEtaMinutes;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Quick Menu Presets + Custom Input
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: currentPresets
                  .map(
                    (preset) => ActionChip(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppTheme.borderWarm),
                      label: Text(
                        preset,
                        style: const TextStyle(
                          color: AppTheme.primaryBrown,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () => setState(() => _itemNameCtrl.text = preset),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _itemNameCtrl,
                    style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
                    decoration: _input('Nama Menu (makanan / minuman / seduhan)'),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: AppTheme.borderWarm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 36),
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.remove, size: 16),
                        onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                      ),
                      Text(
                        '$_qty',
                        style: const TextStyle(
                          color: AppTheme.textDark,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 36),
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.add, size: 16),
                        onPressed: () => setState(() => _qty++),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesCtrl,
              style: const TextStyle(color: AppTheme.textDark, fontSize: 12.5),
              decoration: _input('Catatan / Varian (cth. Oat Milk, Less Ice)'),
            ),
            const SizedBox(height: 12),

            // 1-Tap ETA Presets
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Estimasi Selesai (Menit)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _startProcessingImmediately,
                      activeColor: AppTheme.primaryBrown,
                      visualDensity: VisualDensity.compact,
                      onChanged: (v) => setState(
                        () => _startProcessingImmediately = v ?? true,
                      ),
                    ),
                    const Text(
                      'Langsung Proses',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _etaOptions.map((m) {
                final sel = _etaMinutes == m;
                return ChoiceChip(
                  label: Text(
                    '$m mnt',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: sel ? Colors.white : AppTheme.textDark,
                    ),
                  ),
                  selected: sel,
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: const Color(0xFFEA580C),
                  side: BorderSide(
                    color: sel ? const Color(0xFFEA580C) : AppTheme.borderWarm,
                  ),
                  onSelected: (_) => setState(() => _etaMinutes = m),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: state.isMutatingOrder ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBrown,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (state.isMutatingOrder)
                      const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    else
                      const Icon(Icons.send_rounded, size: 18),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'Kirim ke Dapur / Bar & Meja Live',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _input(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 11.5),
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: AppTheme.borderWarm),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(color: AppTheme.primaryBrown, width: 1.4),
      ),
    );
  }
}
