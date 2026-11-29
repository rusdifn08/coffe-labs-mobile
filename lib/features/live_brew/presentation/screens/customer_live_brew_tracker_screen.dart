import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_theme.dart';
import '../../data/live_brew_v2_api_service.dart';
import '../../domain/live_brew_mirror_models.dart';
import '../controllers/live_brew_mirror_controller.dart';
import '../screens/live_brew_active_timer_screen.dart';
import '../widgets/brewer_live_studio_tab.dart';
import '../widgets/business_seat_studio_tab.dart';
import '../widgets/live_brew_qr_scanner_modal.dart';
import '../widgets/table_orders_kds_tab.dart';
import 'live_brew_viewer_mirror_screen.dart';

/// Canonical Shell Aliases (Backwards-compatible with router & toolkit).
typedef LiveBrewWorkspaceShellScreen = CustomerLiveBrewTrackerScreen;
typedef LiveBrewHubScreen = CustomerLiveBrewTrackerScreen;

/// Dedicated 4-Tab Bottom Navbar Live Brew & Table Order Workspace:
/// - Tab 0 (`Live Brew`): 1-Tap OCR Bean Scanner + World-Recipe Search + Full-Screen Timer
/// - Tab 1 (`Meja & Pesanan`): Multi-Item Kitchen/Bar/ManualBrew KDS & Live ETA Countdown
/// - Tab 2 (`QR Meja`): Interactive Seat Directory, Quick Table Controls, Branding & Print
/// - Tab 3 (`Pindai`): Customer QR Camera Scanner + Recent Target History
class CustomerLiveBrewTrackerScreen extends ConsumerStatefulWidget {
  final String? addressCode;
  final String? cafeSlug;
  final String? seatSlug;
  final BrandedSeatResolution? initialResolution;

  const CustomerLiveBrewTrackerScreen({
    super.key,
    this.addressCode,
    this.cafeSlug,
    this.seatSlug,
    this.initialResolution,
  });

  @override
  ConsumerState<CustomerLiveBrewTrackerScreen> createState() =>
      _CustomerLiveBrewTrackerScreenState();
}

