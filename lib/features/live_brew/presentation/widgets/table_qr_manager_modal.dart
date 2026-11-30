import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/utils/external_url_launcher.dart';
import '../../../../theme/app_theme.dart';
import '../../../admin_control/controllers/system_control_sync_controller.dart';
import '../../../admin_control/models/admin_control_models.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../qris_billing/presentation/screens/subscription_plan_selector_screen.dart';
import '../../data/live_brew_v2_api_service.dart';
import '../controllers/live_brew_mirror_controller.dart';
import '../screens/customer_live_brew_tracker_screen.dart';
import '../services/live_brew_qr_card_exporter.dart';
import 'live_brew_seat_grid_picker.dart';
import 'live_brew_tier_gate_card.dart';

/// Bright Coffee Labs Live Brew Quick Broadcast & On-Demand QR Modal launched
/// directly from `BrewTimerScreen` / World Recipe (Menu ☰ -> Live Brew).
class TableQrManagerModal extends ConsumerStatefulWidget {
  final Map<String, dynamic>? activeRecipe;
  final double Function()? weightSampler;
  final bool isTimerRunning;
  final int elapsedSeconds;
  final int activeStepIndex;
  final int waterTempCelsius;

  const TableQrManagerModal({
    super.key,
    this.activeRecipe,
    this.weightSampler,
    this.isTimerRunning = false,
    this.elapsedSeconds = 0,
    this.activeStepIndex = 0,
    this.waterTempCelsius = 92,
  });

  static Future<void> show(
    BuildContext context, {
    Map<String, dynamic>? activeRecipe,
    double Function()? weightSampler,
    bool isTimerRunning = false,
    int elapsedSeconds = 0,
    int activeStepIndex = 0,
    int waterTempCelsius = 92,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TableQrManagerModal(
        activeRecipe: activeRecipe,
        weightSampler: weightSampler,
        isTimerRunning: isTimerRunning,
        elapsedSeconds: elapsedSeconds,
        activeStepIndex: activeStepIndex,
        waterTempCelsius: waterTempCelsius,
      ),
    );
  }

  @override
  ConsumerState<TableQrManagerModal> createState() =>
      _TableQrManagerModalState();
}

