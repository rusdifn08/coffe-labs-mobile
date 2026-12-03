import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/utils/external_url_launcher.dart';
import '../../../../data/roastery_catalog.dart';
import '../../../../repositories/recipe_repository.dart';
import '../../../../screens/add_recipe_screen.dart';
import '../../../../services/seed_data.dart';
import '../../../../theme/app_theme.dart';
import '../../../../utils/barista_utils.dart';
import '../../../admin_control/controllers/system_control_sync_controller.dart';
import '../../../admin_control/models/admin_control_models.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../bean_scanner/widgets/smart_bean_camera_popup_modal.dart';
import '../../../qris_billing/presentation/screens/subscription_plan_selector_screen.dart';
import '../../data/live_brew_v2_api_service.dart';
import '../../domain/live_brew_mirror_models.dart';
import '../../domain/services/smart_brew_template_engine.dart';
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
  List<Map<String, dynamic>> _catalogRecipes = const [];
  String _selectedSeatZoneFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    final recipes = SeedData.getDefaultRecipes();
    _catalogRecipes = recipes;
    _defaultRecipe = recipes.isNotEmpty
        ? Map<String, dynamic>.from(recipes.first)
        : <String, dynamic>{
            'title': 'V60 Clarity Pour Over',
            'author': 'Coffee Labs Champion',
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
    Future.microtask(() => _refreshCatalogRecipes(forceRefresh: false));

    final roasteries = RoasteryCatalog.list;
    if (roasteries.isNotEmpty) {
      final r = roasteries.first;
      final item = r.lineups.isNotEmpty ? r.lineups.first : null;
      _defaultBean = {
        'name': item?.name ?? r.specialties,
        'roastery': r.name,
        'roastery_image': r.imageUrl,
        'origin': item?.origin ?? r.location,
        'process': item?.process ?? 'Washed',
        'variety': item?.variety ?? '',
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
        'variety': 'Arabika',
        'tasting_notes': const ['Floral', 'Caramel', 'Citrus'],
      };
    }
  }

  Map<String, dynamic> _effectiveBean(LiveBrewMirrorState state) =>
      state.draftBean ?? _defaultBean;

  Map<String, dynamic> _effectiveRecipe(LiveBrewMirrorState state) =>
      state.draftRecipe ?? _defaultRecipe;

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
                  'Detail Meja & Nama Tamu',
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

  Future<void> _refreshCatalogRecipes({bool forceRefresh = true}) async {
    try {
      final repo = ref.read(recipeRepositoryProvider);
      final all = await repo.getRecipes(forceRefresh: forceRefresh);
      if (!mounted || all.isEmpty) return;
      setState(() => _catalogRecipes = all);
    } catch (_) {}
  }

  Future<void> _openCreateCustomRecipeFlow() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddRecipeScreen()),
    );
    await _refreshCatalogRecipes(forceRefresh: true);
    if (!mounted) return;
    final customs = SmartBrewTemplateEngine.recommendCatalogRecipes(
      profile: SmartBrewTemplateProfile.myRecipes,
      catalog: _catalogRecipes,
      bean: _effectiveBean(ref.read(liveBrewMirrorProvider)),
      limit: 6,
    );
    if (customs.isNotEmpty) {
      await ref.read(liveBrewMirrorProvider.notifier).applySmartTemplateProfile(
            SmartBrewTemplateProfile.myRecipes,
            fallbackRecipe: customs.first,
            fallbackBean: _effectiveBean(ref.read(liveBrewMirrorProvider)),
            catalog: _catalogRecipes,
          );
    }
  }

  Future<void> _openRecipePickerSheet(Map<String, dynamic> currentRecipe) async {
    final ctrl = ref.read(liveBrewMirrorProvider.notifier);
    final picked = await WorldRecipeLivePickerSheet.show(
      context,
      selectedTitle: currentRecipe['title']?.toString(),
    );
    await _refreshCatalogRecipes(forceRefresh: true);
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

            // Target Meja & Customer Inline Grid (5x3 Scrollable + Zone Filters)
            _buildSeatGridSection(
              state: state,
              ctrl: ctrl,
              selectedSeat: selectedSeat,
              lbCfg: lbCfg,
              canManageTables: canManageTables,
            ),
            const SizedBox(height: 14),

            // 1. BIJI KOPI YANG DIGUNAKAN (5x1 Card Grid + Scan OCR + More / Cari)
            _buildBeanGridSection(
              ctrl: ctrl,
              selectedBean: bean,
            ),
            const SizedBox(height: 14),

            // 2. RESEP & METODE SEDUH
            _buildRecipeGridSection(
              state: state,
              ctrl: ctrl,
              selectedRecipe: recipe,
              selectedBean: bean,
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

  List<Map<String, dynamic>> _featuredBeans(Map<String, dynamic> selected) {
    final result = <Map<String, dynamic>>[];
    final seenNames = <String>{};

    void addBean(Map<String, dynamic> item) {
      final key =
          '${(item['name'] ?? '').toString().toLowerCase()}|${(item['roastery'] ?? '').toString().toLowerCase()}';
      if (seenNames.add(key)) {
        result.add(item);
      }
    }

    for (final roastery in RoasteryCatalog.list) {
      for (final lineup in roastery.lineups) {
        addBean({
          'name': lineup.name,
          'roastery': roastery.name,
          'roastery_image': roastery.imageUrl,
          'origin': lineup.origin,
          'process': lineup.process,
          'variety': lineup.variety,
          'roast_level': lineup.roastProfile,
          'tasting_notes': lineup.tastingNotes
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList(),
        });
        if (result.length >= 5) break;
      }
      if (result.length >= 5) break;
    }

    if (result.isEmpty) {
      addBean(Map<String, dynamic>.from(_defaultBean));
    }

    final selectedKey =
        '${(selected['name'] ?? '').toString().toLowerCase()}|${(selected['roastery'] ?? '').toString().toLowerCase()}';
    final alreadyVisible = result.any(
      (b) =>
          '${(b['name'] ?? '').toString().toLowerCase()}|${(b['roastery'] ?? '').toString().toLowerCase()}' ==
          selectedKey,
    );
    if (!alreadyVisible) {
      result.insert(0, selected);
      if (result.length > 5) {
        result.removeLast();
      }
    }
    return result.take(5).toList();
  }

  List<Map<String, dynamic>> _featuredRecipes({
    required Map<String, dynamic> selected,
    required SmartBrewTemplateProfile profile,
    required Map<String, dynamic> bean,
  }) {
    final recommendations = SmartBrewTemplateEngine.recommendCatalogRecipes(
      profile: profile,
      catalog: _catalogRecipes,
      bean: bean,
      limit: 6,
    );

    if (profile == SmartBrewTemplateProfile.myRecipes) {
      return recommendations;
    }

    final result = List<Map<String, dynamic>>.from(recommendations);
    if (result.isEmpty) {
      result.add(Map<String, dynamic>.from(_defaultRecipe));
    }

    final selectedTitle =
        (selected['title'] ?? '').toString().trim().toLowerCase();
    final alreadyVisible = result.any(
      (r) => (r['title'] ?? '').toString().trim().toLowerCase() == selectedTitle,
    );
    if (!alreadyVisible && selectedTitle.isNotEmpty) {
      result.insert(0, Map<String, dynamic>.from(selected));
      if (result.length > 6) {
        result.removeLast();
      }
    }
    return result.take(6).toList();
  }

  Future<void> _editGuestNameDialog(
    LiveBrewMirrorState state,
    LiveBrewMirrorController ctrl,
  ) async {
    final nameCtrl = TextEditingController(text: state.draftCustomerName);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nama Tamu Siaran'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Nama Pelanggan / Meja',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryBrown),
            onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    if (updated != null && updated.isNotEmpty) {
      ctrl.setDraftCustomerName(updated);
    }
  }

  Widget _buildSeatGridSection({
    required LiveBrewMirrorState state,
    required LiveBrewMirrorController ctrl,
    required CafeSeatModel? selectedSeat,
    required LiveBrewAccessConfig lbCfg,
    required bool canManageTables,
  }) {
    final zones = <String>['Semua'];
    for (final s in state.seats) {
      final z = s.zoneArea.trim();
      if (z.isNotEmpty && !zones.contains(z)) {
        zones.add(z);
      }
    }
    final activeZone = zones.contains(_selectedSeatZoneFilter)
        ? _selectedSeatZoneFilter
        : 'Semua';
    final filteredSeats = activeZone == 'Semua'
        ? state.seats
        : state.seats.where((s) => s.zoneArea.trim() == activeZone).toList();
    final totalEntries = 1 + filteredSeats.length;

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
              const Icon(
                Icons.table_restaurant_rounded,
                color: Color(0xFF15803D),
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedSeat != null
                          ? '${selectedSeat.seatLabel} • ${selectedSeat.zoneArea}'
                          : (!state.isSeatPickerExpanded
                              ? 'Siaran Personal • Kode 13-Digit'
                              : 'Pilih Meja / Siaran'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      !state.isSeatPickerExpanded
                          ? 'Meja sudah dipilih — ketuk Ganti Meja untuk memilih meja lain'
                          : 'Pilih meja — daftar lain otomatis diringkas setelah dipilih',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10.8,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () => _editGuestNameDialog(state, ctrl),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.bgCream,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AppTheme.borderWarm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 13,
                        color: AppTheme.primaryBrown,
                      ),
                      const SizedBox(width: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 110),
                        child: Text(
                          state.draftCustomerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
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
              const SizedBox(width: 6),
              OutlinedButton(
                key: const Key('live_brew_manage_seats_btn'),
                onPressed: () =>
                    _openTargetSeatPicker(state, lbCfg, canManageTables),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryBrown,
                  side: const BorderSide(color: AppTheme.borderWarm),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: const Size(0, 30),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                child: const Text(
                  'Detail',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          if (!state.isSeatPickerExpanded) ...[
            const SizedBox(height: 10),
            _buildCollapsedSelectedSeatCard(
              state: state,
              ctrl: ctrl,
              selectedSeat: selectedSeat,
            ),
          ] else ...[
            if (zones.length > 1 || state.seats.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (zones.length > 1)
                    ...zones.map((zone) {
                      final selected = zone == activeZone;
                      return ChoiceChip(
                        key: Key('live_brew_zone_chip_$zone'),
                        label: Text(zone),
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _selectedSeatZoneFilter = zone),
                        selectedColor: const Color(0xFF15803D),
                        labelStyle: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : AppTheme.textDark,
                        ),
                        visualDensity: VisualDensity.compact,
                      );
                    }),
                  if (state.seats.isNotEmpty)
                    _buildPostLiveStatusPill(state: state, ctrl: ctrl),
                ],
              ),
            ],
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 900
                    ? 5
                    : (constraints.maxWidth >= 560 ? 3 : 2);
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 332),
                  child: GridView.builder(
                    key: const Key('live_brew_seat_card_grid'),
                    shrinkWrap: true,
                    physics: totalEntries <= cols * 3
                        ? const NeverScrollableScrollPhysics()
                        : null,
                    itemCount: totalEntries,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      mainAxisExtent: 104,
                    ),
                    itemBuilder: (context, index) {
                      final CafeSeatModel? seat =
                          index == 0 ? null : filteredSeats[index - 1];
                      final isSelected = seat == null
                          ? selectedSeat == null
                          : selectedSeat?.id == seat.id;
                      final title =
                          seat == null ? 'Siaran Personal' : seat.seatLabel;
                      final subtitle =
                          seat == null ? 'Kode 13-Digit' : seat.zoneArea;
                      final isLive = seat?.isLiveBrewingActive ?? false;
                      final parsed = seat?.parsedDisplayLabel;
                      final visual = _seatVisualStatus(seat);

                      return Material(
                        color: isSelected
                            ? const Color(0xFFECFDF5)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          key: Key(
                            seat == null
                                ? 'live_brew_seat_card_personal'
                                : 'live_brew_seat_card_${seat.id}',
                          ),
                          borderRadius: BorderRadius.circular(14),
                          hoverColor: const Color(0xFFD1FAE5),
                          splashColor: const Color(0xFFA7F3D0),
                          onTap: () {
                            if (seat == null) {
                              ctrl.selectSeatAndOrderItem(seatId: null);
                            } else {
                              ctrl.selectSeatAndOrderItem(
                                seatId: seat.id,
                                customerName: seat.seatLabel,
                              );
                            }
                          },
                          onLongPress: seat == null
                              ? null
                              : () => _openSeatStatusQuickSheet(seat, ctrl),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF16A34A)
                                    : (isLive
                                        ? const Color(0xFFDC2626)
                                            .withValues(alpha: 0.45)
                                        : AppTheme.borderWarm),
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      seat == null
                                          ? Icons.sensors_rounded
                                          : (seat.seatKind == CafeSeatKind.meja
                                              ? Icons.table_restaurant_rounded
                                              : Icons.chair_rounded),
                                      size: 14,
                                      color: isSelected
                                          ? const Color(0xFF15803D)
                                          : AppTheme.primaryBrown,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: _buildSeatStatusPill(
                                        seat: seat,
                                        statusColor: visual.color,
                                        statusText: visual.label,
                                        ctrl: ctrl,
                                      ),
                                    ),
                                    if (isSelected) ...[
                                      const SizedBox(width: 3),
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        size: 15,
                                        color: Color(0xFF16A34A),
                                      ),
                                    ],
                                  ],
                                ),
                                if (seat != null &&
                                    parsed != null &&
                                    parsed.hasNumber)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? const Color(0xFFD1FAE5)
                                              : const Color(0xFFF3ECE1),
                                          borderRadius:
                                              BorderRadius.circular(5),
                                        ),
                                        child: Text(
                                          parsed.prefix,
                                          style: TextStyle(
                                            color: isSelected
                                                ? const Color(0xFF15803D)
                                                : AppTheme.primaryBrown,
                                            fontSize: 8.8,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          parsed.number,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: isSelected
                                                ? const Color(0xFF14532D)
                                                : AppTheme.textDark,
                                            fontSize: 19,
                                            fontWeight: FontWeight.w900,
                                            height: 1.0,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                else
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isSelected
                                          ? const Color(0xFF14532D)
                                          : AppTheme.textDark,
                                      fontSize: 12.6,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isSelected
                                        ? const Color(0xFF15803D)
                                        : AppTheme.textMuted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  ({Color color, String label}) _seatVisualStatus(CafeSeatModel? seat) {
    if (seat == null) {
      return (color: AppTheme.primaryBrown, label: 'Publik');
    }
    if (seat.isLiveBrewingActive) {
      return (color: const Color(0xFFDC2626), label: 'Live');
    }
    if (seat.activeItemsCount > 0) {
      return (
        color: const Color(0xFFEA580C),
        label: '${seat.activeItemsCount} Order',
      );
    }
    final occupancy = seat.effectiveOccupancy;
    switch (occupancy) {
      case CafeSeatOccupancy.dipesan:
        return (color: const Color(0xFFD97706), label: occupancy.labelId);
      case CafeSeatOccupancy.terisi:
        return (color: const Color(0xFF2563EB), label: occupancy.labelId);
      case CafeSeatOccupancy.tersedia:
        return (color: const Color(0xFF16A34A), label: occupancy.labelId);
    }
  }

  Widget _buildSeatStatusPill({
    required CafeSeatModel? seat,
    required Color statusColor,
    required String statusText,
    required LiveBrewMirrorController ctrl,
  }) {
    return Material(
      color: statusColor.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        key: seat == null ? null : Key('live_brew_seat_status_${seat.id}'),
        borderRadius: BorderRadius.circular(6),
        onTap: seat == null ? null : () => _openSeatStatusQuickSheet(seat, ctrl),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (seat != null) ...[
                const SizedBox(width: 1),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 11,
                  color: statusColor,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPostLiveStatusPill({
    required LiveBrewMirrorState state,
    required LiveBrewMirrorController ctrl,
  }) {
    return Material(
      color: AppTheme.bgCream,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: const Key('live_brew_post_live_status_btn'),
        borderRadius: BorderRadius.circular(999),
        onTap: () => _openPostLiveDefaultSheet(ctrl),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTheme.borderWarm),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_mode_rounded,
                size: 13,
                color: AppTheme.primaryBrown,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  'Setelah Live: ${state.postLiveOccupancy.labelId}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textDark,
                    fontSize: 10.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 14,
                color: AppTheme.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCollapsedSelectedSeatCard({
    required LiveBrewMirrorState state,
    required LiveBrewMirrorController ctrl,
    required CafeSeatModel? selectedSeat,
  }) {
    final visual = _seatVisualStatus(selectedSeat);
    final parsed = selectedSeat?.parsedDisplayLabel;
    final bannerKey = Key(
      selectedSeat != null
          ? 'live_brew_selected_seat_banner_${selectedSeat.id}'
          : 'live_brew_selected_seat_banner_personal',
    );
    return Container(
      key: bannerKey,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF16A34A), width: 1.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                selectedSeat == null
                    ? Icons.sensors_rounded
                    : (selectedSeat.seatKind == CafeSeatKind.meja
                        ? Icons.table_restaurant_rounded
                        : Icons.chair_rounded),
                size: 18,
                color: const Color(0xFF15803D),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: selectedSeat != null &&
                        parsed != null &&
                        parsed.hasNumber
                    ? Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD1FAE5),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              parsed.prefix,
                              style: const TextStyle(
                                color: Color(0xFF15803D),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            parsed.number,
                            style: const TextStyle(
                              color: Color(0xFF14532D),
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              selectedSeat.zoneArea,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF15803D),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Text(
                        selectedSeat?.seatLabel ??
                            'Siaran Personal • Kode 13-Digit',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF14532D),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: Color(0xFF16A34A),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildSeatStatusPill(
                seat: selectedSeat,
                statusColor: visual.color,
                statusText: visual.label,
                ctrl: ctrl,
              ),
              if (state.seats.isNotEmpty)
                _buildPostLiveStatusPill(state: state, ctrl: ctrl),
              OutlinedButton.icon(
                key: const Key('live_brew_change_seat_btn'),
                onPressed: () => ctrl.setSeatPickerExpanded(true),
                icon: const Icon(Icons.swap_horiz_rounded, size: 15),
                label: const Text(
                  'Ganti Meja',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF15803D),
                  side: const BorderSide(color: Color(0xFF16A34A)),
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
        ],
      ),
    );
  }

  Color _occupancyColor(CafeSeatOccupancy occ) {
    switch (occ) {
      case CafeSeatOccupancy.tersedia:
        return const Color(0xFF16A34A);
      case CafeSeatOccupancy.dipesan:
        return const Color(0xFFD97706);
      case CafeSeatOccupancy.terisi:
        return const Color(0xFF2563EB);
    }
  }

  Future<void> _openPostLiveDefaultSheet(LiveBrewMirrorController ctrl) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Consumer(
        builder: (_, innerRef, _) {
          final currentDefault = innerRef.watch(
            liveBrewMirrorProvider.select((s) => s.postLiveOccupancy),
          );
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Status Meja Setelah Live Selesai',
                  style: TextStyle(
                    color: AppTheme.textDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ketika seduhan live selesai, status meja otomatis berubah ke pilihan ini.',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: CafeSeatOccupancy.values.map((occ) {
                    final selected = currentDefault == occ;
                    final color = _occupancyColor(occ);
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: OutlinedButton(
                          onPressed: () {
                            ctrl.setPostLiveOccupancy(occ);
                            Navigator.pop(ctx);
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: selected
                                ? color.withValues(alpha: 0.14)
                                : Colors.white,
                            foregroundColor:
                                selected ? color : AppTheme.textDark,
                            side: BorderSide(
                              color: selected ? color : AppTheme.borderWarm,
                            ),
                          ),
                          child: Text(
                            occ.labelId,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openSeatStatusQuickSheet(
    CafeSeatModel seat,
    LiveBrewMirrorController ctrl,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Consumer(
        builder: (_, innerRef, _) {
          final currentState = innerRef.watch(liveBrewMirrorProvider);
          final liveSeat = currentState.seats
                  .where((s) => s.id == seat.id)
                  .firstOrNull ??
              seat;
          final postLiveDefault = currentState.postLiveOccupancy;

          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status Okupansi • ${liveSeat.seatLabel}',
                  style: const TextStyle(
                    color: AppTheme.textDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: CafeSeatOccupancy.values.map((occ) {
                    final selected = !liveSeat.isLiveBrewingActive &&
                        liveSeat.effectiveOccupancy == occ;
                    final color = _occupancyColor(occ);
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: OutlinedButton(
                          onPressed: () {
                            ctrl.setSeatOccupancy(
                              seatId: liveSeat.id,
                              occupancy: occ,
                            );
                            Navigator.pop(ctx);
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: selected
                                ? color.withValues(alpha: 0.14)
                                : Colors.white,
                            foregroundColor:
                                selected ? color : AppTheme.textDark,
                            side: BorderSide(
                              color: selected ? color : AppTheme.borderWarm,
                            ),
                          ),
                          child: Text(
                            occ.labelId,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Setelah Live Brew Selesai (Otomatis ke):',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: CafeSeatOccupancy.values.map((occ) {
                    final selected = postLiveDefault == occ;
                    final color = _occupancyColor(occ);
                    return ChoiceChip(
                      label: Text(occ.labelId),
                      selected: selected,
                      onSelected: (_) => ctrl.setPostLiveOccupancy(occ),
                      selectedColor: color.withValues(alpha: 0.16),
                      side: BorderSide(
                        color: selected ? color : AppTheme.borderWarm,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: selected ? color : AppTheme.textDark,
                      ),
                      visualDensity: VisualDensity.compact,
                    );
                  }).toList(),
                ),
                if (liveSeat.isLiveBrewingActive ||
                    liveSeat.activeItemsCount > 0) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ctrl.clearSeatWorkspace(liveSeat.id);
                      },
                      icon: const Icon(
                        Icons.cleaning_services_rounded,
                        size: 16,
                      ),
                      label: const Text('Hentikan Live & Kosongkan Meja'),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBeanGridSection({
    required LiveBrewMirrorController ctrl,
    required Map<String, dynamic> selectedBean,
  }) {
    final beans = _featuredBeans(selectedBean);
    final selectedName = (selectedBean['name'] ?? '').toString().toLowerCase();
    final selectedRoastery =
        (selectedBean['roastery'] ?? '').toString().toLowerCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            const _SetupSectionLabel(
              text: '1. BIJI KOPI YANG DIGUNAKAN',
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton.icon(
                  onPressed: _scanBeanViaOcrCamera,
                  icon: const Icon(Icons.camera_alt_rounded, size: 15),
                  label: const Text(
                    'Scan OCR',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBrown,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  key: const Key('live_brew_bean_more_btn'),
                  onPressed: () => _openBeanSelectorSheet(selectedBean),
                  icon: const Icon(Icons.search_rounded, size: 15),
                  label: const Text(
                    'More / Cari',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryBrown,
                    side: const BorderSide(color: AppTheme.borderWarm),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 900
                ? 5
                : (constraints.maxWidth >= 560 ? 3 : 2);
            return GridView.builder(
              key: const Key('live_brew_bean_card_grid'),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: beans.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: 156,
              ),
              itemBuilder: (context, index) {
                final item = beans[index];
                final itemName = (item['name'] ?? '').toString();
                final itemRoastery = (item['roastery'] ?? '').toString();
                final itemProcess = (item['process'] ?? '').toString().trim();
                final itemVariety = (item['variety'] ?? '').toString().trim();
                final itemOrigin = (item['origin'] ?? '').toString().trim();
                final footerParts = <String>[
                  if (itemProcess.isNotEmpty) itemProcess,
                  if (itemVariety.isNotEmpty)
                    itemVariety
                  else if (itemOrigin.isNotEmpty)
                    itemOrigin,
                ];
                final footerLabel = footerParts.isEmpty
                    ? 'Single Origin'
                    : footerParts.join(' • ');
                final isSelected = itemName.toLowerCase() == selectedName &&
                    itemRoastery.toLowerCase() == selectedRoastery;
                final roasteryImg = _resolveRoasteryImage(itemRoastery, item);
                final notes = _extractBeanTastingNotes(item);

                return Material(
                  color: isSelected ? const Color(0xFFECFDF5) : Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  child: InkWell(
                    key: Key('live_brew_bean_card_$index'),
                    borderRadius: BorderRadius.circular(15),
                    hoverColor: const Color(0xFFD1FAE5),
                    onTap: () => ctrl.setDraftBean(item),
                    child: Container(
                      padding: const EdgeInsets.all(9.5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF16A34A)
                              : AppTheme.borderWarm,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _RoasteryAvatarBadge(
                                imagePath: roasteryImg,
                                isSelected: isSelected,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  itemRoastery.isEmpty
                                      ? 'Specialty Roastery'
                                      : itemRoastery,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.8,
                                    fontWeight: FontWeight.w800,
                                    height: 1.15,
                                    color: isSelected
                                        ? const Color(0xFF15803D)
                                        : AppTheme.textMuted,
                                  ),
                                ),
                              ),
                              if (isSelected) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 16,
                                  color: Color(0xFF16A34A),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            itemName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isSelected
                                  ? const Color(0xFF14532D)
                                  : AppTheme.textDark,
                              fontSize: 12.2,
                              height: 1.15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const Spacer(),
                          Row(
                            children: notes.take(4).map((note) {
                              final style = _tastingNoteChipStyle(note);
                              return Padding(
                                padding: const EdgeInsets.only(right: 5),
                                child: Tooltip(
                                  message: note,
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: style.bg,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: style.fg.withValues(alpha: 0.25),
                                      ),
                                    ),
                                    child: Text(
                                      style.emoji,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFD1FAE5)
                                      .withValues(alpha: 0.55)
                                  : const Color(0xFFFDF8F2),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              footerLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9.8,
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? const Color(0xFF15803D)
                                    : AppTheme.primaryBrown,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  String? _resolveRoasteryImage(
    String roasteryName,
    Map<String, dynamic> bean,
  ) {
    final direct = (bean['roastery_image'] ?? '').toString().trim();
    if (direct.isNotEmpty) return direct;
    final lower = roasteryName.trim().toLowerCase();
    if (lower.isEmpty) return null;
    for (final r in RoasteryCatalog.list) {
      if (r.name.toLowerCase() == lower ||
          r.name.toLowerCase().contains(lower) ||
          lower.contains(r.name.toLowerCase())) {
        if (r.imageUrl.trim().isNotEmpty) return r.imageUrl.trim();
      }
    }
    return null;
  }

  List<String> _extractBeanTastingNotes(Map<String, dynamic> bean) {
    final raw = bean['tasting_notes'] ?? bean['tastingNotes'];
    List<String> notes;
    if (raw is List) {
      notes = raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else {
      notes = (raw ?? '')
          .toString()
          .split(RegExp(r'[,•|]'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (notes.isEmpty) {
      return const ['Floral', 'Caramel', 'Citrus'];
    }
    return notes;
  }

  ({Color bg, Color fg, IconData icon, String emoji}) _tastingNoteChipStyle(
    String note,
  ) {
    final n = note.toLowerCase();
    if (n.contains('banana') || n.contains('pisang')) {
      return (
        bg: const Color(0xFFFEF9C3),
        fg: const Color(0xFFA16207),
        icon: Icons.eco_rounded,
        emoji: '🍌',
      );
    }
    if (n.contains('grape') ||
        n.contains('anggur') ||
        n.contains('wine') ||
        n.contains('raisin') ||
        n.contains('currant')) {
      return (
        bg: const Color(0xFFF3E8FF),
        fg: const Color(0xFF7E22CE),
        icon: Icons.wine_bar_rounded,
        emoji: '🍇',
      );
    }
    if (n.contains('cherry') || n.contains('ceri')) {
      return (
        bg: const Color(0xFFFFE4E6),
        fg: const Color(0xFFBE123C),
        icon: Icons.wine_bar_rounded,
        emoji: '🍒',
      );
    }
    if (n.contains('berry') ||
        n.contains('straw') ||
        n.contains('raspb') ||
        n.contains('blueb') ||
        n.contains('cranber') ||
        n.contains('pomegran') ||
        n.contains('hibisc')) {
      return (
        bg: const Color(0xFFFFF1F2),
        fg: const Color(0xFFE11D48),
        icon: Icons.wine_bar_rounded,
        emoji: '🍓',
      );
    }
    if (n.contains('floral') ||
        n.contains('jasmine') ||
        n.contains('rose') ||
        n.contains('blossom') ||
        n.contains('chamomile') ||
        n.contains('lavender') ||
        n.contains('violet')) {
      return (
        bg: const Color(0xFFFDF2F8),
        fg: const Color(0xFFBE185D),
        icon: Icons.local_florist_rounded,
        emoji: '🌸',
      );
    }
    if (n.contains('orange') || n.contains('mandarin') || n.contains('jeruk')) {
      return (
        bg: const Color(0xFFFFEDD5),
        fg: const Color(0xFFC2410C),
        icon: Icons.wb_sunny_rounded,
        emoji: '🍊',
      );
    }
    if (n.contains('citrus') ||
        n.contains('lime') ||
        n.contains('lemon') ||
        n.contains('bergamot') ||
        n.contains('yuzu') ||
        n.contains('grapefruit')) {
      return (
        bg: const Color(0xFFFFFBEB),
        fg: const Color(0xFFD97706),
        icon: Icons.wb_sunny_rounded,
        emoji: '🍋',
      );
    }
    if (n.contains('peach') || n.contains('apricot') || n.contains('plum')) {
      return (
        bg: const Color(0xFFFFF7ED),
        fg: const Color(0xFFEA580C),
        icon: Icons.eco_rounded,
        emoji: '🍑',
      );
    }
    if (n.contains('mango') ||
        n.contains('tropical') ||
        n.contains('passion') ||
        n.contains('pineapple')) {
      return (
        bg: const Color(0xFFFEF3C7),
        fg: const Color(0xFFD97706),
        icon: Icons.eco_rounded,
        emoji: '🥭',
      );
    }
    if (n.contains('lychee') ||
        n.contains('pear') ||
        n.contains('apple') ||
        n.contains('salak') ||
        n.contains('fruit') ||
        n.contains('melon')) {
      return (
        bg: const Color(0xFFECFCCB),
        fg: const Color(0xFF4D7C0F),
        icon: Icons.eco_rounded,
        emoji: '🍐',
      );
    }
    if (n.contains('choc') || n.contains('cacao') || n.contains('cocoa')) {
      return (
        bg: const Color(0xFFEFE6DD),
        fg: const Color(0xFF5D4037),
        icon: Icons.cookie_rounded,
        emoji: '🍫',
      );
    }
    if (n.contains('vanil') || n.contains('butter') || n.contains('cream') || n.contains('milk')) {
      return (
        bg: const Color(0xFFFFF8E1),
        fg: const Color(0xFF8D6E63),
        icon: Icons.cookie_rounded,
        emoji: '🍦',
      );
    }
    if (n.contains('caramel') ||
        n.contains('toffee') ||
        n.contains('honey') ||
        n.contains('sugar') ||
        n.contains('palm') ||
        n.contains('sweet')) {
      return (
        bg: const Color(0xFFFEF3C7),
        fg: const Color(0xFF92400E),
        icon: Icons.cookie_rounded,
        emoji: '🍯',
      );
    }
    if (n.contains('tea') ||
        n.contains('herb') ||
        n.contains('mint') ||
        n.contains('matcha') ||
        n.contains('oolong')) {
      return (
        bg: const Color(0xFFECFDF5),
        fg: const Color(0xFF047857),
        icon: Icons.spa_rounded,
        emoji: '🍵',
      );
    }
    if (n.contains('spice') ||
        n.contains('pepper') ||
        n.contains('clove') ||
        n.contains('cardamom') ||
        n.contains('cinnamon')) {
      return (
        bg: const Color(0xFFFFF1E6),
        fg: const Color(0xFF9A3412),
        icon: Icons.spa_rounded,
        emoji: '🫚',
      );
    }
    if (n.contains('nut') ||
        n.contains('peanut') ||
        n.contains('almond') ||
        n.contains('hazelnut') ||
        n.contains('malt') ||
        n.contains('roast')) {
      return (
        bg: const Color(0xFFFFF3E0),
        fg: const Color(0xFFB45309),
        icon: Icons.grain_rounded,
        emoji: '🥜',
      );
    }
    return (
      bg: const Color(0xFFEEF2FF),
      fg: const Color(0xFF4338CA),
      icon: Icons.auto_awesome_rounded,
      emoji: '✨',
    );
  }

  Future<void> _openSmartTemplateSheet({
    required LiveBrewMirrorState state,
    required LiveBrewMirrorController ctrl,
    required Map<String, dynamic> selectedRecipe,
    required Map<String, dynamic> selectedBean,
  }) async {
    await _refreshCatalogRecipes(forceRefresh: false);
    if (!mounted) return;

    final base = state.baseDraftRecipe ?? selectedRecipe;
    final customCount = _catalogRecipes
        .where(SmartBrewTemplateEngine.isCustomBarRecipe)
        .length;

    await showDialog<void>(
      context: context,
      builder: (ctx) => Consumer(
        builder: (_, innerRef, _) {
          final currentProfile = innerRef.watch(
            liveBrewMirrorProvider.select((s) => s.smartTemplateProfile),
          );
          final screenSize = MediaQuery.of(ctx).size;
          final maxDialogW = math.min(screenSize.width - 28, 620.0);
          final threeCols = maxDialogW >= 540;
          final twoCols = maxDialogW >= 290;
          final colCount = threeCols ? 3 : (twoCols ? 2 : 1);

          return Dialog(
            backgroundColor: Colors.white,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxDialogW,
                maxHeight: screenSize.height * 0.86,
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  twoCols && !threeCols ? 14 : 18,
                  14,
                  twoCols && !threeCols ? 14 : 18,
                  16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 18,
                            color: AppTheme.primaryBrown,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Template Recipe',
                                style: TextStyle(
                                  color: AppTheme.textDark,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'Pilih 1 dari 6 template — ratusan resep manual brew otomatis disaring',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tutup',
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(
                            CupertinoIcons.xmark_circle_fill,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (_, box) {
                        const spacing = 8.0;
                        final cardW =
                            (box.maxWidth - (spacing * (colCount - 1))) /
                                colCount;
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: SmartBrewTemplateProfile.values
                              .map((profile) {
                            final isSelected = currentProfile == profile;
                            final isMyRecipes =
                                profile == SmartBrewTemplateProfile.myRecipes;
                            final matchedList =
                                SmartBrewTemplateEngine.recommendCatalogRecipes(
                              profile: profile,
                              catalog: _catalogRecipes,
                              bean: selectedBean,
                              limit: 6,
                            );
                            final sampleBase = matchedList.isNotEmpty
                                ? matchedList.first
                                : base;
                            final preview = SmartBrewTemplateEngine.apply(
                              baseRecipe: sampleBase,
                              bean: selectedBean,
                              profile: profile,
                            );
                            final badgeText = isMyRecipes
                                ? '$customCount Resep Bar'
                                : '${matchedList.length} Resep Pilihan';

                            return SizedBox(
                              width: cardW,
                              child: Material(
                                color: isSelected
                                    ? profile.accentColor
                                        .withValues(alpha: 0.08)
                                    : const Color(0xFFFDFBF8),
                                borderRadius: BorderRadius.circular(15),
                                child: InkWell(
                                  key: Key(
                                    'live_brew_sheet_tpl_${profile.key}',
                                  ),
                                  borderRadius: BorderRadius.circular(15),
                                  onTap: () {
                                    ctrl.applySmartTemplateProfile(
                                      profile,
                                      fallbackRecipe: base,
                                      fallbackBean: selectedBean,
                                      catalog: _catalogRecipes,
                                    );
                                    Navigator.pop(ctx);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(15),
                                      border: Border.all(
                                        color: isSelected
                                            ? profile.accentColor
                                            : AppTheme.borderWarm,
                                        width: isSelected ? 1.8 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 28,
                                              height: 28,
                                              decoration: BoxDecoration(
                                                color: profile.accentColor
                                                    .withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Icon(
                                                profile.icon,
                                                size: 16,
                                                color: profile.accentColor,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                profile.labelId,
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: profile.accentColor,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                            if (isSelected)
                                              Icon(
                                                Icons.check_circle_rounded,
                                                size: 16,
                                                color: profile.accentColor,
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          profile.taglineId,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppTheme.textDark,
                                            fontSize: 11.2,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          isMyRecipes
                                              ? (customCount > 0
                                                  ? 'Pakai resep racikan custom kedai Anda'
                                                  : 'Buat resep custom khas bar Anda')
                                              : '${preview.recommendedMachine} • ${preview.ratioLabel} · ${preview.tunedTempC.round()}°C',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppTheme.textMuted,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: profile.accentColor
                                                .withValues(alpha: 0.11),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            badgeText,
                                            style: TextStyle(
                                              color: profile.accentColor,
                                              fontSize: 9.8,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showSmartTemplateDetailPopup(SmartBrewTemplateResult smartResult) {
    final profile = smartResult.profile;
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (dialogCtx) => Dialog(
        key: const Key('live_brew_smart_info_dialog'),
        backgroundColor: AppTheme.bgCream,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: profile.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        profile.icon,
                        size: 20,
                        color: profile.accentColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Detail Template ${profile.labelId}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.textDark,
                            ),
                          ),
                          Text(
                            smartResult.beanContextSummary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.2,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderWarm),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.precision_manufacturing_rounded,
                            size: 16,
                            color: profile.accentColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Mesin / Alat: ${smartResult.recommendedMachine}',
                              style: TextStyle(
                                color: profile.accentColor,
                                fontSize: 12.2,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _SmartMetricPill(
                            label: 'Dosis',
                            value: '${smartResult.tunedDoseG.round()} g',
                          ),
                          _SmartMetricPill(
                            label: 'Air',
                            value: '${smartResult.tunedWaterMl.round()} ml',
                          ),
                          _SmartMetricPill(
                            label: 'Rasio',
                            value: smartResult.ratioLabel,
                          ),
                          _SmartMetricPill(
                            label: 'Suhu',
                            value: '${smartResult.tunedTempC.round()}°C',
                          ),
                          _SmartMetricPill(
                            label: 'Gilingan',
                            value: smartResult.recommendedGrind,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: profile.accentColor.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: profile.accentColor.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    smartResult.adaptationNote,
                    style: const TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 12,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryBrown,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    child: const Text('Mengerti & Lanjut Seduh'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecipeGridSection({
    required LiveBrewMirrorState state,
    required LiveBrewMirrorController ctrl,
    required Map<String, dynamic> selectedRecipe,
    required Map<String, dynamic> selectedBean,
  }) {
    final activeProfile = state.smartTemplateProfile;
    final baseForTuning = state.baseDraftRecipe ?? selectedRecipe;
    final smartResult = SmartBrewTemplateEngine.apply(
      baseRecipe: baseForTuning,
      bean: selectedBean,
      profile: activeProfile,
    );
    final recipes = _featuredRecipes(
      selected: selectedRecipe,
      profile: activeProfile,
      bean: selectedBean,
    );
    final selectedTitle =
        (selectedRecipe['title'] ?? '').toString().trim().toLowerCase();
    final isOriginalTemplate =
        activeProfile == SmartBrewTemplateProfile.original;
    final showSmartBanner =
        activeProfile != SmartBrewTemplateProfile.original &&
        activeProfile != SmartBrewTemplateProfile.myRecipes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          key: const Key('live_brew_recipe_header_row'),
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(
              child: _SetupSectionLabel(
                text: '2. RESEP & METODE SEDUH',
              ),
            ),
            const SizedBox(width: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Material(
                  color: isOriginalTemplate
                      ? Colors.white
                      : activeProfile.accentColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    key: const Key('live_brew_smart_template_btn'),
                    onTap: () => _openSmartTemplateSheet(
                      state: state,
                      ctrl: ctrl,
                      selectedRecipe: selectedRecipe,
                      selectedBean: selectedBean,
                    ),
                    borderRadius: BorderRadius.circular(11),
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: isOriginalTemplate
                              ? AppTheme.borderWarm
                              : activeProfile.accentColor
                                  .withValues(alpha: 0.55),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            activeProfile.icon,
                            size: 14.5,
                            color: activeProfile.accentColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isOriginalTemplate
                                ? 'Template'
                                : activeProfile.labelId,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: activeProfile.accentColor,
                            ),
                          ),
                          const SizedBox(width: 1),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 15,
                            color: activeProfile.accentColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: AppTheme.primaryBrown,
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    key: const Key('live_brew_recipe_more_btn'),
                    onTap: () => _openRecipePickerSheet(selectedRecipe),
                    borderRadius: BorderRadius.circular(11),
                    child: Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryBrown
                                .withValues(alpha: 0.22),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.search,
                            size: 14,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'More',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (showSmartBanner) ...[
          const SizedBox(height: 8),
          Container(
            key: const Key('live_brew_smart_recommendation_card'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: smartResult.profile.accentColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: smartResult.profile.accentColor.withValues(alpha: 0.30),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.precision_manufacturing_rounded,
                  size: 16,
                  color: smartResult.profile.accentColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Mesin/Alat: ${smartResult.recommendedMachine}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: smartResult.profile.accentColor,
                      fontSize: 11.6,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: smartResult.profile.accentColor
                          .withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    '${smartResult.tunedDoseG.round()}g:${smartResult.tunedWaterMl.round()}ml · ${smartResult.tunedTempC.round()}°C',
                    style: TextStyle(
                      color: smartResult.profile.accentColor,
                      fontSize: 10.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  child: InkWell(
                    key: const Key('live_brew_smart_info_btn'),
                    customBorder: const CircleBorder(),
                    onTap: () => _showSmartTemplateDetailPopup(smartResult),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: smartResult.profile.accentColor
                              .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: smartResult.profile.accentColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        if (activeProfile == SmartBrewTemplateProfile.myRecipes &&
            recipes.isEmpty)
          Container(
            key: const Key('live_brew_my_recipes_empty_card'),
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.edit_note_rounded,
                  size: 32,
                  color: SmartBrewTemplateProfile.myRecipes.accentColor,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Belum Ada Resep Saya (Racikan Bar)',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.textDark,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Buat resep signature kedai Anda sendiri agar tampil di Template Resep Saya dan Live Brew.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11.2,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      key: const Key('live_brew_create_my_recipe_btn'),
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            SmartBrewTemplateProfile.myRecipes.accentColor,
                      ),
                      onPressed: _openCreateCustomRecipeFlow,
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: const Text('Buat Resep Sendiri'),
                    ),
                    OutlinedButton(
                      onPressed: () => ctrl.applySmartTemplateProfile(
                        SmartBrewTemplateProfile.original,
                        fallbackRecipe: baseForTuning,
                        fallbackBean: selectedBean,
                        catalog: _catalogRecipes,
                      ),
                      child: const Text('Kembali ke Template'),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 900
                  ? 6
                  : (constraints.maxWidth >= 560 ? 3 : 2);
              final titleMaxLines = constraints.maxWidth >= 560 ? 3 : 2;
              final cardExtent = constraints.maxWidth >= 560 ? 176.0 : 168.0;

              return GridView.builder(
                key: const Key('live_brew_recipe_card_grid'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: recipes.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent: cardExtent,
                ),
                itemBuilder: (context, index) {
                  final item = recipes[index];
                  final title = (item['title'] ?? 'Manual Brew').toString();
                  final isSelected =
                      title.trim().toLowerCase() == selectedTitle;
                  final displayItem = isSelected
                      ? selectedRecipe
                      : (showSmartBanner
                          ? SmartBrewTemplateEngine.apply(
                              baseRecipe: item,
                              bean: selectedBean,
                              profile: activeProfile,
                            ).tunedRecipe
                          : item);
                  final method = (displayItem['method'] ?? 'V60').toString();
                  final dose = displayItem['coffeeWeightGrams'] ?? 15;
                  final water = displayItem['totalWaterWeightGrams'] ?? 225;
                  final temp = displayItem['waterTempCelsius'] ?? 92;
                  final rawAuthor =
                      (item['author'] ?? item['creatorName'] ?? '').toString();
                  final cleanBrewer = BaristaUtils.cleanName(rawAuthor);
                  final brewerName =
                      cleanBrewer.isNotEmpty ? cleanBrewer : 'Barista Kedai';
                  final countryCode = BaristaUtils.countryCode(rawAuthor);
                  final brewerPhotoUrl = BaristaUtils.imageUrlFromRecipe(item);

                  return Material(
                    color: isSelected ? const Color(0xFFECFDF5) : Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    child: InkWell(
                      key: Key('live_brew_recipe_card_$index'),
                      borderRadius: BorderRadius.circular(15),
                      hoverColor: const Color(0xFFD1FAE5),
                      onTap: () => ctrl.setDraftRecipe(item),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF16A34A)
                                : AppTheme.borderWarm,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Top method pill + flag + check
                            Row(
                              children: [
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFF16A34A)
                                              .withValues(alpha: 0.14)
                                          : const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      method,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 9.8,
                                        fontWeight: FontWeight.w800,
                                        color: isSelected
                                            ? const Color(0xFF15803D)
                                            : const Color(0xFFB45309),
                                      ),
                                    ),
                                  ),
                                ),
                                if (countryCode.isNotEmpty) ...[
                                  const SizedBox(width: 4),
                                  BaristaFlagBadge(
                                    countryCode: countryCode,
                                    width: 16,
                                    height: 11,
                                  ),
                                ],
                                if (isSelected) ...[
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 15,
                                    color: Color(0xFF16A34A),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            // Vertically centered 2-3 line title slot
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  title,
                                  maxLines: titleMaxLines,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isSelected
                                        ? const Color(0xFF14532D)
                                        : AppTheme.textDark,
                                    fontSize: 11.6,
                                    fontWeight: FontWeight.w900,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            // Bottom-aligned Brewer avatar + name & param footer
                            Row(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF16A34A)
                                              .withValues(alpha: 0.45)
                                          : AppTheme.borderWarm,
                                    ),
                                  ),
                                  child: BaristaAvatar(
                                    imageUrl: brewerPhotoUrl,
                                    radius: 12,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    brewerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isSelected
                                          ? const Color(0xFF15803D)
                                          : AppTheme.primaryBrown,
                                      fontSize: 10.4,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${dose}g : ${water}ml · $temp°C',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
      ],
    );
  }
}

class _SmartMetricPill extends StatelessWidget {
  final String label;
  final String value;
  const _SmartMetricPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.bgCream,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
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
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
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

class _RoasteryAvatarBadge extends StatelessWidget {
  final String? imagePath;
  final bool isSelected;

  const _RoasteryAvatarBadge({
    required this.imagePath,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final path = imagePath?.trim() ?? '';
    final fallback = Icon(
      Icons.storefront_rounded,
      size: 16,
      color: isSelected ? const Color(0xFF15803D) : AppTheme.primaryBrown,
    );

    Widget inner = fallback;
    if (path.isNotEmpty) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        inner = Image.network(
          path,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        );
      } else {
        inner = Image.asset(
          path,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        );
      }
    }

    return Container(
      width: 32,
      height: 32,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isSelected
            ? const Color(0xFF16A34A).withValues(alpha: 0.14)
            : AppTheme.primaryBrown.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF16A34A).withValues(alpha: 0.45)
              : AppTheme.borderWarm,
        ),
      ),
      child: inner,
    );
  }
}