class _CustomerLiveBrewTrackerScreenState
    extends ConsumerState<CustomerLiveBrewTrackerScreen> {
  static const List<String> _tabTitles = [
    'Live Brew',
    'Meja & Pesanan',
    'QR Meja',
    'Pindai',
  ];

  final TextEditingController _inputCtrl = TextEditingController();
  late int _currentIndex;
  ParsedLiveBrewTarget? _activeTarget;
  String? _inputError;

  @override
  void initState() {
    super.initState();
    final initialTarget = _resolveInitialTarget();
    _activeTarget = initialTarget;
    if (initialTarget != null) {
      _inputCtrl.text = initialTarget.isBrandedSeat
          ? '${initialTarget.cafeSlug}/${initialTarget.seatSlug}'
          : (initialTarget.shareCode ?? '');
    }
    _currentIndex = initialTarget != null ? 3 : 0;
  }

  ParsedLiveBrewTarget? _resolveInitialTarget() {
    final cafe = widget.cafeSlug?.trim();
    final seat = widget.seatSlug?.trim();
    if (cafe != null && cafe.isNotEmpty && seat != null && seat.isNotEmpty) {
      return ParsedLiveBrewTarget(
        cafeSlug: cafe.toLowerCase(),
        seatSlug: seat.toLowerCase(),
      );
    }
    final code = widget.addressCode?.trim();
    if (code != null && code.isNotEmpty) {
      final parsed = LiveBrewV2ApiService.parseUserInputOrUrl(code);
      return parsed.isValid ? parsed : null;
    }
    return null;
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  void _openTargetFromRaw(String raw) {
    final parsed = LiveBrewV2ApiService.parseUserInputOrUrl(raw);
    if (!parsed.isValid) {
      setState(() {
        _inputError =
            'Masukkan kode 13 digit, slug kafe (cth. kopi-senja/meja-01), atau tautan Live Brew.';
      });
      return;
    }
    ref.read(liveBrewMirrorProvider.notifier).recordScannedTarget(
          parsed.isBrandedSeat
              ? '${parsed.cafeSlug}/${parsed.seatSlug}'
              : (parsed.shareCode ?? raw.trim()),
        );
    setState(() {
      _inputError = null;
      _activeTarget = parsed;
      _inputCtrl.text = parsed.isBrandedSeat
          ? '${parsed.cafeSlug}/${parsed.seatSlug}'
          : (parsed.shareCode ?? '');
    });
  }

  Future<void> _scanQrCamera() async {
    final scanned = await LiveBrewQrScannerModal.scan(context);
    if (!mounted || scanned == null || scanned.trim().isEmpty) return;
    _openTargetFromRaw(scanned);
  }

  @override
  Widget build(BuildContext context) {
    final mirrorState = ref.watch(liveBrewMirrorProvider);
    final isLive = mirrorState.activeSession != null;
    final activeOrderCount = mirrorState.activeProcessingItemsCount;

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        foregroundColor: AppTheme.textDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: Navigator.canPop(context)
            ? IconButton(
                tooltip: 'Kembali',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppTheme.textDark,
                  size: 20,
                ),
              )
            : null,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.coffee_maker_rounded,
                color: AppTheme.primaryBrown,
                size: 18,
              ),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                _tabTitles[_currentIndex],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textDark,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (isLive || activeOrderCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isLive
                      ? const Color(0xFFDC2626)
                      : const Color(0xFFEA580C),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isLive
                      ? '● LIVE'
                      : '$activeOrderCount Aktif',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          const BrewerLiveStudioTab(),
          TableOrdersKdsTab(
            onLaunchBrewForOrderItem: (item) {
              final ordMatches = mirrorState.tableOrders
                  .where((o) => o.id == item.orderId)
                  .toList();
              final guest = ordMatches.isNotEmpty
                  ? ordMatches.first.customerName
                  : 'Tamu Meja';
              ref.read(liveBrewMirrorProvider.notifier).selectSeatAndOrderItem(
                    seatId: item.seatId,
                    orderItemId: item.id,
                    customerName: guest,
                  );
              setState(() => _currentIndex = 0);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  content: Text(
                    'Siap seduh "${item.itemName}" — pilih Biji & Resep lalu Mulai Live Brew!',
                  ),
                ),
              );
            },
            onOpenActiveTimer: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const LiveBrewActiveTimerScreen(),
              ),
            ),
          ),
          BusinessSeatStudioTab(
            onStartBrewForSeat: (seat) {
              final ordMatches = mirrorState.tableOrders
                  .where((o) => o.seatId == seat.id)
                  .toList();
              final guest = ordMatches.isNotEmpty
                  ? ordMatches.first.customerName
                  : 'Tamu ${seat.seatLabel}';
              ref.read(liveBrewMirrorProvider.notifier).selectSeatAndOrderItem(
                    seatId: seat.id,
                    customerName: guest,
                  );
              setState(() => _currentIndex = 0);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  content: Text(
                    '${seat.seatLabel} dipilih — siap mulai siaran Live Brew!',
                  ),
                ),
              );
            },
            onManageOrderForSeat: (_) => setState(() => _currentIndex = 1),
          ),
          _buildScanAndTrackTab(mirrorState),
        ],
      ),
      bottomNavigationBar: _WorkspaceBottomNavBar(
        currentIndex: _currentIndex,
        processingOrderBadge: activeOrderCount,
        onTap: (idx) {
          setState(() => _currentIndex = idx);
          if (idx == 1) {
            ref.read(liveBrewMirrorProvider.notifier).refreshTableOrders();
          }
        },
      ),
    );
  }

  Widget _buildScanAndTrackTab(LiveBrewMirrorState mirrorState) {
    if (_activeTarget != null) {
      return CustomerTableLiveMonitorScreen(
        target: _activeTarget!,
        initialResolution: widget.initialResolution,
        onClose: () => setState(() => _activeTarget = null),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.borderWarm),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner_rounded,
                      color: AppTheme.primaryBrown,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lacak Meja & Seduhan 1:1',
                          style: TextStyle(
                            color: AppTheme.textDark,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Pindai QR meja untuk melihat estimasi makanan, minuman, & timer seduhan live.',
                          style: TextStyle(color: AppTheme.textMuted, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBrown,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _scanQrCamera,
                  icon: const Icon(Icons.camera_alt_rounded, size: 19),
                  label: const Text(
                    'Pindai QR dengan Kamera',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _inputCtrl,
                style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
                onSubmitted: _openTargetFromRaw,
                decoration: InputDecoration(
                  hintText: 'Kode 13-digit atau cafe/meja (cth. kopi-senja/meja-04)',
                  hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                  filled: true,
                  fillColor: AppTheme.bgCream,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: AppTheme.borderWarm),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(
                      color: AppTheme.primaryBrown,
                      width: 1.5,
                    ),
                  ),
                  errorText: _inputError,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryBrown,
                    side: const BorderSide(color: AppTheme.primaryBrown),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: () => _openTargetFromRaw(_inputCtrl.text),
                  icon: const Icon(CupertinoIcons.arrow_right_circle_fill, size: 17),
                  label: const Text(
                    'Hubungkan ke Live Monitor',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (mirrorState.recentScannedTargets.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text(
            'RIWAYAT PINDAI TERAKHIR',
            style: TextStyle(
              color: AppTheme.textMuted,
              fontSize: 10.8,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: mirrorState.recentScannedTargets
                .map(
                  (t) => ActionChip(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppTheme.borderWarm),
                    avatar: const Icon(
                      Icons.history_rounded,
                      size: 15,
                      color: AppTheme.primaryBrown,
                    ),
                    label: Text(
                      t,
                      style: const TextStyle(
                        color: AppTheme.textDark,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () => _openTargetFromRaw(t),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}

class _WorkspaceBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final int processingOrderBadge;
  final ValueChanged<int> onTap;

  const _WorkspaceBottomNavBar({
    required this.currentIndex,
    required this.processingOrderBadge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      (icon: Icons.coffee_maker_rounded, label: 'Live Brew'),
      (icon: Icons.restaurant_menu_rounded, label: 'Meja & Pesanan'),
      (icon: Icons.qr_code_2_rounded, label: 'QR Meja'),
      (icon: Icons.qr_code_scanner_rounded, label: 'Pindai'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppTheme.borderWarm)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: List.generate(items.length, (idx) {
              final it = items[idx];
              final selected = currentIndex == idx;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(idx),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppTheme.primaryBrown.withValues(alpha: 0.14)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                it.icon,
                                size: 20,
                                color: selected
                                    ? AppTheme.primaryBrown
                                    : AppTheme.textMuted,
                              ),
                            ),
                            if (idx == 1 && processingOrderBadge > 0)
                              Positioned(
                                right: 2,
                                top: -2,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4.5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEA580C),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    processingOrderBadge > 9
                                        ? '9+'
                                        : '$processingOrderBadge',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            it.label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                              color: selected
                                  ? AppTheme.primaryBrown
                                  : AppTheme.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