class _TableQrManagerModalState extends ConsumerState<TableQrManagerModal> {
  final TextEditingController _customerCtrl =
      TextEditingController(text: 'Tamu Slow Bar');
  bool _sharingQrImage = false;
  bool _showQrCode = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(liveBrewMirrorProvider.notifier).loadBusinessStudio();
    });
  }

  @override
  void dispose() {
    _customerCtrl.dispose();
    super.dispose();
  }

  Future<void> _startLiveBrewNow(LiveBrewMirrorController ctrl) async {
    final recipe = widget.activeRecipe;
    final method = (recipe?['method'] ?? 'V60').toString();
    final recipeTitle = (recipe?['title'] ?? 'Manual Brew').toString();
    final beanName = (recipe?['beanName'] ?? '').toString().trim();
    final beanSnapshot = beanName.isNotEmpty
        ? <String, dynamic>{
            'name': beanName,
            'roastery': (recipe?['roaster'] ?? 'Coffee Labs Slow Bar').toString(),
          }
        : null;

    await ctrl.startRealSession(
      customerName: _customerCtrl.text.trim().isEmpty
          ? 'Tamu Coffee Labs'
          : _customerCtrl.text.trim(),
      methodId: method.toLowerCase().replaceAll(' ', '_'),
      methodName: method,
      recipeTitle: recipe != null ? recipeTitle : null,
      recipeSnapshot: recipe,
      beanSnapshot: beanSnapshot,
      initialTimerRunning: widget.isTimerRunning,
      initialElapsedMs: widget.elapsedSeconds * 1000,
      initialStepIndex: widget.activeStepIndex,
      initialTempC: widget.waterTempCelsius.toDouble(),
      initialWeightG: widget.weightSampler?.call() ?? 0.0,
    );
  }

  void _openStudioHub() {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LiveBrewHubScreen()),
    );
  }

  void _openUpgrade(String targetTier) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SubscriptionPlanSelectorScreen(initialTier: targetTier),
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

    final bool worldBlocked =
        !isAdmin && widget.activeRecipe != null && !lbCfg.allowWorldRecipeLiveBrew;
    final bool canBroadcast = !worldBlocked &&
        lbCfg.canBroadcast(userTier: effectiveTier, isAdmin: isAdmin);
    final bool canManageTables =
        lbCfg.canUseTableStudio(userTier: effectiveTier, isAdmin: isAdmin) ||
            state.isBusinessUser;

    final session = state.activeSession;
    final isBroadcasting = session != null;

    final selectedSeat = state.seats
        .where((s) => s.id == state.selectedSeatId)
        .firstOrNull;

    final String? activeUrl = session != null
        ? LiveBrewV2ApiService.normalizePublicShareUrl(session.shareUrl)
        : (selectedSeat != null
            ? LiveBrewV2ApiService.normalizePublicShareUrl(selectedSeat.brandedUrl)
            : null);

    final recipeTitle = (widget.activeRecipe?['title'] ?? '').toString().trim();
    final recipeMethod = (widget.activeRecipe?['method'] ?? '').toString().trim();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.bgCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(
        18,
        12,
        18,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: AppTheme.borderWarm,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: (isBroadcasting
                            ? const Color(0xFFDC2626)
                            : AppTheme.primaryBrown)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isBroadcasting
                        ? Icons.sensors_rounded
                        : Icons.table_restaurant_rounded,
                    color: isBroadcasting
                        ? const Color(0xFFDC2626)
                        : AppTheme.primaryBrown,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Live Brew & Pilih Meja',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      Text(
                        isBroadcasting
                            ? '${session.activeViewersCount} menonton · ${session.cheersCount} apresiasi'
                            : 'Pilih meja untuk siaran langsung ke pelanggan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isBroadcasting)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'LIVE 1:1',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Active Recipe Pill
            if (recipeTitle.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.drop_fill,
                      size: 15,
                      color: AppTheme.primaryBrown,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        recipeMethod.isNotEmpty
                            ? '$recipeMethod · $recipeTitle'
                            : recipeTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            if (!canBroadcast) ...[
              LiveBrewTierGateCard(
                title: worldBlocked
                    ? 'Live Brew Resep Dunia Dinonaktifkan Admin'
                    : 'Akses Live Brew Dibatasi Admin',
                defaultDescription:
                    'Admin mengatur fitur siaran Live Brew minimal untuk paket ${LiveBrewAccessConfig.requiredTierLabel(lbCfg.broadcastMinTier)}.',
                requiredTierLabel: LiveBrewAccessConfig.requiredTierLabel(
                  lbCfg.broadcastMinTier,
                ),
                recommendedUpgradeTier:
                    LiveBrewAccessConfig.recommendedUpgradeTier(
                  lbCfg.broadcastMinTier,
                ),
                isDisabledGlobally: !lbCfg.isLiveBrewEnabled || worldBlocked,
                customMessage: worldBlocked ? null : lbCfg.customUpsellMessage,
                onUpgradeTap: () => _openUpgrade(
                  LiveBrewAccessConfig.recommendedUpgradeTier(
                    lbCfg.broadcastMinTier,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ] else ...[
              if (state.broadcastError != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 17,
                        color: Color(0xFFDC2626),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          state.broadcastError!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF991B1B),
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Pre-Broadcast: Customer Name + 2-Column Professional Seat Grid Picker
              if (!isBroadcasting) ...[
                TextField(
                  controller: _customerCtrl,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textDark,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Nama Pelanggan / Tamu',
                    labelStyle: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textMuted,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: AppTheme.borderWarm),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: AppTheme.borderWarm),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: AppTheme.primaryBrown),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                LiveBrewSeatGridPicker(
                  seats: state.seats,
                  selectedSeatId: state.selectedSeatId,
                  canManageTableStudio: canManageTables,
                  requiredStudioTierLabel:
                      LiveBrewAccessConfig.requiredTierLabel(
                    lbCfg.tableQrStudioMinTier,
                  ),
                  isLoading: state.isLoadingBusiness,
                  onSelectSeat: ctrl.selectSeatForBroadcast,
                  onRefresh: ctrl.loadBusinessStudio,
                  onOpenSeatStudio: _openStudioHub,
                  onUpgradeStudio: () => _openUpgrade(
                    LiveBrewAccessConfig.recommendedUpgradeTier(
                      lbCfg.tableQrStudioMinTier,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Compact Link Strip + On-Demand "Munculkan QR Code" Toggle
              if (activeUrl != null) ...[
                _CompactQrToggleBar(
                  activeUrl: activeUrl,
                  isExpanded: _showQrCode,
                  onToggleQr: () => setState(() => _showQrCode = !_showQrCode),
                  onCopyUrl: () {
                    Clipboard.setData(ClipboardData(text: activeUrl));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Link Live Brew berhasil disalin!'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                if (_showQrCode) ...[
                  const SizedBox(height: 10),
                  _ExpandedQrCard(
                    activeUrl: activeUrl,
                    isBroadcasting: isBroadcasting,
                    sharingQrImage: _sharingQrImage,
                    onCopy: () {
                      Clipboard.setData(ClipboardData(text: activeUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Link Live Brew berhasil disalin!'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    onShareWa: () async {
                      setState(() => _sharingQrImage = true);
                      final rec = widget.activeRecipe ?? session?.recipeSnapshot;
                      final dose = rec?['coffeeWeightGrams'];
                      final water = rec?['totalWaterWeightGrams'];
                      final temp =
                          rec?['waterTempCelsius'] ?? widget.waterTempCelsius;
                      final specLine = (dose != null && water != null)
                          ? '${dose}g : ${water}ml · $temp°C'
                          : null;
                      await LiveBrewQrCardExporter.shareQrCardWithCaption(
                        liveUrl: activeUrl,
                        title: recipeTitle.isNotEmpty
                            ? recipeTitle
                            : (session?.selectedRecipeTitle ??
                                'Coffee Labs Live Brew'),
                        subtitle: recipeMethod.isNotEmpty
                            ? recipeMethod
                            : session?.selectedMethodName,
                        baristaName: session?.brewerDisplayName,
                        specLine: specLine,
                        seatLabel: selectedSeat?.seatLabel,
                      );
                      if (mounted) {
                        setState(() => _sharingQrImage = false);
                      }
                    },
                    onOpenBrowser: () => launchExternalUri(Uri.parse(activeUrl)),
                    onPreview: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CustomerLiveBrewTrackerScreen(
                            addressCode: activeUrl,
                          ),
                        ),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 12),
              ],

              // Primary Start / Stop Broadcast Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isBroadcasting
                        ? const Color(0xFFDC2626)
                        : AppTheme.primaryBrown,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: state.isStartingSession
                      ? null
                      : () async {
                          if (isBroadcasting) {
                            await ctrl.stopBroadcast();
                            if (mounted) setState(() => _showQrCode = false);
                          } else {
                            await _startLiveBrewNow(ctrl);
                          }
                        },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (state.isStartingSession)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      else
                        Icon(
                          isBroadcasting
                              ? Icons.stop_circle_rounded
                              : Icons.sensors_rounded,
                          size: 19,
                        ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          isBroadcasting
                              ? 'Hentikan Siaran Live Brew'
                              : (selectedSeat != null
                                  ? 'Mulai Live • ${selectedSeat.seatLabel}'
                                  : 'Mulai Siaran Live'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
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

            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: _openStudioHub,
                icon: const Icon(Icons.dashboard_customize_rounded, size: 16),
                label: const Text(
                  'Buka Live Brew & Studio Meja',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactQrToggleBar extends StatelessWidget {
  final String activeUrl;
  final bool isExpanded;
  final VoidCallback onToggleQr;
  final VoidCallback onCopyUrl;

  const _CompactQrToggleBar({
    required this.activeUrl,
    required this.isExpanded,
    required this.onToggleQr,
    required this.onCopyUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onCopyUrl,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  const Icon(
                    CupertinoIcons.link,
                    size: 14,
                    color: AppTheme.primaryBrown,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      activeUrl.replaceFirst('https://', ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.primaryBrown,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: onToggleQr,
            icon: Icon(
              isExpanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.qr_code_2_rounded,
              size: 15,
            ),
            label: Text(
              isExpanded ? 'Tutup QR' : 'Munculkan QR Code',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: isExpanded
                  ? const Color(0xFF4A2C1D)
                  : AppTheme.bgCream,
              foregroundColor:
                  isExpanded ? Colors.white : AppTheme.primaryBrown,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              minimumSize: const Size(0, 32),
              side: BorderSide(
                color: isExpanded
                    ? Colors.transparent
                    : AppTheme.primaryBrown.withValues(alpha: 0.35),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandedQrCard extends StatelessWidget {
  final String activeUrl;
  final bool isBroadcasting;
  final bool sharingQrImage;
  final VoidCallback onCopy;
  final VoidCallback onShareWa;
  final VoidCallback onOpenBrowser;
  final VoidCallback onPreview;

  const _ExpandedQrCard({
    required this.activeUrl,
    required this.isBroadcasting,
    required this.sharingQrImage,
    required this.onCopy,
    required this.onShareWa,
    required this.onOpenBrowser,
    required this.onPreview,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isBroadcasting
              ? const Color(0xFF16A34A).withValues(alpha: 0.5)
              : AppTheme.borderWarm,
          width: isBroadcasting ? 1.4 : 1,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: QrImageView(
              data: activeUrl,
              version: QrVersions.auto,
              size: 164,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCopy,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryBrown,
                    side: const BorderSide(color: AppTheme.borderWarm),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 15),
                  label: const Text(
                    'Salin Link',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: sharingQrImage ? null : onShareWa,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  icon: sharingQrImage
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.qr_code_2_rounded, size: 16),
                  label: const Text(
                    'Kirim QR (WA)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: onOpenBrowser,
                  icon: const Icon(Icons.open_in_browser_rounded, size: 15),
                  label: const Text(
                    'Browser',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: onPreview,
                  icon: const Icon(Icons.visibility_rounded, size: 15),
                  label: const Text(
                    'Pratinjau Live',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
