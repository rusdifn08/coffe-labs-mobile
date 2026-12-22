import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/qr_export/unified_qr_print_models.dart';
import '../../../../core/qr_export/unified_qr_print_widgets.dart';
import '../../../../models/subscription_plan.dart';
import '../../../../theme/app_theme.dart';
import '../../../business_pos/services/brand_logo_palette_service.dart';
import '../../../business_pos/widgets/business_module_bottom_nav_bar.dart';
import '../../../profile/widgets/subscription_checkout_sheet.dart';
import '../../../review_studio/presentation/controllers/review_studio_controller.dart';
import '../../../review_studio/presentation/widgets/radar_cafe_picker_sheet.dart';
import '../../data/table_qr_suite_pdf_exporter.dart';
import '../../domain/table_qr_suite_models.dart';
import '../controllers/table_qr_suite_controller.dart';
import '../widgets/all_in_one_table_qr_card.dart';

class AllInOneTableQrStudioScreen extends ConsumerStatefulWidget {
  final bool previewOnly;

  const AllInOneTableQrStudioScreen({
    super.key,
    this.previewOnly = false,
  });

  @override
  ConsumerState<AllInOneTableQrStudioScreen> createState() =>
      _AllInOneTableQrStudioScreenState();
}

class _AllInOneTableQrStudioScreenState
    extends ConsumerState<AllInOneTableQrStudioScreen> {
  final GlobalKey _cardBoundaryKey = GlobalKey();
  int _navIndex = 0;

  final _cafeNameCtrl = TextEditingController();
  final _cafeSlugCtrl = TextEditingController();
  final _taglineCtrl = TextEditingController();
  final _headlineCtrl = TextEditingController();
  final _footerCtrl = TextEditingController();
  final _wifiSsidCtrl = TextEditingController();
  final _wifiPassCtrl = TextEditingController();
  final _igCtrl = TextEditingController();

  final _liveBrewTitleCtrl = TextEditingController();
  final _liveBrewCaptionCtrl = TextEditingController();
  final _liveBrewUrlCtrl = TextEditingController();

  final _waiterTitleCtrl = TextEditingController();
  final _waiterCaptionCtrl = TextEditingController();
  final _waiterUrlCtrl = TextEditingController();

  final _reviewTitleCtrl = TextEditingController();
  final _reviewCaptionCtrl = TextEditingController();
  final _reviewUrlCtrl = TextEditingController();
  final _mapsUrlCtrl = TextEditingController();

  final _widthMmCtrl = TextEditingController();
  final _heightMmCtrl = TextEditingController();

  String? _syncedSig;

  static const List<Color> _accentSwatches = [
    Color(0xFFD4A373),
    Color(0xFF5C3A21),
    Color(0xFFC2410C),
    Color(0xFF1565C0),
    Color(0xFF047857),
    Color(0xFFB91C1C),
    Color(0xFF111827),
  ];

  @override
  void initState() {
    super.initState();
    _syncControllers(ref.read(tableQrSuiteProvider).config, force: true);
  }

  @override
  void dispose() {
    _cafeNameCtrl.dispose();
    _cafeSlugCtrl.dispose();
    _taglineCtrl.dispose();
    _headlineCtrl.dispose();
    _footerCtrl.dispose();
    _wifiSsidCtrl.dispose();
    _wifiPassCtrl.dispose();
    _igCtrl.dispose();
    _liveBrewTitleCtrl.dispose();
    _liveBrewCaptionCtrl.dispose();
    _liveBrewUrlCtrl.dispose();
    _waiterTitleCtrl.dispose();
    _waiterCaptionCtrl.dispose();
    _waiterUrlCtrl.dispose();
    _reviewTitleCtrl.dispose();
    _reviewCaptionCtrl.dispose();
    _reviewUrlCtrl.dispose();
    _mapsUrlCtrl.dispose();
    _widthMmCtrl.dispose();
    _heightMmCtrl.dispose();
    super.dispose();
  }

  void _syncControllers(TableQrSuiteConfig cfg, {bool force = false}) {
    final sig = '${cfg.cafeDisplayName}|${cfg.cafeSlug}|${cfg.sizePreset.code}|'
        '${cfg.widthMm}|${cfg.heightMm}|${cfg.googleReviewUrl}';
    if (!force && _syncedSig == sig) return;
    _syncedSig = sig;

    void setIfDiff(TextEditingController c, String val) {
      if (c.text != val) c.text = val;
    }

    setIfDiff(_cafeNameCtrl, cfg.cafeDisplayName);
    setIfDiff(_cafeSlugCtrl, cfg.cafeSlug);
    setIfDiff(_taglineCtrl, cfg.tagline);
    setIfDiff(_headlineCtrl, cfg.headlineText);
    setIfDiff(_footerCtrl, cfg.footerNote);
    setIfDiff(_wifiSsidCtrl, cfg.wifiSsid);
    setIfDiff(_wifiPassCtrl, cfg.wifiPassword);
    setIfDiff(_igCtrl, cfg.instagramHandle);

    setIfDiff(_liveBrewTitleCtrl, cfg.liveBrewTitle);
    setIfDiff(_liveBrewCaptionCtrl, cfg.liveBrewCaption);
    setIfDiff(_liveBrewUrlCtrl, cfg.liveBrewCustomUrlOverride ?? '');

    setIfDiff(_waiterTitleCtrl, cfg.waiterCallTitle);
    setIfDiff(_waiterCaptionCtrl, cfg.waiterCallCaption);
    setIfDiff(_waiterUrlCtrl, cfg.waiterCallCustomUrlOverride ?? '');

    setIfDiff(_reviewTitleCtrl, cfg.googleReviewTitle);
    setIfDiff(_reviewCaptionCtrl, cfg.googleReviewCaption);
    setIfDiff(_reviewUrlCtrl, cfg.googleReviewUrl);

    setIfDiff(_widthMmCtrl, cfg.widthMm.toStringAsFixed(0));
    setIfDiff(_heightMmCtrl, cfg.heightMm.toStringAsFixed(0));
  }

  void _showUpgradePrompt() {
    SubscriptionCheckoutSheet.show(
      context,
      plan: SubscriptionPlan.business,
    );
  }

  Future<void> _pickAndCompressLogo(TableQrSuiteController ctrl) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
      );
      if (picked == null || !mounted) return;
      final bytes = await picked.readAsBytes();
      await ctrl.setCompressedLogoFromRawBytes(bytes);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih logo: $e')),
      );
    }
  }

  Future<void> _openAddSeatDialog(TableQrSuiteController ctrl) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => const _AddSingleSeatDialog(),
    );
    if (result == null || !mounted) return;
    ctrl.addSeat(
      seatLabel: result['label'] ?? '',
      zoneArea: result['zone'] ?? 'Indoor',
    );
  }

  Future<void> _openBatchSeatsDialog(TableQrSuiteController ctrl) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _BatchSeatsGeneratorDialog(),
    );
    if (result == null || !mounted) return;
    ctrl.generateBatchSeats(
      prefix: result['prefix'] as String? ?? 'Meja',
      startNumber: result['start'] as int? ?? 1,
      count: result['count'] as int? ?? 10,
      zoneArea: result['zone'] as String? ?? 'Indoor',
    );
  }

  Future<void> _showExportSheet(
    TableQrSuiteConfig cfg,
    TableQrSuiteController ctrl,
  ) async {
    if (widget.previewOnly) {
      _showUpgradePrompt();
      return;
    }

    final a4 = cfg.a4ImpositionPlan();
    final a3 = cfg.a3PlusImpositionPlan();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Ekspor Cetak Studio QR 3-in-1',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${(cfg.widthMm / 10).toStringAsFixed(1)} × ${(cfg.heightMm / 10).toStringAsFixed(1)} cm '
                '(${cfg.widthMm.toStringAsFixed(0)} × ${cfg.heightMm.toStringAsFixed(0)} mm) • '
                '300 DPI: ${cfg.pixelWidth300Dpi}×${cfg.pixelHeight300Dpi} px • ${cfg.seats.length} meja',
                style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 14),
              _ExportOptionTile(
                icon: Icons.print_rounded,
                iconColor: AppTheme.primaryBrown,
                title: 'Cetak / PDF Meja Aktif (${cfg.activeSeat.seatLabel})',
                subtitle: '1 halaman PDF vektor presisi + bleed & crop mark',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _runPdfAction(
                    ctrl,
                    () async {
                      final bytes =
                          await TableQrSuitePdfExporter.buildExactSizePdf(cfg);
                      await TableQrSuitePdfExporter.printPdf(
                        bytes,
                        '3in1_${cfg.activeSeat.seatSlug}.pdf',
                      );
                    },
                  );
                },
              ),
              _ExportOptionTile(
                icon: Icons.collections_bookmark_rounded,
                iconColor: const Color(0xFF0F766E),
                title:
                    'PDF Batch Semua Meja (${cfg.seats.length} Halaman, 1 Template)',
                subtitle:
                    'Tiap halaman otomatis berganti nomor meja & QR Live Brew/Waiters',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _runPdfAction(
                    ctrl,
                    () async {
                      final bytes =
                          await TableQrSuitePdfExporter.buildExactSizePdf(
                        cfg,
                        seatsToExport: cfg.seats,
                      );
                      await TableQrSuitePdfExporter.sharePdf(
                        bytes,
                        'CaffeeLabs_3in1_Batch_${cfg.seats.length}_Meja.pdf',
                      );
                    },
                  );
                },
              ),
              _ExportOptionTile(
                icon: Icons.grid_view_rounded,
                iconColor: const Color(0xFF1565C0),
                title:
                    'Lembar Cetak A4 (${a4.totalCount} kartu/lembar)',
                subtitle:
                    'Auto-imposisi garis potong putus-putus siap print kantor/percetakan',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _runPdfAction(
                    ctrl,
                    () async {
                      final bytes = await TableQrSuitePdfExporter
                          .buildAutoImpositionSheetPdf(
                        cfg,
                        sheetFormat: SheetPaperFormat.a4,
                        seatsToPack: cfg.seats,
                      );
                      await TableQrSuitePdfExporter.sharePdf(
                        bytes,
                        'CaffeeLabs_3in1_Sheet_A4.pdf',
                      );
                    },
                  );
                },
              ),
              _ExportOptionTile(
                icon: Icons.layers_rounded,
                iconColor: const Color(0xFFC2410C),
                title:
                    'Lembar Cetak A3+ Percetakan (${a3.totalCount} kartu/lembar)',
                subtitle: 'Optimal untuk cetak stiker vinyl & akrilik massal',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _runPdfAction(
                    ctrl,
                    () async {
                      final bytes = await TableQrSuitePdfExporter
                          .buildAutoImpositionSheetPdf(
                        cfg,
                        sheetFormat: SheetPaperFormat.a3Plus,
                        seatsToPack: cfg.seats,
                      );
                      await TableQrSuitePdfExporter.sharePdf(
                        bytes,
                        'CaffeeLabs_3in1_Sheet_A3Plus.pdf',
                      );
                    },
                  );
                },
              ),
              _ExportOptionTile(
                icon: Icons.photo_library_outlined,
                iconColor: const Color(0xFF7C3AED),
                title:
                    'Simpan PNG 300 DPI (${cfg.pixelWidth300Dpi}×${cfg.pixelHeight300Dpi} px)',
                subtitle:
                    'Rasio tepat 1:1 ke galeri/file untuk cetak cepat & desain',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  final messenger = ScaffoldMessenger.of(context);
                  _runPdfAction(
                    ctrl,
                    () async {
                      final msg =
                          await TableQrSuitePdfExporter.savePreviewPngToGallery(
                        _cardBoundaryKey,
                        cfg,
                      );
                      if (mounted) {
                        messenger.showSnackBar(SnackBar(content: Text(msg)));
                      }
                    },
                  );
                },
              ),
              _ExportOptionTile(
                icon: Icons.ios_share_rounded,
                iconColor: const Color(0xFF0369A1),
                title: 'Bagikan PNG 300 DPI',
                subtitle:
                    'Kirim file PNG rasio presisi ke WhatsApp atau percetakan',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _runPdfAction(
                    ctrl,
                    () => TableQrSuitePdfExporter.sharePreviewPng(
                      _cardBoundaryKey,
                      cfg,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _runPdfAction(
    TableQrSuiteController ctrl,
    Future<void> Function() task, {
    String? successMessage,
  }) async {
    ctrl.setExporting(true);
    try {
      await task();
      if (!mounted) return;
      if (successMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(successMessage)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ekspor gagal: $e')),
      );
    } finally {
      ctrl.setExporting(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final studioState = ref.watch(tableQrSuiteProvider);
    final ctrl = ref.read(tableQrSuiteProvider.notifier);
    final cfg = studioState.config;
    _syncControllers(cfg);

    final a4 = cfg.a4ImpositionPlan();
    final minQrMm = cfg.estimatedMinQrWidthMm();
    final lowScanWarn = cfg.isBelowSafeScanThreshold;

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        title: const Text(
          'Studio QR Meja 3-in-1',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            key: const Key('table_qr_sync_btn'),
            tooltip: 'Sinkron Otomatis Data Kafe',
            onPressed: studioState.isSyncing ? null : ctrl.syncFromCafeModules,
            icon: studioState.isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded, size: 22),
          ),
          IconButton(
            key: const Key('table_qr_reset_btn'),
            tooltip: 'Reset Desain',
            onPressed: ctrl.resetToDefaults,
            icon: const Icon(Icons.restart_alt_rounded, size: 22),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isTablet = constraints.maxWidth >= 760;

                if (_navIndex == 0) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: Column(
                      key: const Key('table_qr_only_stage'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.previewOnly) _buildPreviewOnlyBanner(),
                        if (studioState.errorMessage != null ||
                            studioState.statusMessage != null)
                          _buildStatusAlert(studioState, ctrl),
                        _buildSeatSwitcherBar(cfg, studioState, ctrl),
                        const SizedBox(height: 8),
                        _buildQuickQrAndSizeBar(cfg, ctrl),
                        const SizedBox(height: 8),
                        Expanded(
                          child: _buildLivePreviewCardStage(
                            cfg: cfg,
                            minQrMm: minQrMm,
                            lowScanWarn: lowScanWarn,
                            a4PerSheet: a4.totalCount,
                            expandToFill: true,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (isTablet) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                    child: Row(
                      key: const Key('table_qr_split_layout'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 5,
                          child: KeyedSubtree(
                            key: const Key('table_qr_left_preview_pane'),
                            child: _buildLivePreviewCardStage(
                              cfg: cfg,
                              minQrMm: minQrMm,
                              lowScanWarn: lowScanWarn,
                              a4PerSheet: a4.totalCount,
                              expandToFill: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 6,
                          child: ListView(
                            key: const Key('table_qr_right_controls_pane'),
                            padding: const EdgeInsets.only(bottom: 16),
                            children: [
                              if (widget.previewOnly) _buildPreviewOnlyBanner(),
                              if (studioState.errorMessage != null ||
                                  studioState.statusMessage != null)
                                _buildStatusAlert(studioState, ctrl),
                              if (_navIndex == 1) ...[
                                _buildThemeAndLayoutTab(cfg, ctrl),
                                const SizedBox(height: 12),
                                _buildSizeAndPrintTab(cfg, ctrl),
                              ] else ...[
                                _buildQrAndLinksTab(cfg, ctrl),
                                const SizedBox(height: 12),
                                _buildBrandingAndSeatsTab(cfg, ctrl),
                                const SizedBox(height: 12),
                                _buildSizeAndPrintTab(cfg, ctrl),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.previewOnly) _buildPreviewOnlyBanner(),
                      if (studioState.errorMessage != null ||
                          studioState.statusMessage != null)
                        _buildStatusAlert(studioState, ctrl),
                      if (_navIndex == 1) ...[
                        _buildLivePreviewCardStage(
                          cfg: cfg,
                          minQrMm: minQrMm,
                          lowScanWarn: lowScanWarn,
                          a4PerSheet: a4.totalCount,
                        ),
                        const SizedBox(height: 12),
                        _buildThemeAndLayoutTab(cfg, ctrl),
                        const SizedBox(height: 12),
                        _buildSizeAndPrintTab(cfg, ctrl),
                      ] else ...[
                        _buildQrAndLinksTab(cfg, ctrl),
                        const SizedBox(height: 12),
                        _buildBrandingAndSeatsTab(cfg, ctrl),
                        const SizedBox(height: 12),
                        _buildSizeAndPrintTab(cfg, ctrl),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
          _buildBottomExportBar(cfg, studioState, ctrl),
        ],
      ),
      bottomNavigationBar: BusinessModuleBottomNavBar(
        currentIndex: _navIndex,
        items: [
          BusinessModuleNavItem(
            key: const Key('table_qr_nav_qrcode'),
            icon: Icons.qr_code_2_outlined,
            activeIcon: Icons.qr_code_2_rounded,
            label: 'QR Code',
            badgeCount: cfg.activeQrs.length,
            badgeColor: AppTheme.primaryBrown,
          ),
          const BusinessModuleNavItem(
            key: Key('table_qr_nav_design'),
            icon: Icons.palette_outlined,
            activeIcon: Icons.palette_rounded,
            label: 'Design Card',
          ),
          BusinessModuleNavItem(
            key: const Key('table_qr_nav_settings'),
            icon: Icons.tune_outlined,
            activeIcon: Icons.tune_rounded,
            label: 'Pengaturan',
            badgeCount: cfg.seats.length,
            badgeColor: const Color(0xFF0F766E),
          ),
        ],
        onTap: (idx) => setState(() => _navIndex = idx),
      ),
    );
  }

  Widget _buildPreviewOnlyBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFD54F)),
      ),
      child: Row(
        children: [
          const Icon(Icons.workspace_premium,
              size: 18, color: Color(0xFF8D4E00)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Mode Pratinjau — Aktifkan Business Plan untuk ekspor PDF cetak & batch meja penuh.',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF8D4E00),
              ),
            ),
          ),
          TextButton(
            onPressed: _showUpgradePrompt,
            child: const Text('Upgrade', style: TextStyle(fontSize: 11.5)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusAlert(
    TableQrSuiteState state,
    TableQrSuiteController ctrl,
  ) {
    final isErr = state.errorMessage != null;
    final msg = state.errorMessage ?? state.statusMessage ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isErr ? const Color(0xFFFEE2E2) : const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isErr ? const Color(0xFFFCA5A5) : const Color(0xFFA5D6A7),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isErr ? Icons.error_outline : Icons.check_circle_outline,
            size: 17,
            color: isErr ? const Color(0xFFB91C1C) : const Color(0xFF2E7D32),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              msg,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color:
                    isErr ? const Color(0xFF991B1B) : const Color(0xFF1B5E20),
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: ctrl.clearMessages,
            icon: const Icon(Icons.close, size: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildSeatSwitcherBar(
    TableQrSuiteConfig cfg,
    TableQrSuiteState state,
    TableQrSuiteController ctrl,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECE2D6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.table_restaurant_rounded,
                  size: 16, color: AppTheme.primaryBrown),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Pratinjau Meja (${cfg.seats.length} meja)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              TextButton.icon(
                key: const Key('table_qr_auto_sync_chip'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
                onPressed: state.isSyncing ? null : ctrl.syncFromCafeModules,
                icon: const Icon(Icons.auto_fix_high_rounded, size: 14),
                label: const Text(
                  'Sinkron Kafe',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < cfg.seats.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: Key('table_qr_seat_chip_$i'),
                      label: Text(cfg.seats[i].seatLabel),
                      selected: i ==
                          cfg.selectedSeatIndex
                              .clamp(0, cfg.seats.length - 1),
                      onSelected: (_) => ctrl.selectSeat(i),
                      selectedColor: AppTheme.primaryBrown,
                      labelStyle: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: i ==
                                cfg.selectedSeatIndex
                                    .clamp(0, cfg.seats.length - 1)
                            ? Colors.white
                            : AppTheme.textDark,
                      ),
                    ),
                  ),
                ActionChip(
                  key: const Key('table_qr_add_seat_chip'),
                  avatar: const Icon(Icons.add, size: 15),
                  label: const Text('Tambah', style: TextStyle(fontSize: 11)),
                  onPressed: () => _openAddSeatDialog(ctrl),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  key: const Key('table_qr_batch_chip'),
                  avatar: const Icon(Icons.format_list_numbered, size: 15),
                  label:
                      const Text('Batch 1-N', style: TextStyle(fontSize: 11)),
                  onPressed: () => _openBatchSeatsDialog(ctrl),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TableQrPrintSizePreset _mapUnifiedToTablePreset(UnifiedQrSizePreset p) {
    return switch (p) {
      UnifiedQrSizePreset.displayA4 => TableQrPrintSizePreset.a4Portrait,
      UnifiedQrSizePreset.displayA4Landscape =>
        TableQrPrintSizePreset.a4Landscape,
      UnifiedQrSizePreset.displayA5 => TableQrPrintSizePreset.tentA5Portrait,
      UnifiedQrSizePreset.displayA5Landscape =>
        TableQrPrintSizePreset.tentA5Landscape,
      UnifiedQrSizePreset.tentA6 => TableQrPrintSizePreset.tentA6Portrait,
      UnifiedQrSizePreset.tentA6Landscape =>
        TableQrPrintSizePreset.tentA6Landscape,
      UnifiedQrSizePreset.a6Card4PerA4 =>
        TableQrPrintSizePreset.a6Card4PerA4,
      _ => TableQrPrintSizePreset.custom,
    };
  }

  Widget _buildQuickQrAndSizeBar(
    TableQrSuiteConfig cfg,
    TableQrSuiteController ctrl,
  ) {
    final activeCount = cfg.activeQrs.length;
    final unifiedView = UnifiedQrPrintConfig(
      widthMm: cfg.widthMm,
      heightMm: cfg.heightMm,
      includeBleedAndCropMarks: cfg.includeBleedCropMarks,
    );

    final qrTogglesRow = Wrap(
      spacing: 5,
      runSpacing: 5,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F1EB),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$activeCount QR Aktif',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.primaryBrown,
            ),
          ),
        ),
        for (final kind in TableQrKind.values)
          Builder(
            builder: (context) {
              final enabled = cfg.activeQrs.contains(kind);
              final pillColor = Color(kind.defaultColorHex);
              return InkWell(
                key: Key('table_qr_quick_toggle_${kind.code}'),
                onTap: () => ctrl.toggleQr(kind),
                borderRadius: BorderRadius.circular(8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.5,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: enabled
                        ? pillColor.withValues(alpha: 0.14)
                        : const Color(0xFFF5F3F0),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: enabled ? pillColor : const Color(0xFFD6D3CD),
                      width: enabled ? 1.3 : 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        enabled
                            ? Icons.check_circle_rounded
                            : Icons.add_circle_outline_rounded,
                        size: 13,
                        color: enabled ? pillColor : AppTheme.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        kind.label,
                        style: TextStyle(
                          fontSize: 10.8,
                          fontWeight: FontWeight.w800,
                          color: enabled
                              ? AppTheme.textDark
                              : AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );

    final sizeStrip = UnifiedQrQuickSizeStrip(
      key: const Key('table_qr_quick_size_bar'),
      config: unifiedView,
      keyPrefix: 'table_qr_quick_',
      onSelectPreset: (preset) {
        final mapped = _mapUnifiedToTablePreset(preset);
        if (mapped != TableQrPrintSizePreset.custom) {
          ctrl.selectSizePreset(mapped);
        } else {
          ctrl.updateCustomDimensions(
            widthMm: preset.widthMm,
            heightMm: preset.heightMm,
          );
        }
      },
      onSwapOrientation: ctrl.swapOrientation,
    );

    return Container(
      key: const Key('table_qr_quick_customize_bar'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFECE2D6)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 720) {
            return Row(
              children: [
                Expanded(child: qrTogglesRow),
                const SizedBox(width: 10),
                sizeStrip,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              qrTogglesRow,
              const SizedBox(height: 6),
              Align(alignment: Alignment.centerLeft, child: sizeStrip),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLivePreviewCardStage({
    required TableQrSuiteConfig cfg,
    required double minQrMm,
    required bool lowScanWarn,
    required int a4PerSheet,
    bool expandToFill = false,
  }) {
    final previewCard = RepaintBoundary(
      key: _cardBoundaryKey,
      child: AllInOneTableQrCard(config: cfg),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3ECE2),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE3D5C3)),
      ),
      child: Column(
        mainAxisSize: expandToFill ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (expandToFill)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final maxW = box.maxWidth.isFinite ? box.maxWidth : 280.0;
                    final maxH = box.maxHeight.isFinite ? box.maxHeight : 380.0;
                    var cardW = maxH * cfg.aspectRatio;
                    var cardH = maxH;
                    if (cardW > maxW) {
                      cardW = maxW;
                      cardH = cardW / cfg.aspectRatio;
                    }
                    return Center(
                      child: SizedBox(
                        width: maxW < 120.0 ? maxW : cardW.clamp(120.0, maxW),
                        height: maxH < 120.0 ? maxH : cardH.clamp(120.0, maxH),
                        child: previewCard,
                      ),
                    );
                  },
                ),
              ),
            )
          else
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: previewCard,
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              _SpecBadge(
                icon: Icons.straighten_rounded,
                label:
                    '${cfg.widthMm.toStringAsFixed(0)}×${cfg.heightMm.toStringAsFixed(0)} mm',
                bg: Colors.white,
                fg: AppTheme.textDark,
              ),
              _SpecBadge(
                icon: lowScanWarn
                    ? Icons.warning_amber_rounded
                    : Icons.qr_code_scanner_rounded,
                label:
                    'QR ~${minQrMm.toStringAsFixed(0)} mm ${lowScanWarn ? "(Perbesar!)" : "(Aman Scan)"}',
                bg: lowScanWarn
                    ? const Color(0xFFFEF3C7)
                    : const Color(0xFFE8F5E9),
                fg: lowScanWarn
                    ? const Color(0xFF92400E)
                    : const Color(0xFF166534),
              ),
              _SpecBadge(
                icon: Icons.grid_on_rounded,
                label: 'A4: $a4PerSheet / lembar',
                bg: Colors.white,
                fg: AppTheme.primaryBrown,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeAndLayoutTab(
    TableQrSuiteConfig cfg,
    TableQrSuiteController ctrl,
  ) {
    return _SectionPanel(
      children: [
        _PanelHeading(
          '1. Pilih Tema Kartu (${TableQrSuiteTheme.values.length} Desain Premium)',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: TableQrSuiteTheme.values.map((t) {
            final selected = t == cfg.theme;
            return InkWell(
              key: Key('table_qr_theme_${t.code}'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => ctrl.selectTheme(t),
              child: Container(
                width: 156,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFFFFF8E1) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected
                        ? AppTheme.primaryBrown
                        : const Color(0xFFE6DDD2),
                    width: selected ? 1.8 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: t.bgColor,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: t.accentColor, width: 2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textDark,
                            ),
                          ),
                          Text(
                            t.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        const _PanelHeading('2. Tata Letak 3 QR dalam 1 Kartu'),
        const SizedBox(height: 8),
        for (final arr in TableQrLayoutArrangement.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              key: Key('table_qr_arr_${arr.code}'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => ctrl.selectArrangement(arr),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: cfg.arrangement == arr
                      ? const Color(0xFFFFF8E1)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: cfg.arrangement == arr
                        ? AppTheme.primaryBrown
                        : const Color(0xFFE6DDD2),
                    width: cfg.arrangement == arr ? 1.6 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      cfg.arrangement == arr
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 18,
                      color: cfg.arrangement == arr
                          ? AppTheme.primaryBrown
                          : AppTheme.textMuted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            arr.label,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textDark,
                            ),
                          ),
                          Text(
                            arr.description,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (cfg.arrangement ==
            TableQrLayoutArrangement.oneFeaturedTwoSecondary) ...[
          const SizedBox(height: 6),
          const _PanelHeading('QR Utama (Posisi Besar di Atas)'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: cfg.activeQrs.map((k) {
              final selected = k == cfg.featuredQr;
              return ChoiceChip(
                label: Text(k.label),
                selected: selected,
                onSelected: (_) => ctrl.selectFeaturedQr(k),
                selectedColor: AppTheme.primaryBrown,
                labelStyle: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppTheme.textDark,
                ),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 14),
        const _PanelHeading('3. Warna Aksen Custom (Opsional)'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final c in _accentSwatches)
              InkWell(
                onTap: () {
                  final hex =
                      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
                  ctrl.updateConfig(cfg.copyWith(customAccentHex: hex));
                },
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: cfg.effectiveAccentColorValue == c.toARGB32()
                          ? AppTheme.textDark
                          : Colors.white,
                      width: 2.5,
                    ),
                  ),
                ),
              ),
            TextButton(
              onPressed: () =>
                  ctrl.updateConfig(cfg.copyWith(clearCustomAccent: true)),
              child: const Text('Default Tema', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          key: const Key('table_qr_auto_brand_palette_btn'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryBrown,
            side: const BorderSide(color: AppTheme.borderWarm),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final palette =
                await BrandLogoPaletteService.resolveFromStoreConfig(
              base64Override: cfg.logoBase64,
            );
            ctrl.updateConfig(
              cfg.copyWith(customAccentHex: palette.accentHex),
              status: 'Warna ${palette.accentHex} diselaraskan dari logo brand!',
            );
            if (!mounted) return;
            messenger.showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                content: Text(
                  'Warna aksen ${palette.accentHex} diterapkan dari logo brand!',
                ),
              ),
            );
          },
          icon: const Icon(Icons.palette_outlined, size: 17),
          label: const Text(
            'Auto Warna Logo Brand',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  Widget _buildQrAndLinksTab(
    TableQrSuiteConfig cfg,
    TableQrSuiteController ctrl,
  ) {
    final reviewState = ref.watch(reviewStudioProvider);
    final reviewCtrl = ref.read(reviewStudioProvider.notifier);

    return _SectionPanel(
      children: [
        const _PanelHeading('Aktifkan & Kustomisasi 3 QR Sekaligus'),
        const SizedBox(height: 6),
        const Text(
          'Ketiganya dicetak pada 1 kartu fisik yang sama. Anda juga bisa menyesuaikan judul, deskripsi, dan URL tiap QR.',
          style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
        ),
        const SizedBox(height: 12),
        _QrModuleEditorCard(
          kind: TableQrKind.liveBrew,
          enabled: cfg.activeQrs.contains(TableQrKind.liveBrew),
          generatedUrl: cfg.urlFor(TableQrKind.liveBrew),
          titleCtrl: _liveBrewTitleCtrl,
          captionCtrl: _liveBrewCaptionCtrl,
          urlCtrl: _liveBrewUrlCtrl,
          urlHint: 'Kosongkan untuk URL otomatis per meja',
          onToggle: () => ctrl.toggleQr(TableQrKind.liveBrew),
          onChanged: () => ctrl.updateConfig(
            cfg.copyWith(
              liveBrewTitle: _liveBrewTitleCtrl.text,
              liveBrewCaption: _liveBrewCaptionCtrl.text,
              liveBrewCustomUrlOverride: _liveBrewUrlCtrl.text,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _QrModuleEditorCard(
          kind: TableQrKind.waiterCall,
          enabled: cfg.activeQrs.contains(TableQrKind.waiterCall),
          generatedUrl: cfg.urlFor(TableQrKind.waiterCall),
          titleCtrl: _waiterTitleCtrl,
          captionCtrl: _waiterCaptionCtrl,
          urlCtrl: _waiterUrlCtrl,
          urlHint: 'Kosongkan untuk bel waiters otomatis per meja',
          onToggle: () => ctrl.toggleQr(TableQrKind.waiterCall),
          onChanged: () => ctrl.updateConfig(
            cfg.copyWith(
              waiterCallTitle: _waiterTitleCtrl.text,
              waiterCallCaption: _waiterCaptionCtrl.text,
              waiterCallCustomUrlOverride: _waiterUrlCtrl.text,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _QrModuleEditorCard(
          kind: TableQrKind.googleReview,
          enabled: cfg.activeQrs.contains(TableQrKind.googleReview),
          generatedUrl: cfg.urlFor(TableQrKind.googleReview),
          titleCtrl: _reviewTitleCtrl,
          captionCtrl: _reviewCaptionCtrl,
          urlCtrl: _reviewUrlCtrl,
          urlHint: 'Tempel link Google Maps / g.page/r/.../review',
          onToggle: () => ctrl.toggleQr(TableQrKind.googleReview),
          onApplyUrlButton: () =>
              ctrl.applyGoogleReviewLinkInput(_reviewUrlCtrl.text),
          onChanged: () => ctrl.updateConfig(
            cfg.copyWith(
              googleReviewTitle: _reviewTitleCtrl.text,
              googleReviewCaption: _reviewCaptionCtrl.text,
              googleReviewUrl: _reviewUrlCtrl.text,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFAF6F0),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderWarm),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.map_outlined,
                    size: 16,
                    color: AppTheme.primaryBrown,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'KONVERSI LINK GOOGLE MAPS / RADAR',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('table_qr_radar_picker_btn'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () async {
                      final picked = await RadarCafePickerSheet.show(context);
                      if (picked == null) return;
                      await reviewCtrl.applyRadarPlace(picked);
                      await ctrl.syncFromCafeModules(silent: true);
                      final resolved =
                          ref.read(reviewStudioProvider).draft.activeQrUrl;
                      if (resolved.isNotEmpty) {
                        _reviewUrlCtrl.text = resolved;
                      }
                    },
                    icon: const Icon(Icons.radar_rounded, size: 15),
                    label: const Text(
                      'Cari Radar',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('table_qr_maps_url_field'),
                controller: _mapsUrlCtrl,
                style: const TextStyle(fontSize: 12, color: AppTheme.textDark),
                decoration: InputDecoration(
                  isDense: true,
                  hintText:
                      'https://maps.app.goo.gl/... atau google.com/maps/place/...',
                  hintStyle: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textMuted,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppTheme.borderWarm),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    key: const Key('table_qr_maps_paste_btn'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryBrown,
                      side: const BorderSide(color: AppTheme.borderWarm),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () async {
                      final clip =
                          await Clipboard.getData(Clipboard.kTextPlain);
                      final txt = clip?.text?.trim() ?? '';
                      if (txt.isEmpty) return;
                      _mapsUrlCtrl.text = txt;
                      await reviewCtrl.resolveMapsUrl(txt);
                      await ctrl.syncFromCafeModules(silent: true);
                      final resolved =
                          ref.read(reviewStudioProvider).draft.activeQrUrl;
                      if (resolved.isNotEmpty) {
                        _reviewUrlCtrl.text = resolved;
                      }
                    },
                    icon: const Icon(Icons.content_paste_rounded, size: 14),
                    label: const Text(
                      'Paste',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('table_qr_maps_resolve_btn'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryBrown,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: reviewState.isResolving
                          ? null
                          : () async {
                              await reviewCtrl
                                  .resolveMapsUrl(_mapsUrlCtrl.text);
                              await ctrl.syncFromCafeModules(silent: true);
                              final resolved = ref
                                  .read(reviewStudioProvider)
                                  .draft
                                  .activeQrUrl;
                              if (resolved.isNotEmpty) {
                                _reviewUrlCtrl.text = resolved;
                              }
                            },
                      icon: reviewState.isResolving
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.auto_fix_high_rounded, size: 15),
                      label: Text(
                        reviewState.isResolving
                            ? 'Mengonversi...'
                            : 'Konversi Link Maps',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (reviewState.draft.resolvedPlaceId.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'Terhubung: ${reviewState.draft.cafeDisplayName} (${reviewState.draft.resolvedPlaceId})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF15803D),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBrandingAndSeatsTab(
    TableQrSuiteConfig cfg,
    TableQrSuiteController ctrl,
  ) {
    return _SectionPanel(
      children: [
        const _PanelHeading('Logo & Identitas Kafe'),
        const SizedBox(height: 8),
        Row(
          children: [
            ElevatedButton.icon(
              key: const Key('table_qr_upload_logo_btn'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBrown,
                foregroundColor: Colors.white,
              ),
              onPressed: () => _pickAndCompressLogo(ctrl),
              icon: const Icon(Icons.upload_rounded, size: 17),
              label: Text(cfg.logoBase64 != null ? 'Ganti Logo' : 'Upload Logo'),
            ),
            const SizedBox(width: 8),
            if (cfg.logoBase64 != null)
              OutlinedButton.icon(
                onPressed: ctrl.clearLogo,
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('Hapus'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _cafeNameCtrl,
          decoration: const InputDecoration(
            labelText: 'Nama Kafe',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => ctrl.updateConfig(cfg.copyWith(cafeDisplayName: v)),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _cafeSlugCtrl,
          decoration: const InputDecoration(
            labelText: 'Slug URL Kafe (Live Brew & Panggil Waiters)',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => ctrl.updateConfig(
            cfg.copyWith(cafeSlug: sanitizeTableSlug(v)),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _taglineCtrl,
          decoration: const InputDecoration(
            labelText: 'Tagline Atas',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => ctrl.updateConfig(cfg.copyWith(tagline: v)),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _headlineCtrl,
          decoration: const InputDecoration(
            labelText: 'Instruksi Utama (Headline)',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => ctrl.updateConfig(cfg.copyWith(headlineText: v)),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _igCtrl,
          decoration: const InputDecoration(
            labelText: 'Instagram Handle',
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => ctrl.updateConfig(cfg.copyWith(instagramHandle: v)),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _wifiSsidCtrl,
                decoration: const InputDecoration(
                  labelText: 'Wi-Fi SSID (Opsional)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => ctrl.updateConfig(cfg.copyWith(wifiSsid: v)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _wifiPassCtrl,
                decoration: const InputDecoration(
                  labelText: 'Password Wi-Fi',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) =>
                    ctrl.updateConfig(cfg.copyWith(wifiPassword: v)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SwitchListTile.adaptive(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Tampilkan Strip Info Wi-Fi di Bawah Kartu',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          value: cfg.showWifiStrip,
          onChanged: (v) => ctrl.updateConfig(cfg.copyWith(showWifiStrip: v)),
        ),
        SwitchListTile.adaptive(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Tampilkan Badge Zona (Indoor / Outdoor)',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          value: cfg.showZoneBadge,
          onChanged: (v) => ctrl.updateConfig(cfg.copyWith(showZoneBadge: v)),
        ),
        const Divider(height: 20),
        Row(
          children: [
            const Expanded(
              child: _PanelHeading('Daftar Meja untuk Cetak Batch'),
            ),
            TextButton.icon(
              onPressed: () => _openBatchSeatsDialog(ctrl),
              icon: const Icon(Icons.auto_awesome_motion, size: 15),
              label: const Text('Generate Batch', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < cfg.seats.length; i++)
              InputChip(
                label: Text('${cfg.seats[i].seatLabel} (${cfg.seats[i].zoneArea})'),
                selected: i == cfg.selectedSeatIndex,
                onPressed: () => ctrl.selectSeat(i),
                onDeleted: cfg.seats.length > 1 ? () => ctrl.removeSeat(i) : null,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildSizeAndPrintTab(
    TableQrSuiteConfig cfg,
    TableQrSuiteController ctrl,
  ) {
    final a4 = cfg.a4ImpositionPlan();
    final a3 = cfg.a3PlusImpositionPlan();

    return _SectionPanel(
      children: [
        Row(
          children: [
            const Expanded(
              child: _PanelHeading('1. Preset Ukuran Fisik Kartu / Tent'),
            ),
            OutlinedButton.icon(
              key: const Key('table_qr_swap_orientation_btn'),
              onPressed: (cfg.widthMm - cfg.heightMm).abs() < 1.0
                  ? null
                  : ctrl.swapOrientation,
              icon: const Icon(Icons.screen_rotation_alt_rounded, size: 14),
              label: const Text('Putar', style: TextStyle(fontSize: 11)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryBrown,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: const Size(0, 30),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: TableQrPrintSizePreset.values.map((p) {
            final selected = p == cfg.sizePreset;
            return ChoiceChip(
              key: Key('table_qr_size_${p.code}'),
              label: Text(
                p == TableQrPrintSizePreset.custom
                    ? p.shortLabel
                    : '${p.shortLabel} (${p.widthMm.toInt()}×${p.heightMm.toInt()})',
              ),
              selected: selected,
              onSelected: (_) => ctrl.selectSizePreset(p),
              selectedColor: AppTheme.primaryBrown,
              labelStyle: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppTheme.textDark,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        const _PanelHeading('2. Dimensi Presisi (mm)'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _widthMmCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Lebar (mm)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _heightMmCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Tinggi (mm)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () {
                final w = double.tryParse(_widthMmCtrl.text) ?? cfg.widthMm;
                final h = double.tryParse(_heightMmCtrl.text) ?? cfg.heightMm;
                ctrl.updateCustomDimensions(widthMm: w, heightMm: h);
              },
              child: const Text('Terapkan'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Sertakan 3mm Print Bleed & Garis Potong (Crop Marks)',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          value: cfg.includeBleedCropMarks,
          onChanged: (v) =>
              ctrl.updateConfig(cfg.copyWith(includeBleedCropMarks: v)),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF9F5EF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE6DDD2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kalkulasi Imposisi Kertas Otomatis',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '• Kertas A4 (210×297 mm): ${a4.totalCount} kartu / lembar (${a4.columns}×${a4.rows}${a4.rotated ? ", putar 90°" : ""})',
                style:
                    const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
              ),
              Text(
                '• Kertas A3+ (329×483 mm): ${a3.totalCount} kartu / lembar (${a3.columns}×${a3.rows}${a3.rotated ? ", putar 90°" : ""})',
                style:
                    const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
              ),
              Text(
                '• Resolusi 300 DPI: ${cfg.pixelWidth300Dpi} × ${cfg.pixelHeight300Dpi} px',
                style:
                    const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomExportBar(
    TableQrSuiteConfig cfg,
    TableQrSuiteState state,
    TableQrSuiteController ctrl,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        border: Border(
          top: BorderSide(color: AppTheme.primaryBrown.withValues(alpha: 0.12)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('table_qr_share_png_btn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryBrown,
                  side: const BorderSide(color: AppTheme.primaryBrown),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: state.isExporting
                    ? null
                    : () {
                        if (widget.previewOnly) {
                          _showUpgradePrompt();
                          return;
                        }
                        _runPdfAction(
                          ctrl,
                          () => TableQrSuitePdfExporter.sharePreviewPng(
                            _cardBoundaryKey,
                            cfg,
                          ),
                        );
                      },
                icon: const Icon(Icons.share_rounded, size: 17),
                label: const Text(
                  'Bagikan PNG',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                key: const Key('table_qr_export_pdf_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryBrown,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: state.isExporting
                    ? null
                    : () => _showExportSheet(cfg, ctrl),
                icon: state.isExporting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: Text(
                  widget.previewOnly
                      ? 'Upgrade untuk Cetak PDF'
                      : 'Cetak & Ekspor PDF (${cfg.seats.length} Meja)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionPanel extends StatelessWidget {
  final List<Widget> children;
  const _SectionPanel({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFECE2D6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _PanelHeading extends StatelessWidget {
  final String text;
  const _PanelHeading(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: AppTheme.textDark,
      ),
    );
  }
}

class _SpecBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  const _SpecBadge({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _QrModuleEditorCard extends StatelessWidget {
  final TableQrKind kind;
  final bool enabled;
  final String generatedUrl;
  final TextEditingController titleCtrl;
  final TextEditingController captionCtrl;
  final TextEditingController urlCtrl;
  final String urlHint;
  final VoidCallback onToggle;
  final VoidCallback onChanged;
  final VoidCallback? onApplyUrlButton;

  const _QrModuleEditorCard({
    required this.kind,
    required this.enabled,
    required this.generatedUrl,
    required this.titleCtrl,
    required this.captionCtrl,
    required this.urlCtrl,
    required this.urlHint,
    required this.onToggle,
    required this.onChanged,
    this.onApplyUrlButton,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: enabled ? const Color(0xFFFCF9F4) : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: enabled
              ? kind.defaultAccentColor.withValues(alpha: 0.45)
              : const Color(0xFFD1D5DB),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: kind.defaultAccentColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  kind.badgeText,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  kind.label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              Switch.adaptive(
                key: Key('table_qr_toggle_${kind.code}'),
                value: enabled,
                onChanged: (_) => onToggle(),
              ),
            ],
          ),
          if (enabled) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Judul QR',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (_) => onChanged(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: captionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Subteks',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (_) => onChanged(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: urlCtrl,
                    decoration: InputDecoration(
                      labelText: 'URL / Override',
                      hintText: urlHint,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (_) => onChanged(),
                  ),
                ),
                if (onApplyUrlButton != null) ...[
                  const SizedBox(width: 6),
                  FilledButton(
                    onPressed: onApplyUrlButton,
                    child: const Text('Pakai', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Aktif: $generatedUrl',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Salin URL',
                  onPressed: () {
                    final messenger = ScaffoldMessenger.of(context);
                    Clipboard.setData(ClipboardData(text: generatedUrl));
                    messenger.showSnackBar(
                      SnackBar(content: Text('URL ${kind.label} disalin!')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 15),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ExportOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ExportOptionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFFF9F5EF),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddSingleSeatDialog extends StatefulWidget {
  const _AddSingleSeatDialog();

  @override
  State<_AddSingleSeatDialog> createState() => _AddSingleSeatDialogState();
}

class _AddSingleSeatDialogState extends State<_AddSingleSeatDialog> {
  final _labelCtrl = TextEditingController();
  final _zoneCtrl = TextEditingController(text: 'Indoor');

  @override
  void dispose() {
    _labelCtrl.dispose();
    _zoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Meja Baru'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _labelCtrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nama Meja (contoh: Meja 05)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _zoneCtrl,
            decoration: const InputDecoration(
              labelText: 'Zona Area (Indoor / Outdoor)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final label = _labelCtrl.text.trim();
            if (label.isEmpty) return;
            Navigator.pop(context, {
              'label': label,
              'zone': _zoneCtrl.text.trim(),
            });
          },
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}

class _BatchSeatsGeneratorDialog extends StatefulWidget {
  const _BatchSeatsGeneratorDialog();

  @override
  State<_BatchSeatsGeneratorDialog> createState() =>
      _BatchSeatsGeneratorDialogState();
}

class _BatchSeatsGeneratorDialogState
    extends State<_BatchSeatsGeneratorDialog> {
  final _prefixCtrl = TextEditingController(text: 'Meja');
  final _startCtrl = TextEditingController(text: '1');
  final _countCtrl = TextEditingController(text: '10');
  final _zoneCtrl = TextEditingController(text: 'Indoor');

  @override
  void dispose() {
    _prefixCtrl.dispose();
    _startCtrl.dispose();
    _countCtrl.dispose();
    _zoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Generate Batch Meja Kafe'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _prefixCtrl,
            decoration: const InputDecoration(
              labelText: 'Awalan Label (Meja / Table)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _startCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Mulai Nomor',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _countCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Jumlah Meja',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _zoneCtrl,
            decoration: const InputDecoration(
              labelText: 'Zona Area',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(context, {
              'prefix': _prefixCtrl.text.trim(),
              'start': int.tryParse(_startCtrl.text) ?? 1,
              'count': int.tryParse(_countCtrl.text) ?? 10,
              'zone': _zoneCtrl.text.trim(),
            });
          },
          child: const Text('Buat Meja'),
        ),
      ],
    );
  }
}
