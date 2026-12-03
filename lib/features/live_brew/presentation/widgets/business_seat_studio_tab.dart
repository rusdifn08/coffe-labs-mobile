import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/qr_export/unified_qr_print_models.dart';
import '../../../../core/qr_export/unified_qr_print_widgets.dart';
import '../../../../theme/app_theme.dart';
import '../../../admin_control/controllers/system_control_sync_controller.dart';
import '../../../admin_control/models/admin_control_models.dart';
import '../../data/live_brew_v2_api_service.dart';
import '../../domain/live_brew_mirror_models.dart';
import '../controllers/live_brew_mirror_controller.dart';
import '../services/cafe_seat_qr_print_service.dart';
import 'add_table_order_item_sheet.dart';
import 'live_brew_tier_gate_card.dart';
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
  String _selectedZoneFilter = 'Semua';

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
    final previewBoundaryKey = GlobalKey();
    final safeSeats = targetSeats;
    final previewSeat = safeSeats.isNotEmpty
        ? safeSeats.first
        : CafeSeatModel(
            id: 'preview-meja-01',
            storeId: branding.cafeSlug,
            seatKind: CafeSeatKind.meja,
            seatLabel: 'Meja 01',
            seatSlug: 'meja-01',
            zoneArea: 'Slow Bar',
            capacityPersons: 2,
            numericFallbackCode: '000001',
            brandedUrl:
                'https://brewingcoffee.vercel.app/b/${branding.cafeSlug}/meja-01',
            deepLinkUrl: 'coffeelabs://livebrew/${branding.cafeSlug}/meja-01',
          );
    var exporting = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, modalRef, _) {
          final printConfig = modalRef.watch(unifiedQrPrintProvider);
          final a4Plan = printConfig.impositionPlan(SheetPaperFormat.a4);
          final a3Plan = printConfig.impositionPlan(SheetPaperFormat.a3Plus);

          return StatefulBuilder(
            builder: (ctx, setModalState) {
              Future<void> runSavePng({bool shareOnly = false}) async {
                final messenger = ScaffoldMessenger.of(context);
                setModalState(() => exporting = true);
                try {
                  if (shareOnly) {
                    await CafeSeatQrPrintService.shareSeatPng300Dpi(
                      boundaryKey: previewBoundaryKey,
                      branding: branding,
                      seat: previewSeat,
                      config: printConfig,
                    );
                  } else {
                    final msg = await CafeSeatQrPrintService.saveSeatPng300Dpi(
                      boundaryKey: previewBoundaryKey,
                      branding: branding,
                      seat: previewSeat,
                      config: printConfig,
                    );
                    if (ctx.mounted) {
                      messenger.showSnackBar(SnackBar(content: Text(msg)));
                    }
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    messenger.showSnackBar(
                      SnackBar(content: Text('Gagal ekspor PNG: $e')),
                    );
                  }
                } finally {
                  if (ctx.mounted) setModalState(() => exporting = false);
                }
              }

              Future<void> runPdfPrint({
                SheetPaperFormat? sheetPaper,
                List<CafeSeatModel>? overrideSeats,
              }) async {
                final messenger = ScaffoldMessenger.of(context);
                setModalState(() => exporting = true);
                try {
                  await CafeSeatQrPrintService.openNativePdfPrintDialog(
                    branding: branding,
                    seats: overrideSeats ?? safeSeats,
                    layout: sheetPaper == SheetPaperFormat.a4
                        ? SeatQrPrintLayout.a4MultiGrid
                        : SeatQrPrintLayout.tableTentA6,
                    printConfig: printConfig,
                    sheetPaper: sheetPaper,
                  );
                } catch (e) {
                  if (ctx.mounted) {
                    messenger.showSnackBar(
                      SnackBar(content: Text('Gagal cetak PDF: $e')),
                    );
                  }
                } finally {
                  if (ctx.mounted) setModalState(() => exporting = false);
                }
              }

              void openAllExportSheet() {
                UnifiedQrExportSheet.show(
                  ctx,
                  studioTitle: 'Live Brew (${safeSeats.length} Meja)',
                  config: printConfig,
                  batchItemCount: safeSeats.isEmpty ? 1 : safeSeats.length,
                  showThermalOption: safeSeats.isNotEmpty,
                  onOpenThermal: () {
                    Navigator.pop(ctx);
                    _openThermalBluetoothPicker(branding, safeSeats.first);
                  },
                  onSelectChoice: (choice) async {
                    switch (choice) {
                      case UnifiedQrExportChoice.savePng300Dpi:
                        await runSavePng(shareOnly: false);
                        break;
                      case UnifiedQrExportChoice.sharePng300Dpi:
                        await runSavePng(shareOnly: true);
                        break;
                      case UnifiedQrExportChoice.singleExactPdf:
                        await runPdfPrint(overrideSeats: [previewSeat]);
                        break;
                      case UnifiedQrExportChoice.batchAllPdf:
                        await runPdfPrint(overrideSeats: safeSeats);
                        break;
                      case UnifiedQrExportChoice.sheetA4Pdf:
                        await runPdfPrint(sheetPaper: SheetPaperFormat.a4);
                        break;
                      case UnifiedQrExportChoice.sheetA3PlusPdf:
                        await runPdfPrint(sheetPaper: SheetPaperFormat.a3Plus);
                        break;
                      case UnifiedQrExportChoice.directPrintPdf:
                        await runPdfPrint();
                        break;
                      case UnifiedQrExportChoice.thermalBluetooth:
                        if (safeSeats.isNotEmpty) {
                          Navigator.pop(ctx);
                          await _openThermalBluetoothPicker(
                            branding,
                            safeSeats.first,
                          );
                        }
                        break;
                    }
                  },
                );
              }

              return ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.9,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Cetak & Export QR Live Brew (${safeSeats.length} Meja)',
                              style: const TextStyle(
                                color: AppTheme.textDark,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.borderWarm),
                        ),
                        child: Center(
                          child: RepaintBoundary(
                            key: previewBoundaryKey,
                            child: LiveBrewPrintableSeatCard(
                              branding: branding,
                              seat: previewSeat,
                              config: printConfig,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      UnifiedQrSizePanel(
                        config: printConfig,
                        presetKeyPrefix: 'live_brew_qr_size_',
                        onSelectPreset: (p) => modalRef
                            .read(unifiedQrPrintProvider.notifier)
                            .selectPreset(p),
                        onApplyCustomCm: (wCm, hCm) => modalRef
                            .read(unifiedQrPrintProvider.notifier)
                            .setCustomSizeCm(widthCm: wCm, heightCm: hCm),
                        onSwapOrientation: () => modalRef
                            .read(unifiedQrPrintProvider.notifier)
                            .swapOrientation(),
                        onToggleBleedCrop: (v) => modalRef
                            .read(unifiedQrPrintProvider.notifier)
                            .setBleedAndCropMarks(v),
                      ),
                      const SizedBox(height: 10),
                      UnifiedQrExportActionBar(
                        busy: exporting,
                        pngButtonKey: const Key('live_brew_export_png_btn'),
                        pdfButtonKey: const Key('live_brew_export_pdf_btn'),
                        onSavePng: () => runSavePng(shareOnly: false),
                        onSharePng: () => runSavePng(shareOnly: true),
                        onOpenPdfExport: openAllExportSheet,
                        onDirectPrint: () => runPdfPrint(),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: exporting
                                ? null
                                : () => runPdfPrint(
                                      overrideSeats: [previewSeat],
                                    ),
                            icon: const Icon(
                              Icons.crop_portrait_rounded,
                              size: 16,
                            ),
                            label: Text(
                              'PDF ${printConfig.formattedDimensionsCm}',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: exporting
                                ? null
                                : () => runPdfPrint(
                                      sheetPaper: SheetPaperFormat.a4,
                                    ),
                            icon: const Icon(Icons.grid_view_rounded, size: 16),
                            label: Text(
                              'A4 (${a4Plan.totalCount}/lbr)',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: exporting
                                ? null
                                : () => runPdfPrint(
                                      sheetPaper: SheetPaperFormat.a3Plus,
                                    ),
                            icon: const Icon(
                              Icons.view_module_rounded,
                              size: 16,
                            ),
                            label: Text(
                              'A3+ (${a3Plan.totalCount}/lbr)',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                          if (safeSeats.isNotEmpty)
                            OutlinedButton.icon(
                              onPressed: exporting
                                  ? null
                                  : () async {
                                      Navigator.pop(ctx);
                                      await _openThermalBluetoothPicker(
                                        branding,
                                        safeSeats.first,
                                      );
                                    },
                              icon: const Icon(
                                Icons.receipt_long_rounded,
                                size: 16,
                                color: Color(0xFF16A34A),
                              ),
                              label: const Text(
                                'Thermal 58/80mm',
                                style: TextStyle(fontSize: 11.5),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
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
      final lbCfg = ref.watch(liveBrewControlProvider);
      final tierLabel = LiveBrewAccessConfig.requiredTierLabel(
        lbCfg.tableQrStudioMinTier,
      );
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: LiveBrewTierGateCard(
            title: 'Studio Barcode Meja & POS Sync ($tierLabel)',
            defaultDescription:
                'Aktifkan Coffee Labs $tierLabel untuk membuat QR Meja kustom, mengatur pesanan meja secara live, cetak PDF Table Tent, & Printer Thermal.',
            requiredTierLabel: tierLabel,
            recommendedUpgradeTier: LiveBrewAccessConfig.recommendedUpgradeTier(
              lbCfg.tableQrStudioMinTier,
            ),
            isDisabledGlobally: !lbCfg.isLiveBrewEnabled,
            customMessage: lbCfg.customUpsellMessage,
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

          // Responsive Branding & Action Command Header (Portrait stacked / Landscape single-row)
          LayoutBuilder(
            builder: (context, headerBox) {
              final isLandscapeHeader = headerBox.maxWidth >= 750;
              final brandIdentity = Row(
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
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                branding.cafeDisplayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textDark,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (state.seats.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF4EDE4),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: AppTheme.borderWarm),
                                ),
                                child: Text(
                                  '${state.seats.length} Meja',
                                  style: const TextStyle(
                                    color: AppTheme.primaryBrown,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ],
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
                ],
              );

              final brandingBtn = OutlinedButton.icon(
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
                    horizontal: 11,
                    vertical: 9,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              );

              final generateBtn = ElevatedButton.icon(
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              );

              final printBtn = state.seats.isNotEmpty
                  ? OutlinedButton.icon(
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
                    )
                  : null;

              return Container(
                key: const Key('qr_meja_header_card'),
                padding: EdgeInsets.symmetric(
                  horizontal: isLandscapeHeader ? 16 : 14,
                  vertical: isLandscapeHeader ? 12 : 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: isLandscapeHeader
                    ? Row(
                        children: [
                          Expanded(child: brandIdentity),
                          const SizedBox(width: 12),
                          brandingBtn,
                          const SizedBox(width: 8),
                          generateBtn,
                          if (printBtn != null) ...[
                            const SizedBox(width: 8),
                            printBtn,
                          ],
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: brandIdentity),
                              const SizedBox(width: 8),
                              brandingBtn,
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: generateBtn),
                              if (printBtn != null) ...[
                                const SizedBox(width: 8),
                                printBtn,
                              ],
                            ],
                          ),
                        ],
                      ),
              );
            },
          ),
          const SizedBox(height: 12),

          Builder(
            builder: (context) {
              final zones = <String>['Semua'];
              for (final s in state.seats) {
                final z = s.zoneArea.trim();
                if (z.isNotEmpty && !zones.contains(z)) {
                  zones.add(z);
                }
              }
              final activeZone = zones.contains(_selectedZoneFilter)
                  ? _selectedZoneFilter
                  : 'Semua';
              final filteredSeats = activeZone == 'Semua'
                  ? state.seats
                  : state.seats
                      .where((s) => s.zoneArea.trim() == activeZone)
                      .toList();
              final currentPrintCfg = ref.watch(unifiedQrPrintProvider);
              final a4PerSheet =
                  currentPrintCfg.impositionPlan(SheetPaperFormat.a4).totalCount;
              final seatsForCustomPrint =
                  filteredSeats.isNotEmpty ? filteredSeats : state.seats;

              final sizeMetaBadge = Container(
                key: const Key('live_brew_size_meta_badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F1EB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFDDD2C6)),
                ),
                child: Text(
                  '${currentPrintCfg.formattedDimensionsCm} • $a4PerSheet/A4',
                  style: const TextStyle(
                    color: AppTheme.primaryBrown,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              );

              final sizeStripWidget = UnifiedQrQuickSizeStrip(
                key: const Key('live_brew_quick_size_bar'),
                config: currentPrintCfg,
                keyPrefix: 'live_brew_quick_',
                showExtendedPresets: true,
                onSelectPreset: (p) => ref
                    .read(unifiedQrPrintProvider.notifier)
                    .selectPreset(p),
                onSwapOrientation: () => ref
                    .read(unifiedQrPrintProvider.notifier)
                    .swapOrientation(),
                onOpenCustomSize: () =>
                    _openPrintDialog(branding, seatsForCustomPrint),
              );

              return LayoutBuilder(
                builder: (context, studioBox) {
                  final isLandscapeStudio = studioBox.maxWidth >= 750;
                  final sizeToolbarCard = Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderWarm),
                    ),
                    child: isLandscapeStudio
                        ? Row(
                            children: [
                              Expanded(child: sizeStripWidget),
                              const SizedBox(width: 8),
                              sizeMetaBadge,
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              sizeStripWidget,
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [sizeMetaBadge],
                              ),
                            ],
                          ),
                  );

                  final zoneChipsStrip = zones.length > 1
                      ? SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: zones.map((zone) {
                              final selected = zone == activeZone;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  key: Key('qr_meja_zone_chip_$zone'),
                                  label: Text(zone),
                                  selected: selected,
                                  onSelected: (_) =>
                                      setState(() => _selectedZoneFilter = zone),
                                  selectedColor: const Color(0xFF15803D),
                                  labelStyle: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? Colors.white
                                        : AppTheme.textDark,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              );
                            }).toList(),
                          ),
                        )
                      : null;

                  final cols = studioBox.maxWidth >= 1120
                      ? 4
                      : (studioBox.maxWidth >= 750 ? 3 : 2);
                  final extent = studioBox.maxWidth >= 1120
                      ? 250.0
                      : (studioBox.maxWidth >= 750 ? 256.0 : 246.0);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isLandscapeStudio && zoneChipsStrip != null)
                        Row(
                          key: const Key('qr_meja_landscape_toolbar'),
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(flex: 2, child: zoneChipsStrip),
                            const SizedBox(width: 10),
                            Expanded(flex: 4, child: sizeToolbarCard),
                          ],
                        )
                      else ...[
                        sizeToolbarCard,
                        if (zoneChipsStrip != null) ...[
                          const SizedBox(height: 8),
                          zoneChipsStrip,
                        ],
                      ],
                      const SizedBox(height: 10),
                      if (filteredSeats.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.borderWarm),
                          ),
                          child: const Text(
                            'Belum ada QR Meja di zona ini. Ketuk "Tambah / Generate Meja" untuk membuat barcode meja & kursi bar Anda.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        )
                      else
                        GridView.builder(
                          key: const Key('qr_meja_grid_view'),
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredSeats.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            mainAxisExtent: extent,
                          ),
                          itemBuilder: (context, index) {
                            final seat = filteredSeats[index];
                            return _buildSeatGridCard(
                              context,
                              branding: branding,
                              seat: seat,
                              ctrl: ctrl,
                            );
                          },
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSeatGridCard(
    BuildContext context, {
    required BusinessBrandingModel branding,
    required CafeSeatModel seat,
    required LiveBrewMirrorController ctrl,
  }) {
    final seatUrl = LiveBrewV2ApiService.normalizePublicShareUrl(
      seat.brandedUrl,
    );
    final isLive = seat.isLiveBrewingActive;
    final hasItems = seat.activeItemsCount > 0;
    final occupancy = seat.effectiveOccupancy;
    final parsed = seat.parsedDisplayLabel;
    final Color badgeColor = isLive
        ? const Color(0xFFDC2626)
        : (hasItems
            ? const Color(0xFFEA580C)
            : (occupancy == CafeSeatOccupancy.dipesan
                ? const Color(0xFFD97706)
                : (occupancy == CafeSeatOccupancy.terisi
                    ? const Color(0xFF2563EB)
                    : const Color(0xFF16A34A))));
    final String badgeLabel = isLive
        ? 'Live'
        : (hasItems
            ? '${seat.activeItemsCount} Item'
            : occupancy.labelId);

    void openSheet() {
      TableQrControlSheet.show(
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
        onChangeOccupancy: (next) =>
            ctrl.setSeatOccupancy(seatId: seat.id, occupancy: next),
      );
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('qr_meja_grid_card_${seat.id}'),
        borderRadius: BorderRadius.circular(16),
        hoverColor: const Color(0xFFECFDF5),
        onTap: openSheet,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isLive
                  ? const Color(0xFFDC2626).withValues(alpha: 0.45)
                  : (occupancy == CafeSeatOccupancy.dipesan
                      ? const Color(0xFFD97706).withValues(alpha: 0.45)
                      : AppTheme.borderWarm),
              width: (isLive || occupancy != CafeSeatOccupancy.tersedia)
                  ? 1.5
                  : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: badgeColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              badgeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: badgeColor,
                                fontSize: 9.8,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(26, 26),
                    ),
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 26,
                      height: 26,
                    ),
                    tooltip: 'Cetak QR Meja',
                    onPressed: () => _openPrintDialog(branding, [seat]),
                    icon: const Icon(
                      Icons.print_rounded,
                      size: 16,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final maxH = box.maxHeight - 8.0;
                    final maxWFrac = box.maxWidth * 0.47;
                    final rawQrSide = maxH < maxWFrac ? maxH : maxWFrac;
                    final qrSide = rawQrSide < 56.0
                        ? 56.0
                        : (rawQrSide > 118.0 ? 118.0 : rawQrSide);
                    final isWideCard = box.maxWidth >= 200;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: EdgeInsets.all(qrSide >= 84 ? 5 : 3.5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: const Color(0xFFEDE4D7)),
                          ),
                          child: QrImageView(
                            key: Key('qr_meja_qr_img_${seat.id}'),
                            data: seatUrl,
                            size: qrSide,
                          ),
                        ),
                        SizedBox(width: isWideCard ? 12 : 8),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: isWideCard ? 9 : 7,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.bgCream,
                                    borderRadius: BorderRadius.circular(7),
                                    border:
                                        Border.all(color: AppTheme.borderWarm),
                                  ),
                                  child: Text(
                                    parsed.prefix,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppTheme.primaryBrown,
                                      fontSize: isWideCard ? 11 : 9.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  parsed.number,
                                  key: Key('qr_meja_number_${seat.id}'),
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: AppTheme.textDark,
                                    fontWeight: FontWeight.w900,
                                    fontSize: parsed.hasNumber
                                        ? (isWideCard ? 44.0 : 30.0)
                                        : 16.0,
                                    height: 0.96,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              Container(
                key: Key('qr_meja_zone_label_${seat.id}'),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDF8F2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFF0E6D8),
                    width: 0.7,
                  ),
                ),
                child: Text(
                  seat.zoneArea,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 10.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 32,
                      child: FilledButton.icon(
                        key: Key('qr_meja_brew_btn_${seat.id}'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF15803D),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => widget.onStartBrewForSeat?.call(seat),
                        icon: const Icon(Icons.local_cafe_rounded, size: 14),
                        label: const Text(
                          'Brew',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    height: 32,
                    width: 34,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        side: const BorderSide(color: AppTheme.borderWarm),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: openSheet,
                      child: const Icon(
                        Icons.tune_rounded,
                        size: 15,
                        color: AppTheme.primaryBrown,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
