import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/utils/external_url_launcher.dart';
import '../../../../data/roastery_catalog.dart';
import '../../../../services/seed_data.dart';
import '../../../../theme/app_theme.dart';
import '../../../admin_control/controllers/system_control_sync_controller.dart';
import '../../../admin_control/models/admin_control_models.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../bean_scanner/widgets/smart_bean_camera_popup_modal.dart';
import '../../../qris_billing/presentation/screens/subscription_plan_selector_screen.dart';
import '../../data/live_brew_v2_api_service.dart';
import '../../domain/live_brew_mirror_models.dart';
import '../controllers/live_brew_mirror_controller.dart';
import '../screens/live_brew_active_timer_screen.dart';
import '../services/live_brew_qr_card_exporter.dart';
import 'live_brew_reaction_overlay.dart';
import 'live_brew_seat_grid_picker.dart';
import 'live_brew_tier_gate_card.dart';
import 'smart_bean_quick_selector_sheet.dart';
import 'world_recipe_live_picker_sheet.dart';

/// Tab 1 (`Live Brew`): Ergonomic Setup -> Full-Screen Live Brewing Timer.
/// Eliminates horizontal swipe fatigue using World-Recipe Search Picker + 1-Tap OCR Bean Scanner.
class BrewerLiveStudioTab extends ConsumerStatefulWidget {
  const BrewerLiveStudioTab({super.key});

  @override
  ConsumerState<BrewerLiveStudioTab> createState() =>
      _BrewerLiveStudioTabState();
}

class _BrewerLiveStudioTabState extends ConsumerState<BrewerLiveStudioTab> {
  late final Map<String, dynamic> _defaultRecipe;
  late final Map<String, dynamic> _defaultBean;

  @override
  void initState() {
    super.initState();
    final recipes = SeedData.getDefaultRecipes();
    _defaultRecipe = recipes.isNotEmpty
        ? Map<String, dynamic>.from(recipes.first)
        : <String, dynamic>{
            'title': 'V60 Clarity Pour Over',
            'method': 'Hario V60',
            'coffeeWeightGrams': 15,
            'totalWaterWeightGrams': 225,
            'waterTempCelsius': 92,
            'totalTimeSeconds': 180,
            'steps': const [
              {'title': 'Blooming 45ml', 'durationSeconds': 45, 'waterAddedGrams': 45},
              {'title': 'Tuangan Kedua 90ml', 'durationSeconds': 45, 'waterAddedGrams': 90},
              {'title': 'Ekstraksi Akhir 90ml', 'durationSeconds': 90, 'waterAddedGrams': 90},
            ],
          };

    final roasteries = RoasteryCatalog.list;
    if (roasteries.isNotEmpty) {
      final r = roasteries.first;
      final item = r.lineups.isNotEmpty ? r.lineups.first : null;
      _defaultBean = {
        'name': item?.name ?? r.specialties,
        'roastery': r.name,
        'origin': item?.origin ?? r.location,
        'process': item?.process ?? 'Washed',
        'roast_level': item?.roastProfile ?? 'Light-Medium',
        'tasting_notes': (item?.tastingNotes ?? 'Floral, Sweet Citrus, Cocoa')
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
      };
    } else {
      _defaultBean = {
        'name': 'Specialty Arabika House Reserve',
        'roastery': 'Coffee Labs Slow Bar',
        'origin': 'Jawa Barat',
        'process': 'Washed',
        'tasting_notes': const ['Floral', 'Caramel', 'Citrus'],
      };
    }
  }

  Map<String, dynamic> _effectiveBean(LiveBrewMirrorState state) =>
      state.draftBean ?? _defaultBean;

  Map<String, dynamic> _effectiveRecipe(LiveBrewMirrorState state) =>
      state.draftRecipe ?? _defaultRecipe;

  String _formatBeanSubtitle(Map<String, dynamic> bean) {
    final origin = (bean['origin'] ?? '').toString().trim();
    final process = (bean['process'] ?? '').toString().trim();
    final rawNotes = bean['tasting_notes'];
    final notesStr = rawNotes is List
        ? rawNotes.take(3).join(', ')
        : (rawNotes ?? '').toString();
    return [origin, process, notesStr]
        .where((s) => s.trim().isNotEmpty)
        .join(' · ');
  }

