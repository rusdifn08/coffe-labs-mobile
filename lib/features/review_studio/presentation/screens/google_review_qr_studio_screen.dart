import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/qr_export/unified_qr_print_models.dart';
import '../../../../core/qr_export/unified_qr_print_widgets.dart';
import '../../../../core/utils/external_url_launcher.dart';
import '../../../../models/subscription_plan.dart';
import '../../../../theme/app_theme.dart';
import '../../../business_pos/services/brand_logo_palette_service.dart';
import '../../../business_pos/widgets/business_module_bottom_nav_bar.dart';
import '../../../profile/widgets/subscription_checkout_sheet.dart';
import '../../../table_qr_suite/presentation/screens/all_in_one_table_qr_studio_screen.dart';
import '../../data/services/review_card_image_exporter.dart';
import '../../domain/review_studio_models.dart';
import '../controllers/review_studio_controller.dart';
import '../painters/google_review_card_painter.dart';
import '../widgets/export_review_pdf_options_sheet.dart';
import '../widgets/radar_cafe_picker_sheet.dart';
import '../widgets/review_nfc_and_thermal_sheets.dart';

class GoogleReviewQrStudioScreen extends ConsumerStatefulWidget {
  final bool previewOnly;

  const GoogleReviewQrStudioScreen({
    super.key,
    this.previewOnly = false,
  });

  @override
  ConsumerState<GoogleReviewQrStudioScreen> createState() =>
      _GoogleReviewQrStudioScreenState();
}

