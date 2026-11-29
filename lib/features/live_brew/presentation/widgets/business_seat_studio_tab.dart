import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../theme/app_theme.dart';
import '../../data/live_brew_v2_api_service.dart';
import '../../domain/live_brew_mirror_models.dart';
import '../controllers/live_brew_mirror_controller.dart';
import '../services/cafe_seat_qr_print_service.dart';
import 'add_table_order_item_sheet.dart';
import 'table_qr_control_sheet.dart';

/// Tab 3 (`QR Meja`): Interactive Table/Chair Directory + Compact Branding & Print Sheets.
class BusinessSeatStudioTab extends ConsumerStatefulWidget {
  final ValueChanged<CafeSeatModel>? onStartBrewForSeat;
  final ValueChanged<CafeSeatModel>? onManageOrderForSeat;

  const BusinessSeatStudioTab({
    super.key,
    this.onStartBrewForSeat,
    this.onManageOrderForSeat,
  });

  @override
  ConsumerState<BusinessSeatStudioTab> createState() =>
      _BusinessSeatStudioTabState();
}

class _BusinessSeatStudioTabState extends ConsumerState<BusinessSeatStudioTab> {
  final TextEditingController _slugCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _welcomeCtrl = TextEditingController();
  final TextEditingController _wifiSsidCtrl = TextEditingController();
  final TextEditingController _wifiPassCtrl = TextEditingController();
  final TextEditingController _singleSeatCtrl = TextEditingController();
  final TextEditingController _prefixCtrl = TextEditingController(text: 'Meja');
  final TextEditingController _startNumCtrl = TextEditingController(text: '1');
  final TextEditingController _endNumCtrl = TextEditingController(text: '6');
  final TextEditingController _zoneCtrl =
      TextEditingController(text: 'Slow Bar Lantai 1');

  CafeSeatKind _seatKind = CafeSeatKind.meja;
  bool _hydrated = false;

  @override
  void dispose() {
    _slugCtrl.dispose();
    _nameCtrl.dispose();
    _welcomeCtrl.dispose();
    _wifiSsidCtrl.dispose();
    _wifiPassCtrl.dispose();
    _singleSeatCtrl.dispose();
    _prefixCtrl.dispose();
    _startNumCtrl.dispose();
    _endNumCtrl.dispose();
    _zoneCtrl.dispose();
    super.dispose();
  }

  void _hydrateFromBranding(BusinessBrandingModel? b) {
    if (_hydrated || b == null) return;
    _hydrated = true;
    _slugCtrl.text = b.cafeSlug;
    _nameCtrl.text = b.cafeDisplayName;
    _welcomeCtrl.text = b.welcomeMessage;
    _wifiSsidCtrl.text = b.wifiSsid ?? '';
    _wifiPassCtrl.text = b.wifiPassword ?? '';
  }