  String _formatRecipeSubtitle(Map<String, dynamic> rec) {
    final method = (rec['method'] ?? rec['category'] ?? 'Manual Brew').toString();
    final dose = ((rec['coffeeWeightGrams'] as num?) ?? 15).toInt();
    final water = ((rec['totalWaterWeightGrams'] as num?) ?? 225).toInt();
    final temp = ((rec['waterTempCelsius'] as num?) ?? 92).toInt();
    final stepsCount = (rec['steps'] as List?)?.length ?? 3;
    var dur = (rec['totalTimeSeconds'] as num?)?.toInt() ?? 0;
    if (dur <= 0 && rec['steps'] is List) {
      for (final s in (rec['steps'] as List)) {
        if (s is Map) {
          dur += ((s['durationSeconds'] ?? s['timeSeconds'] ?? 30) as num).toInt();
        }
      }
    }
    if (dur <= 0) dur = 180;
    final mm = (dur ~/ 60).toString().padLeft(2, '0');
    final ss = (dur % 60).toString().padLeft(2, '0');
    return '$method · ${dose}g : ${water}ml · $temp°C · $stepsCount tahap · $mm:$ss';
  }

  Future<void> _openTargetSeatPicker(
    LiveBrewMirrorState state,
    LiveBrewAccessConfig lbCfg,
    bool canManageTables,
  ) async {
    final ctrl = ref.read(liveBrewMirrorProvider.notifier);
    final guestCtrl = TextEditingController(text: state.draftCustomerName);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Consumer(
        builder: (_, innerRef, _) {
          final liveSt = innerRef.watch(liveBrewMirrorProvider);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              14,
              18,
              20 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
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
                  'Pilih Target Meja & Nama Tamu',
                  style: TextStyle(
                    color: AppTheme.textDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: guestCtrl,
                  onChanged: ctrl.setDraftCustomerName,
                  style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Nama Pelanggan / Penonton',
                    filled: true,
                    fillColor: Colors.white,
                    isDense: true,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.borderWarm),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.primaryBrown),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                LiveBrewSeatGridPicker(
                  seats: liveSt.seats,
                  selectedSeatId: liveSt.selectedSeatId,
                  canManageTableStudio: canManageTables,
                  requiredStudioTierLabel:
                      LiveBrewAccessConfig.requiredTierLabel(
                    lbCfg.tableQrStudioMinTier,
                  ),
                  isLoading: liveSt.isLoadingBusiness,
                  onRefresh: ctrl.loadBusinessStudio,
                  onSelectSeat: (seatId) {
                    ctrl.selectSeatAndOrderItem(
                      seatId: seatId,
                      customerName: guestCtrl.text.trim(),
                    );
                    Navigator.pop(ctx);
                  },
                  onUpgradeStudio: () {
                    Navigator.pop(ctx);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SubscriptionPlanSelectorScreen(
                          initialTier:
                              LiveBrewAccessConfig.recommendedUpgradeTier(
                            lbCfg.tableQrStudioMinTier,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _scanBeanViaOcrCamera() async {
    final ctrl = ref.read(liveBrewMirrorProvider.notifier);
    final resolved = await SmartBeanCameraPopupModal.scanForBean(context);
    if (!mounted || resolved == null) return;
    await ctrl.setDraftBean(SmartBeanQuickSelectorSheet.resolvedBeanToMap(resolved));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('OCR Biji "${resolved.beanName}" berhasil diterapkan!'),
      ),
    );
  }

  Future<void> _openBeanSelectorSheet(Map<String, dynamic> currentBean) async {
    final ctrl = ref.read(liveBrewMirrorProvider.notifier);
    final picked = await SmartBeanQuickSelectorSheet.show(
      context,
      initialBean: currentBean,
    );
    if (!mounted || picked == null) return;
    await ctrl.setDraftBean(picked);
  }

  Future<void> _openRecipePickerSheet(Map<String, dynamic> currentRecipe) async {
    final ctrl = ref.read(liveBrewMirrorProvider.notifier);
    final picked = await WorldRecipeLivePickerSheet.show(
      context,
      selectedTitle: currentRecipe['title']?.toString(),
    );
    if (!mounted || picked == null) return;
    await ctrl.setDraftRecipe(picked);
  }

  Future<void> _startAndOpenFullscreenTimer() async {
    final ctrl = ref.read(liveBrewMirrorProvider.notifier);
    final snap = await ctrl.startDraftLiveBrewSession(
      fallbackRecipe: _defaultRecipe,
      fallbackBean: _defaultBean,
    );
    if (!mounted || snap == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const LiveBrewActiveTimerScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(liveBrewMirrorProvider);
    final ctrl = ref.read(liveBrewMirrorProvider.notifier);
    final lbCfg = ref.watch(liveBrewControlProvider);
    final authUser = ref.watch(authControllerProvider).value;
    final bool isAdmin = (authUser?.isAdmin ?? false) || state.isAdminUser;
    final String effectiveTier = authUser != null
        ? (authUser.isBusiness
            ? 'business'
            : LiveBrewAccessConfig.normalizeTier(authUser.tier))
        : state.userTier;
    final bool canBroadcast =
        lbCfg.canBroadcast(userTier: effectiveTier, isAdmin: isAdmin);
    final bool canManageTables =
        lbCfg.canUseTableStudio(userTier: effectiveTier, isAdmin: isAdmin) ||
            state.isBusinessUser;

    if (!canBroadcast) {
      final tierLabel = LiveBrewAccessConfig.requiredTierLabel(
        lbCfg.broadcastMinTier,
      );
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: LiveBrewTierGateCard(
            title: 'Siaran Live Brew ($tierLabel)',
            defaultDescription:
                'Admin mengatur fitur menyiarkan Live Brew 1:1 untuk paket Coffee Labs $tierLabel atau lebih tinggi.',
            requiredTierLabel: tierLabel,
            recommendedUpgradeTier: LiveBrewAccessConfig.recommendedUpgradeTier(
              lbCfg.broadcastMinTier,
            ),
            isDisabledGlobally: !lbCfg.isLiveBrewEnabled,
            customMessage: lbCfg.customUpsellMessage,
          ),
        ),
      );
    }

    final session = state.activeSession;
    final bean = _effectiveBean(state);
    final recipe = _effectiveRecipe(state);
    final seatMatches =
        state.seats.where((s) => s.id == state.selectedSeatId).toList();
    final selectedSeat = seatMatches.isNotEmpty ? seatMatches.first : null;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            // Active Broadcast Quick-Resume Card (if session already active)
            if (session != null) ...[
              _ActiveBroadcastBannerCard(
                session: session,
                onOpenTimer: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const LiveBrewActiveTimerScreen(),
                  ),
                ),
                onStop: ctrl.stopBroadcast,
              ),
              const SizedBox(height: 12),
            ],

            // Target Seat & Customer Pill
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () =>
                  _openTargetSeatPicker(state, lbCfg, canManageTables),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: Row(
                  children: [
                    Icon(
                      selectedSeat != null
                          ? Icons.table_restaurant_rounded
                          : Icons.sensors_rounded,
                      color: AppTheme.primaryBrown,
                      size: 18,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedSeat != null
                                ? 'Target Siaran: ${selectedSeat.seatLabel} (${selectedSeat.zoneArea})'
                                : 'Target Siaran: Siaran Personal (Kode 13-Digit)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textDark,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Tamu: ${state.draftCustomerName}${state.selectedOrderItemId != null ? ' · Terhubung ke Pesanan Meja' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.bgCream,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.borderWarm),
                      ),
                      child: const Text(
                        'Ganti',
                        style: TextStyle(
                          color: AppTheme.primaryBrown,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 1. BIJI KOPI YANG DIGUNAKAN (with 1-Tap OCR Camera Icon!)
            const _SetupSectionLabel(
              text: '1. BIJI KOPI YANG DIGUNAKAN (TAMPIL DI HP PELANGGAN)',
            ),
            const SizedBox(height: 7),
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _openBeanSelectorSheet(bean),
              child: Container(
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
                            Icons.coffee_rounded,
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
                                '${bean['name'] ?? 'Specialty Coffee'} • ${bean['roastery'] ?? 'Roastery'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textDark,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatBeanSubtitle(bean),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 11.5,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _scanBeanViaOcrCamera,
                            icon: const Icon(Icons.camera_alt_rounded, size: 16),
                            label: const Text(
                              'Scan OCR',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryBrown,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openBeanSelectorSheet(bean),
                            icon: const Icon(Icons.search_rounded, size: 16),
                            label: const Text(
                              'Cari / Manual',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.primaryBrown,
                              side: const BorderSide(color: AppTheme.borderWarm),
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 2. RESEP & METODE SEDUH (World-Recipe Full Search Picker!)
            const _SetupSectionLabel(
              text: '2. RESEP & METODE SEDUH (CARI ALA WORLD RECIPE)',
            ),
            const SizedBox(height: 7),
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _openRecipePickerSheet(recipe),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        CupertinoIcons.drop_fill,
                        color: Color(0xFFB45309),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (recipe['title'] ?? 'Manual Brew').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textDark,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatRecipeSubtitle(recipe),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 11.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.bgCream,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.borderWarm),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.search,
                            size: 13,
                            color: AppTheme.primaryBrown,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Cari',
                            style: TextStyle(
                              color: AppTheme.primaryBrown,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (state.broadcastError != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(
                  state.broadcastError!,
                  style: const TextStyle(
                    color: Color(0xFF991B1B),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),

            // 3. PRIMARY CTA -> FULL-SCREEN LIVE BREWING TIMER
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: state.isStartingSession
                    ? null
                    : _startAndOpenFullscreenTimer,
                icon: state.isStartingSession
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(CupertinoIcons.play_circle_fill, size: 21),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    session != null
                        ? 'Buka Full-Screen Brewing Timer'
                        : 'Mulai Live Brew & Buka Timer',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBrown,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ),
          ],
        ),
        const Positioned.fill(child: LiveBrewReactionOverlay()),
      ],
    );
  }
}

class _SetupSectionLabel extends StatelessWidget {
  final String text;
  const _SetupSectionLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppTheme.textMuted,
        fontSize: 10.8,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.4,
      ),
    );
  }
}

class _ActiveBroadcastBannerCard extends StatelessWidget {
  final LiveSessionMirrorSnapshot session;
  final VoidCallback onOpenTimer;
  final VoidCallback onStop;

  const _ActiveBroadcastBannerCard({
    required this.session,
    required this.onOpenTimer,
    required this.onStop,
  });

  void _showQrBottomSheet(BuildContext context, String liveUrl) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderWarm,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              session.selectedRecipeTitle ?? 'QR Siaran Live Brew',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.borderWarm),
              ),
              child: QrImageView(
                data: liveUrl,
                size: 168,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: liveUrl));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          behavior: SnackBarBehavior.floating,
                          content: Text('Tautan Live Brew disalin.'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 15),
                    label: const Text('Salin Link'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryBrown,
                      side: const BorderSide(color: AppTheme.borderWarm),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      LiveBrewQrCardExporter.shareQrCardWithCaption(
                        liveUrl: liveUrl,
                        title: session.selectedRecipeTitle ??
                            'Coffee Labs Live Brew',
                        subtitle: session.selectedMethodName,
                        baristaName: session.brewerDisplayName,
                        specLine:
                            '${session.targetDoseG.toStringAsFixed(0)}g : ${session.targetWaterMl.toStringAsFixed(0)}ml · ${session.currentTempC.toStringAsFixed(0)}°C',
                      );
                    },
                    icon: const Icon(Icons.share_rounded, size: 15),
                    label: const Text('Kirim QR (WA)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBrown,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liveUrl = LiveBrewV2ApiService.normalizePublicShareUrl(session.shareUrl);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF16A34A).withValues(alpha: 0.5),
          width: 1.4,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.sensors_rounded,
              color: Color(0xFFDC2626),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${session.activeViewersCount} menonton · ${session.cheersCount} reaksi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF15803D),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _miniBtn('Timer', Icons.timer_rounded, onOpenTimer),
                    _miniBtn(
                      'Munculkan QR Code',
                      Icons.qr_code_2_rounded,
                      () => _showQrBottomSheet(context, liveUrl),
                    ),
                    _miniBtn('Salin', Icons.copy_rounded, () {
                      Clipboard.setData(ClipboardData(text: liveUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          behavior: SnackBarBehavior.floating,
                          content: Text('Tautan Live Brew disalin.'),
                        ),
                      );
                    }),
                    _miniBtn('Web', Icons.open_in_browser_rounded, () {
                      launchExternalUri(Uri.parse(liveUrl));
                    }),
                    _miniBtn('Tutup', Icons.stop_circle_outlined, onStop),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniBtn(String label, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4.5),
        decoration: BoxDecoration(
          color: AppTheme.bgCream,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.borderWarm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: AppTheme.primaryBrown),
            const SizedBox(width: 3),
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