class _GoogleReviewQrStudioScreenState
    extends ConsumerState<GoogleReviewQrStudioScreen> {
  int _navIndex = 0;
  final TextEditingController _mapsUrlCtrl = TextEditingController();
  final TextEditingController _cafeNameCtrl = TextEditingController();
  final TextEditingController _headlineCtrl = TextEditingController();
  final TextEditingController _ctaCtrl = TextEditingController();
  final TextEditingController _serialCtrl = TextEditingController();
  final TextEditingController _wifiSsidCtrl = TextEditingController();
  final TextEditingController _wifiPassCtrl = TextEditingController();
  final TextEditingController _igCtrl = TextEditingController();
  final TextEditingController _widthCmCtrl = TextEditingController();
  final TextEditingController _heightCmCtrl = TextEditingController();

  bool _isExportingImage = false;
  String? _syncedDraftSignature;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(reviewStudioProvider).draft;
    _syncTextControllers(draft);
  }

  @override
  void dispose() {
    _mapsUrlCtrl.dispose();
    _cafeNameCtrl.dispose();
    _headlineCtrl.dispose();
    _ctaCtrl.dispose();
    _serialCtrl.dispose();
    _wifiSsidCtrl.dispose();
    _wifiPassCtrl.dispose();
    _igCtrl.dispose();
    _widthCmCtrl.dispose();
    _heightCmCtrl.dispose();
    super.dispose();
  }

  void _syncTextControllers(ReviewStudioCardConfig draft) {
    final sig = '${draft.id ?? ''}|${draft.resolvedPlaceId}|${draft.languageCode}|'
        '${draft.sizePreset.code}|${draft.widthMm}|${draft.heightMm}';
    if (_syncedDraftSignature == sig) return;
    _syncedDraftSignature = sig;

    if (_mapsUrlCtrl.text != draft.originalMapsUrl) {
      _mapsUrlCtrl.text = draft.originalMapsUrl;
    }
    if (_cafeNameCtrl.text != draft.cafeDisplayName) {
      _cafeNameCtrl.text = draft.cafeDisplayName;
    }
    if (_headlineCtrl.text != draft.headlineText) {
      _headlineCtrl.text = draft.headlineText;
    }
    if (_ctaCtrl.text != draft.ctaScanText) {
      _ctaCtrl.text = draft.ctaScanText;
    }
    if (_serialCtrl.text != draft.serialNumber) {
      _serialCtrl.text = draft.serialNumber;
    }
    _wifiSsidCtrl.text = draft.wifiSsid;
    _wifiPassCtrl.text = draft.wifiPassword;
    _igCtrl.text = draft.instagramHandle;
    _widthCmCtrl.text = (draft.widthMm / 10.0).toStringAsFixed(1);
    _heightCmCtrl.text = (draft.heightMm / 10.0).toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final studioState = ref.watch(reviewStudioProvider);
    final ctrl = ref.read(reviewStudioProvider.notifier);
    final draft = studioState.draft;
    _syncTextControllers(draft);

    final a4Plan = draft.a4ImpositionPlan();
    final isNfcCard =
        draft.templateKind == ReviewCardTemplateKind.minimalistNfcCard;
    final qrSmallWarn = PrintImpositionMath.isBelowSafeScanSize(
      widthMm: draft.widthMm,
      heightMm: draft.heightMm,
      isDoubleSidedMiniCard: isNfcCard,
    );

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'QR Google Review',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            key: const Key('review_save_card_btn'),
            tooltip: 'Simpan Desain',
            onPressed: studioState.isSaving
                ? null
                : () async {
                    if (widget.previewOnly) {
                      _showUpgradePrompt();
                      return;
                    }
                    await ctrl.saveCurrentCard();
                  },
            icon: studioState.isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.bookmark_add_outlined, size: 22),
          ),
          IconButton(
            key: const Key('review_saved_cards_btn'),
            tooltip: 'Desain Tersimpan',
            onPressed: () => _showSavedCardsSheet(context, studioState, ctrl),
            icon: const Icon(Icons.folder_copy_outlined, size: 21),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isTablet = constraints.maxWidth >= 760;
                if (isTablet) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                    child: Row(
                      key: const Key('review_split_layout'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 5,
                          child: KeyedSubtree(
                            key: const Key('review_left_preview_pane'),
                            child: _buildLivePreviewStage(
                              draft: draft,
                              activeSide: studioState.activeSide,
                              a4Plan: a4Plan,
                              qrSmallWarn: qrSmallWarn,
                              ctrl: ctrl,
                              expandToFill: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 6,
                          child: ListView(
                            key: const Key('review_right_settings_pane'),
                            padding: const EdgeInsets.only(bottom: 12),
                            children: [
                              if (widget.previewOnly) _buildPreviewOnlyBanner(),
                              if (studioState.errorMessage != null ||
                                  studioState.statusMessage != null)
                                _buildStatusAlert(studioState, ctrl),
                              if (_navIndex == 0) ...[
                                _buildMapsLinkStepCard(studioState, ctrl),
                                const SizedBox(height: 10),
                                _buildSizePanel(draft, ctrl),
                                const SizedBox(height: 10),
                                _buildAllInOneShortcutBanner(),
                              ] else if (_navIndex == 1) ...[
                                _buildDesignPanel(draft, ctrl),
                                const SizedBox(height: 10),
                                _buildSizePanel(draft, ctrl),
                              ] else ...[
                                _buildTextPanel(draft, ctrl),
                                const SizedBox(height: 10),
                                _buildRoutingModePanel(draft, studioState, ctrl),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    if (widget.previewOnly) _buildPreviewOnlyBanner(),
                    if (studioState.errorMessage != null ||
                        studioState.statusMessage != null)
                      _buildStatusAlert(studioState, ctrl),
                    if (_navIndex == 0) ...[
                      _buildAllInOneShortcutBanner(),
                      _buildMapsLinkStepCard(studioState, ctrl),
                      const SizedBox(height: 12),
                      _buildLivePreviewStage(
                        draft: draft,
                        activeSide: studioState.activeSide,
                        a4Plan: a4Plan,
                        qrSmallWarn: qrSmallWarn,
                        ctrl: ctrl,
                      ),
                    ] else if (_navIndex == 1) ...[
                      _buildLivePreviewStage(
                        draft: draft,
                        activeSide: studioState.activeSide,
                        a4Plan: a4Plan,
                        qrSmallWarn: qrSmallWarn,
                        ctrl: ctrl,
                      ),
                      const SizedBox(height: 12),
                      _buildDesignPanel(draft, ctrl),
                      const SizedBox(height: 12),
                      _buildSizePanel(draft, ctrl),
                    ] else ...[
                      _buildTextPanel(draft, ctrl),
                      const SizedBox(height: 12),
                      _buildRoutingModePanel(draft, studioState, ctrl),
                    ],
                  ],
                );
              },
            ),
          ),
          _buildStickyActionBar(draft),
        ],
      ),
      bottomNavigationBar: BusinessModuleBottomNavBar(
        currentIndex: _navIndex,
        items: const [
          BusinessModuleNavItem(
            key: Key('review_nav_qr'),
            icon: Icons.qr_code_2_outlined,
            activeIcon: Icons.qr_code_2_rounded,
            label: 'QR Review',
          ),
          BusinessModuleNavItem(
            key: Key('review_nav_design'),
            icon: Icons.palette_outlined,
            activeIcon: Icons.palette_rounded,
            label: 'Design Card',
          ),
          BusinessModuleNavItem(
            key: Key('review_nav_settings'),
            icon: Icons.tune_outlined,
            activeIcon: Icons.tune_rounded,
            label: 'Pengaturan',
          ),
        ],
        onTap: (idx) => setState(() => _navIndex = idx),
      ),
    );
  }

  Widget _buildAllInOneShortcutBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF99F6E4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.dashboard_customize_rounded,
              size: 18, color: Color(0xFF0F766E)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Ingin cetak QR ini bersama Live Brew & Panggil Waiters dalam 1 kartu?',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F766E),
              ),
            ),
          ),
          TextButton(
            key: const Key('review_open_3in1_studio_btn'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AllInOneTableQrStudioScreen(
                    previewOnly: widget.previewOnly,
                  ),
                ),
              );
            },
            child: const Text(
              'Studio 3-in-1',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewOnlyBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
              'Mode Pratinjau — Aktifkan Business Plan untuk simpan cloud & ekspor cetak penuh.',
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

  Widget _buildMapsLinkStepCard(
    ReviewStudioState studioState,
    ReviewStudioController ctrl,
  ) {
    final draft = studioState.draft;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.add_location_alt_rounded,
                  size: 17, color: AppTheme.primaryBrown),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'TEMPEL LINK GOOGLE MAPS KAFE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primaryBrown,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              TextButton.icon(
                key: const Key('review_pick_radar_btn'),
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () async {
                  final picked = await RadarCafePickerSheet.show(context);
                  if (picked != null) {
                    await ctrl.applyRadarPlace(picked);
                  }
                },
                icon: const Icon(Icons.radar_rounded, size: 15),
                label: const Text(
                  'Cari Radar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('review_maps_url_field'),
            controller: _mapsUrlCtrl,
            style: const TextStyle(fontSize: 12.5, color: AppTheme.textDark),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'https://maps.app.goo.gl/... atau google.com/maps/place/...',
              hintStyle:
                  const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
              filled: true,
              fillColor: AppTheme.bgCream,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.borderWarm),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.borderWarm),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton.icon(
                key: const Key('review_paste_url_btn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryBrown,
                  side: const BorderSide(color: AppTheme.borderWarm),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  final clip = await Clipboard.getData(Clipboard.kTextPlain);
                  final txt = clip?.text?.trim() ?? '';
                  if (txt.isNotEmpty) {
                    _mapsUrlCtrl.text = txt;
                    await ctrl.resolveMapsUrl(txt);
                  }
                },
                icon: const Icon(Icons.content_paste_rounded, size: 15),
                label: const Text(
                  'Paste',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('review_resolve_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryBrown,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: studioState.isResolving
                      ? null
                      : () => ctrl.resolveMapsUrl(_mapsUrlCtrl.text),
                  icon: studioState.isResolving
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.auto_fix_high_rounded, size: 16),
                  label: Text(
                    studioState.isResolving
                        ? 'Mengonversi...'
                        : 'Konversi Link Ulasan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F2ED),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_rounded,
                    size: 16, color: Color(0xFF2E7D32)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Target: ${draft.cafeDisplayName} (${draft.resolvedPlaceId})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  key: const Key('review_test_link_btn'),
                  onTap: () => launchExternalUri(Uri.parse(draft.activeQrUrl)),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Tes Form',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryBrown,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.open_in_new_rounded,
                          size: 13, color: AppTheme.primaryBrown),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusAlert(
    ReviewStudioState studioState,
    ReviewStudioController ctrl,
  ) {
    final isErr = studioState.errorMessage != null;
    final msg = studioState.errorMessage ?? studioState.statusMessage ?? '';
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isErr ? const Color(0xFFFDECEA) : const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isErr ? const Color(0xFFEF9A9A) : const Color(0xFFA5D6A7),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isErr ? Icons.error_outline_rounded : Icons.check_circle_outline,
            size: 16,
            color: isErr ? const Color(0xFFC62828) : const Color(0xFF2E7D32),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              msg,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color:
                    isErr ? const Color(0xFFC62828) : const Color(0xFF1B5E20),
              ),
            ),
          ),
          InkWell(
            onTap: ctrl.clearMessages,
            child: const Icon(Icons.close_rounded, size: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildLivePreviewStage({
    required ReviewStudioCardConfig draft,
    required ReviewCardSide activeSide,
    required GridImpositionPlan a4Plan,
    required bool qrSmallWarn,
    required ReviewStudioController ctrl,
    bool expandToFill = false,
  }) {
    final isNfcCard =
        draft.templateKind == ReviewCardTemplateKind.minimalistNfcCard;

    Widget buildCardPaint({required double width, required double height}) {
      return SizedBox(
        width: width,
        height: height,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: RepaintBoundary(
              child: CustomPaint(
                painter: GoogleReviewCardPainter(
                  config: draft,
                  side: activeSide,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEEE5DA),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: Column(
        mainAxisSize: expandToFill ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (expandToFill)
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final maxW = box.maxWidth.isFinite ? box.maxWidth : 280.0;
                  final maxH = box.maxHeight.isFinite ? box.maxHeight : 420.0;
                  var cardW = maxH * draft.aspectRatio;
                  var cardH = maxH;
                  if (cardW > maxW) {
                    cardW = maxW;
                    cardH = cardW / draft.aspectRatio;
                  }
                  return Center(
                    child: buildCardPaint(
                      width: cardW.clamp(120.0, maxW),
                      height: cardH.clamp(120.0, maxH),
                    ),
                  );
                },
              ),
            )
          else
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 270, maxWidth: 230),
                child: AspectRatio(
                  aspectRatio: draft.aspectRatio,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: GoogleReviewCardPainter(
                            config: draft,
                            side: activeSide,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              _InfoChip(
                label:
                    '${(draft.widthMm / 10).toStringAsFixed(1)} × ${(draft.heightMm / 10).toStringAsFixed(1)} cm',
              ),
              _InfoChip(
                label:
                    '300 DPI: ${draft.pixelWidth300Dpi}×${draft.pixelHeight300Dpi} px',
              ),
              if (a4Plan.totalCount > 0)
                _InfoChip(label: 'A4: ${a4Plan.totalCount} stiker/lembar'),
              if (isNfcCard)
                ActionChip(
                  key: const Key('review_flip_side_btn'),
                  avatar: const Icon(Icons.flip_rounded, size: 15),
                  label: Text(
                    activeSide == ReviewCardSide.front
                        ? 'Lihat Sisi Belakang (QR)'
                        : 'Lihat Sisi Depan (NFC)',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: ctrl.toggleCardSide,
                ),
            ],
          ),
          const SizedBox(height: 8),
          UnifiedQrQuickSizeStrip(
            config: ref.watch(unifiedQrPrintProvider),
            keyPrefix: 'review_quick_',
            onSelectPreset: (p) =>
                ref.read(unifiedQrPrintProvider.notifier).selectPreset(p),
            onSwapOrientation: () =>
                ref.read(unifiedQrPrintProvider.notifier).swapOrientation(),
          ),
          if (qrSmallWarn) ...[
            const SizedBox(height: 6),
            const Text(
              'Peringatan: Lebar kode QR < 22 mm berisiko lebih sulit terbaca di kamera jarak jauh.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFFBF360C),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDesignPanel(
    ReviewStudioCardConfig draft,
    ReviewStudioController ctrl,
  ) {
    const accentPalette = [
      ('#D4A373', 'Espresso Gold'),
      ('#2D6A4F', 'Forest Matcha'),
      ('#C2410C', 'Terracotta'),
      ('#1D4ED8', 'Cobalt Blue'),
      ('#9CA3AF', 'Slate Silver'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          key: const Key('review_auto_brand_palette_btn'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.primaryBrown,
            side: const BorderSide(color: AppTheme.borderWarm),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final palette =
                await BrandLogoPaletteService.resolveFromStoreConfig();
            ctrl.updateDraft(draft.copyWith(accentHex: palette.accentHex));
            if (!mounted) return;
            messenger.showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                content: Text(
                  'Warna aksen ${palette.accentHex} diselaraskan dari logo brand Anda!',
                ),
              ),
            );
          },
          icon: const Icon(Icons.palette_outlined, size: 17),
          label: const Text(
            'Sesuaikan Warna Logo Brand',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 10),
        for (final tpl in ReviewCardTemplateKind.values) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: draft.templateKind == tpl
                  ? const Color(0xFFFAF3EC)
                  : AppTheme.surfaceWhite,
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                key: Key('tpl_${tpl.dbValue}'),
                borderRadius: BorderRadius.circular(13),
                onTap: () => ctrl.selectTemplate(tpl),
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: draft.templateKind == tpl
                          ? AppTheme.primaryBrown
                          : AppTheme.borderWarm,
                      width: draft.templateKind == tpl ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        tpl == ReviewCardTemplateKind.minimalistNfcCard
                            ? Icons.nfc_rounded
                            : (tpl == ReviewCardTemplateKind.espressoLuxuryDark ||
                                    tpl == ReviewCardTemplateKind.royalNavyGold
                                ? CupertinoIcons.sparkles
                                : (tpl == ReviewCardTemplateKind.matchaEditorial
                                    ? Icons.eco_rounded
                                    : Icons.qr_code_2_rounded)),
                        color: AppTheme.primaryBrown,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tpl.titleId,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textDark,
                              ),
                            ),
                            Text(
                              tpl.subtitleId,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (draft.templateKind == tpl)
                        const Icon(Icons.check_circle_rounded,
                            color: AppTheme.primaryBrown, size: 19),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in accentPalette)
              ChoiceChip(
                label: Text(item.$2, style: const TextStyle(fontSize: 11.5)),
                selected: draft.accentHex.toUpperCase() == item.$1,
                onSelected: (_) => ctrl.updateDraft(
                  draft.copyWith(accentHex: item.$1),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildSizePanel(
    ReviewStudioCardConfig draft,
    ReviewStudioController ctrl,
  ) {
    final a4 = draft.a4ImpositionPlan();
    final a3 = draft.a3ImpositionPlan();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Ukuran Cetak & Rasio Kartu',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              OutlinedButton.icon(
                key: const Key('review_swap_orientation_btn'),
                onPressed: (draft.widthMm - draft.heightMm).abs() < 1.0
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
            children: [
              for (final preset in ReviewSizePreset.values)
                ChoiceChip(
                  key: Key('size_${preset.code}'),
                  label: Text(
                    preset.labelId,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: draft.sizePreset == preset
                          ? Colors.white
                          : AppTheme.textDark,
                    ),
                  ),
                  selected: draft.sizePreset == preset,
                  showCheckmark: false,
                  selectedColor: AppTheme.primaryBrown,
                  backgroundColor: AppTheme.bgCream,
                  onSelected: (_) => ctrl.selectSizePreset(preset),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Atur Ukuran Fisik Kustom (3.5 cm – 42.0 cm)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _widthCmCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Lebar (cm)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _heightCmCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Tinggi (cm)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryBrown,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                onPressed: () {
                  final wCm = double.tryParse(_widthCmCtrl.text.trim()) ?? 10.5;
                  final hCm =
                      double.tryParse(_heightCmCtrl.text.trim()) ?? 14.8;
                  ctrl.setCustomSizeMm(
                    widthMm: wCm * 10.0,
                    heightMm: hCm * 10.0,
                  );
                },
                child: const Text('Pakai', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F5EF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Bleed 3mm & Garis Potong (Crop Marks)',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
                Switch.adaptive(
                  value: draft.includeBleedCropMarks,
                  activeTrackColor: AppTheme.primaryBrown,
                  onChanged: ctrl.setBleedAndCropMarks,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                '300 DPI: ${draft.pixelWidth300Dpi}×${draft.pixelHeight300Dpi} px',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textMuted,
                ),
              ),
              Text(
                '• A4: ${a4.totalCount}/lbr • A3+: ${a3.totalCount}/lbr',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTextPanel(
    ReviewStudioCardConfig draft,
    ReviewStudioController ctrl,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Bahasa Kartu:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              ChoiceChip(
                label: const Text('Indonesia'),
                selected: draft.languageCode == 'id',
                onSelected: (_) => ctrl.applyLanguage('id'),
              ),
              ChoiceChip(
                label: const Text('English'),
                selected: draft.languageCode == 'en',
                onSelected: (_) => ctrl.applyLanguage('en'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _cafeNameCtrl,
            decoration: const InputDecoration(
              isDense: true,
              labelText: 'Nama Kafe / Roastery',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) =>
                ctrl.updateDraft(draft.copyWith(cafeDisplayName: v)),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _headlineCtrl,
            decoration: const InputDecoration(
              isDense: true,
              labelText: 'Headline Ajakan',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => ctrl.updateDraft(draft.copyWith(headlineText: v)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctaCtrl,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Teks CTA',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) =>
                      ctrl.updateDraft(draft.copyWith(ctaScanText: v)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _serialCtrl,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Serial / @IG',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) =>
                      ctrl.updateDraft(draft.copyWith(serialNumber: v)),
                ),
              ),
            ],
          ),
          if (draft.templateKind == ReviewCardTemplateKind.cafeTableCombo) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _wifiSsidCtrl,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Nama Wi-Fi (SSID)',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) =>
                        ctrl.updateDraft(draft.copyWith(wifiSsid: v)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _wifiPassCtrl,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Password Wi-Fi',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) =>
                        ctrl.updateDraft(draft.copyWith(wifiPassword: v)),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tampilkan Serial Number / Tag',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              Switch.adaptive(
                value: draft.showSerialNumber,
                activeTrackColor: AppTheme.primaryBrown,
                onChanged: (v) =>
                    ctrl.updateDraft(draft.copyWith(showSerialNumber: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoutingModePanel(
    ReviewStudioCardConfig draft,
    ReviewStudioState studioState,
    ReviewStudioController ctrl,
  ) {
    final isDirect =
        draft.routingMode == ReviewQrRoutingMode.directGoogleReview;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RoutingOptionTile(
            selected: isDirect,
            title: 'Direct Google Review URL (Statis Selamanya)',
            subtitle:
                'QR langsung berisi search.google.com/local/writereview?placeid=... tanpa perantara.',
            onTap: () => ctrl.updateDraft(
              draft.copyWith(
                  routingMode: ReviewQrRoutingMode.directGoogleReview),
            ),
          ),
          const SizedBox(height: 8),
          _RoutingOptionTile(
            selected: !isDirect,
            title: 'Smart Tracked Short-Link (Statistik Scan Harian)',
            subtitle: draft.trackedShortUrl != null
                ? 'Hitung jumlah scan harian via ${draft.trackedShortUrl}'
                : 'Simpan kartu sekali untuk mengaktifkan short-link analitik brewcoffee.',
            onTap: () => ctrl.updateDraft(
              draft.copyWith(
                  routingMode: ReviewQrRoutingMode.trackedShortRedirect),
            ),
          ),
          if (draft.id != null && !draft.id!.startsWith('local_')) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total Scan Tercatat: ${studioState.activeAnalytics?.totalScansCount ?? draft.totalScansCount}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryBrown,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => ctrl.refreshAnalytics(draft.id!),
                  child: const Text('Muat Statistik'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStickyActionBar(ReviewStudioCardConfig draft) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        border: const Border(top: BorderSide(color: AppTheme.borderWarm)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryBrown.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: _StickyToolBtn(
                  key: const Key('export_300dpi_btn'),
                  icon: Icons.image_rounded,
                  label: _isExportingImage ? '...' : '300 DPI',
                  onTap: _isExportingImage ? null : () => _export300Dpi(draft),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _StickyToolBtn(
                  key: const Key('export_pdf_btn'),
                  icon: Icons.picture_as_pdf_rounded,
                  label: 'PDF',
                  onTap: () => ExportReviewPdfOptionsSheet.show(
                    context,
                    config: draft,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _StickyToolBtn(
                  key: const Key('export_print_btn'),
                  icon: Icons.print_rounded,
                  label: 'Cetak',
                  onTap: () => _showPrintChoiceMenu(draft),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _StickyToolBtn(
                  key: const Key('export_nfc_btn'),
                  icon: Icons.nfc_rounded,
                  label: 'NFC',
                  primary: true,
                  onTap: () => ReviewNfcWriterSheet.show(
                    context,
                    config: draft,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _export300Dpi(ReviewStudioCardConfig draft) async {
    setState(() => _isExportingImage = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final res = await ReviewCardImageExporter.save300DpiToGallery(draft);
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(res.summaryMessage)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal simpan ke galeri: $e')),
      );
    } finally {
      if (mounted) setState(() => _isExportingImage = false);
    }
  }

  Future<void> _showPrintChoiceMenu(ReviewStudioCardConfig draft) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Pilih Metode Cetak',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.print_rounded,
                    color: AppTheme.primaryBrown),
                title: const Text('Printer Wi-Fi / USB / AirPrint (PDF Presisi)'),
                subtitle: const Text('Cetak ukuran tunggal atau lembar A4/A3+'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  ExportReviewPdfOptionsSheet.show(
                    context,
                    config: draft,
                    directPrintOnSubmit: true,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_rounded,
                    color: Color(0xFF0369A1)),
                title: const Text('Bagikan PNG 300 DPI'),
                subtitle: const Text(
                    'Kirim file PNG resolusi cetak ke WhatsApp / percetakan'),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(sheetCtx);
                  try {
                    await ReviewCardImageExporter.share300DpiPng(draft);
                  } catch (e) {
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(content: Text('Gagal bagikan PNG: $e')),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_rounded,
                    color: AppTheme.primaryBrown),
                title: const Text('Printer Thermal Bluetooth (58mm / 80mm)'),
                subtitle: const Text('Cetak stiker QR kasir langsung via POS'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  ReviewThermalPrintSheet.show(context, config: draft);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showSavedCardsSheet(
    BuildContext context,
    ReviewStudioState studioState,
    ReviewStudioController ctrl,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Desain Stiker Tersimpan',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 10),
              if (studioState.savedCards.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Text(
                    'Belum ada desain tersimpan. Ketuk ikon Bookmark di kanan atas untuk menyimpan konfigurasi.',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: studioState.savedCards.length,
                    itemBuilder: (_, idx) {
                      final card = studioState.savedCards[idx];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: AppTheme.bgCream,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              ctrl.loadCardIntoEditor(card);
                              Navigator.pop(sheetCtx);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          card.cafeDisplayName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          '${card.templateKind.titleId} • ${card.serialNumber}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 18),
                                    onPressed: () {
                                      ctrl.deleteSavedCard(card);
                                      Navigator.pop(sheetCtx);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showUpgradePrompt() {
    SubscriptionCheckoutSheet.show(context, plan: SubscriptionPlan.business);
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  const _InfoChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AppTheme.textDark,
        ),
      ),
    );
  }
}

class _RoutingOptionTile extends StatelessWidget {
  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoutingOptionTile({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFAF3EC) : AppTheme.bgCream,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppTheme.primaryBrown : AppTheme.borderWarm,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppTheme.primaryBrown : AppTheme.textMuted,
                size: 19,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      subtitle,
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
    );
  }
}

class _StickyToolBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool primary;

  const _StickyToolBtn({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? AppTheme.primaryBrown : const Color(0xFFF6F1EA),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: primary
                ? null
                : Border.all(color: AppTheme.borderWarm),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: primary ? Colors.white : AppTheme.primaryBrown,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: primary ? Colors.white : AppTheme.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