  void _openEditBrandingSheet(LiveBrewMirrorController ctrl) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Consumer(
        builder: (_, innerRef, _) {
          final st = innerRef.watch(liveBrewMirrorProvider);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              14,
              18,
              22 + MediaQuery.of(ctx).viewInsets.bottom,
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
                  const Text(
                    'Edit Branding Kafe & Wi-Fi',
                    style: TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameCtrl,
                    style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
                    decoration: _input('Nama Kafe (cth. Kopi Senja Slow Bar)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _slugCtrl,
                    style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
                    decoration: _input('Slug URL (cth. kopi-senja)'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _wifiSsidCtrl,
                          style: const TextStyle(color: AppTheme.textDark, fontSize: 12.5),
                          decoration: _input('Nama Wi-Fi'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _wifiPassCtrl,
                          style: const TextStyle(color: AppTheme.textDark, fontSize: 12.5),
                          decoration: _input('Password Wi-Fi'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _welcomeCtrl,
                    style: const TextStyle(color: AppTheme.textDark, fontSize: 12.5),
                    decoration: _input('Pesan Sambutan Pelanggan'),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: st.isSavingBranding
                          ? null
                          : () async {
                              final saved = await ctrl.saveCafeBranding(
                                cafeSlug: _slugCtrl.text.trim(),
                                cafeDisplayName: _nameCtrl.text.trim(),
                                primaryColorHex: '#5D3A1A',
                                accentColorHex: '#D4A373',
                                welcomeMessage: _welcomeCtrl.text.trim().isEmpty
                                    ? 'Selamat menikmati seduhan spesial kami!'
                                    : _welcomeCtrl.text.trim(),
                                wifiSsid: _wifiSsidCtrl.text.trim().isEmpty
                                    ? null
                                    : _wifiSsidCtrl.text.trim(),
                                wifiPassword: _wifiPassCtrl.text.trim().isEmpty
                                    ? null
                                    : _wifiPassCtrl.text.trim(),
                              );
                              if (!ctx.mounted) return;
                              if (saved != null) {
                                Navigator.pop(ctx);
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    content: Text('Branding kafe berhasil diperbarui!'),
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryBrown,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: st.isSavingBranding
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Simpan Branding Kafe',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openCreateSeatSheet(LiveBrewMirrorController ctrl) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (_, setModalState) => Consumer(
          builder: (_, innerRef, _) {
            final st = innerRef.watch(liveBrewMirrorProvider);
            return Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                14,
                18,
                22 + MediaQuery.of(ctx).viewInsets.bottom,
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
                    const Text(
                      'Tambah / Generate QR Meja',
                      style: TextStyle(
                        color: AppTheme.textDark,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _singleSeatCtrl,
                            style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
                            decoration: _input('Tambah 1 Meja (cth. VIP 01)'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: st.isGeneratingSeats
                              ? null
                              : () async {
                                  final label = _singleSeatCtrl.text.trim();
                                  if (label.isEmpty) return;
                                  final c = await ctrl.createSingleSeat(
                                    seatLabel: label,
                                    kind: _seatKind,
                                    zoneArea: _zoneCtrl.text.trim(),
                                  );
                                  if (c != null && ctx.mounted) {
                                    _singleSeatCtrl.clear();
                                    Navigator.pop(ctx);
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: const Text(
                            'Tambah',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: AppTheme.borderWarm),
                    ),
                    const Text(
                      'Generate Massal Sekaligus',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _prefixCtrl,
                            style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
                            decoration: _input('Awalan'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _startNumCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
                            decoration: _input('Dari'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _endNumCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
                            decoration: _input('Sampai'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<CafeSeatKind>(
                            initialValue: _seatKind,
                            dropdownColor: Colors.white,
                            style: const TextStyle(color: AppTheme.textDark, fontSize: 12.5),
                            decoration: _input('Tipe'),
                            items: CafeSeatKind.values
                                .map(
                                  (k) => DropdownMenuItem(
                                    value: k,
                                    child: Text(k.labelId),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setModalState(() => _seatKind = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _zoneCtrl,
                            style: const TextStyle(color: AppTheme.textDark, fontSize: 12.5),
                            decoration: _input('Zona / Area'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: st.isGeneratingSeats
                            ? null
                            : () async {
                                final start = int.tryParse(_startNumCtrl.text) ?? 1;
                                final end = int.tryParse(_endNumCtrl.text) ?? start;
                                final list = await ctrl.generateBatchSeats(
                                  prefix: _prefixCtrl.text.trim().isEmpty
                                      ? 'Meja'
                                      : _prefixCtrl.text.trim(),
                                  startNumber: start,
                                  endNumber: end,
                                  kind: _seatKind,
                                  zoneArea: _zoneCtrl.text.trim(),
                                  capacityPersons:
                                      _seatKind == CafeSeatKind.kursiBar ? 1 : 2,
                                );
                                if (list.isNotEmpty && ctx.mounted) {
                                  Navigator.pop(ctx);
                                }
                              },
                        icon: const Icon(CupertinoIcons.add_circled_solid, size: 17),
                        label: const Text(
                          'Buat Barcode Massal',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryBrown,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openPrintDialog(
    BusinessBrandingModel branding,
    List<CafeSeatModel> targetSeats,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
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
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Cetak Barcode (${targetSeats.length} Meja)',
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            ...SeatQrPrintLayout.values.map(
              (layout) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: ListTile(
                  leading: const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: AppTheme.primaryBrown,
                  ),
                  title: Text(
                    layout.label,
                    style: const TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(
                      CupertinoIcons.share,
                      color: AppTheme.primaryBrown,
                      size: 18,
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      CafeSeatQrPrintService.sharePdfFile(
                        branding: branding,
                        seats: targetSeats,
                        layout: layout,
                      );
                    },
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    CafeSeatQrPrintService.openNativePdfPrintDialog(
                      branding: branding,
                      seats: targetSeats,
                      layout: layout,
                    );
                  },
                ),
              ),
            ),
            if (targetSeats.isNotEmpty)
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: ListTile(
                  leading: const Icon(
                    Icons.print_rounded,
                    color: Color(0xFF16A34A),
                  ),
                  title: const Text(
                    'Printer Thermal Bluetooth (58mm/80mm)',
                    style: TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _openThermalBluetoothPicker(branding, targetSeats.first);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openThermalBluetoothPicker(
    BusinessBrandingModel branding,
    CafeSeatModel seat,
  ) async {
    final printers = await CafeSeatQrPrintService.scanPairedThermalPrinters();
    if (!mounted) return;
    if (printers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Belum ada printer thermal Bluetooth yang ter-pair.'),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Pilih Printer Thermal Bluetooth',
            style: TextStyle(
              color: AppTheme.textDark,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          ...printers.map(
            (p) => Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppTheme.borderWarm),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.bluetooth_connected,
                  color: Color(0xFF16A34A),
                ),
                title: Text(
                  p.name,
                  style: const TextStyle(
                    color: AppTheme.textDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  p.macAdress,
                  style: const TextStyle(color: AppTheme.textMuted),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok =
                      await CafeSeatQrPrintService.printSeatQrToThermalBluetooth(
                    macAddress: p.macAdress,
                    branding: branding,
                    seat: seat,
                  );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text(
                        ok
                            ? 'QR ${seat.seatLabel} berhasil dicetak!'
                            : 'Gagal terhubung ke printer thermal.',
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(liveBrewMirrorProvider);
    final ctrl = ref.read(liveBrewMirrorProvider.notifier);
    _hydrateFromBranding(state.branding);

    if (!state.isBusinessUser) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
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
                  CupertinoIcons.building_2_fill,
                  color: AppTheme.primaryBrown,
                  size: 40,
                ),
                SizedBox(height: 12),
                Text(
                  'Studio Barcode Meja & POS Sync (Akun Business)',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.textDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Upgrade ke Coffee Labs Business untuk membuat QR Meja kustom, mengatur pesanan meja secara live, cetak PDF Table Tent, & Printer Thermal.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final branding = state.branding ??
        BusinessBrandingModel(
          storeId: '',
          cafeSlug: _slugCtrl.text.isEmpty ? 'coffee-labs-bar' : _slugCtrl.text,
          cafeDisplayName:
              _nameCtrl.text.isEmpty ? 'Coffee Labs Bar' : _nameCtrl.text,
        );

    return RefreshIndicator(
      color: AppTheme.primaryBrown,
      onRefresh: ctrl.loadBusinessStudio,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (state.studioError != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Text(
                state.studioError!,
                style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12),
              ),
            ),
          ],

          // Compact Branding Summary Header
          Container(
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
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: AppTheme.primaryBrown,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            branding.cafeDisplayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textDark,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'brewingcoffee.vercel.app/livebrew/${branding.cafeSlug}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.primaryBrown,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openEditBrandingSheet(ctrl),
                      icon: const Icon(Icons.settings_rounded, size: 15),
                      label: const Text(
                        'Branding',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryBrown,
                        side: const BorderSide(color: AppTheme.borderWarm),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _openCreateSeatSheet(ctrl),
                        icon: const Icon(CupertinoIcons.add_circled_solid, size: 16),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Tambah / Generate Meja',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryBrown,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                    ),
                    if (state.seats.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _openPrintDialog(branding, state.seats),
                        icon: const Icon(Icons.print_rounded, size: 16),
                        label: const Text(
                          'Cetak',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primaryBrown,
                          side: const BorderSide(color: AppTheme.primaryBrown),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Text(
            'DAFTAR MEJA & KURSI (${state.seats.length}) — KETUK UNTUK ATUR',
            style: const TextStyle(
              color: AppTheme.textMuted,
              fontSize: 10.8,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),

          if (state.seats.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.borderWarm),
              ),
              child: const Text(
                'Belum ada QR Meja. Ketuk "Tambah / Generate Meja" untuk membuat barcode meja & kursi bar Anda.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
            )
          else
            ...state.seats.map((seat) {
              final seatUrl = LiveBrewV2ApiService.normalizePublicShareUrl(
                seat.brandedUrl,
              );
              final isLive = seat.activeLiveSessionId != null;
              final hasItems = seat.activeItemsCount > 0;
              final badgeColor = isLive
                  ? const Color(0xFFDC2626)
                  : (hasItems
                      ? const Color(0xFFEA580C)
                      : const Color(0xFF16A34A));
              final badgeLabel = isLive
                  ? '🔴 Live Brewing'
                  : (hasItems
                      ? '🍽️ ${seat.activeItemsCount} Item'
                      : '🟢 Kosong');

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => TableQrControlSheet.show(
                    context,
                    branding: branding,
                    seat: seat,
                    onAddOrManageOrder: () async {
                      if (widget.onManageOrderForSeat != null &&
                          seat.activeItemsCount > 0) {
                        widget.onManageOrderForSeat!(seat);
                        return;
                      }
                      await AddTableOrderItemSheet.show(
                        context,
                        initialSeatId: seat.id,
                        lockSeat: true,
                      );
                    },
                    onStartLiveBrew: () => widget.onStartBrewForSeat?.call(seat),
                    onPrintQr: () => _openPrintDialog(branding, [seat]),
                    onClearTable: () => ctrl.clearSeatWorkspace(seat.id),
                    onDeleteTable: () => ctrl.deleteSeat(seat.id),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderWarm),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.borderWarm),
                          ),
                          child: QrImageView(data: seatUrl, size: 54),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      seat.seatLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.textDark,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      badgeLabel,
                                      style: TextStyle(
                                        color: badgeColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${seat.zoneArea} · Ketuk untuk set pesanan & aksi',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppTheme.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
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
