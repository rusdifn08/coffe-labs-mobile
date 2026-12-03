import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../theme/app_theme.dart';
import '../../../business_pos/widgets/business_module_bottom_nav_bar.dart';
import '../controllers/waiter_call_controller.dart';
import '../widgets/waiter_active_calls_tab.dart';
import '../widgets/waiter_qr_stickers_tab.dart';
import '../widgets/waiter_settings_tab.dart';

class WaiterCallStudioScreen extends ConsumerStatefulWidget {
  final bool previewOnly;
  const WaiterCallStudioScreen({super.key, this.previewOnly = false});

  @override
  ConsumerState<WaiterCallStudioScreen> createState() =>
      _WaiterCallStudioScreenState();
}

class _WaiterCallStudioScreenState extends ConsumerState<WaiterCallStudioScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.previewOnly) return;
      ref.read(waiterCallControllerProvider.notifier).connectAndLoad();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(
      waiterCallControllerProvider.select((s) => s.lastNotice),
      (_, notice) {
        if (notice == null || !mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(notice)),
        );
        ref.read(waiterCallControllerProvider.notifier).clearNotice();
      },
    );

    final state = ref.watch(waiterCallControllerProvider);
    final ctrl = ref.read(waiterCallControllerProvider.notifier);
    final avgSec = (state.analytics.avgAckLatencyMs / 1000.0).toStringAsFixed(1);

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        title: const Text(
          'QR Panggil Waiters',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  state.isShiftOnline ? 'Shift ON' : 'OFF',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: state.isShiftOnline
                        ? const Color(0xFF15803D)
                        : AppTheme.textMuted,
                  ),
                ),
                const SizedBox(width: 4),
                Switch.adaptive(
                  key: const Key('waiter_shift_switch'),
                  value: state.isShiftOnline,
                  onChanged: ctrl.toggleShiftOnline,
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2C1810), Color(0xFF5D3A1A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _KpiMetric(
                          label: 'Total Hari Ini',
                          value: '${state.analytics.totalCallsToday}',
                        ),
                        _KpiMetric(
                          label: 'Aktif',
                          value: '${state.activeCalls.length}',
                        ),
                        _KpiMetric(
                          label: 'Avg Respons',
                          value: state.analytics.avgAckLatencyMs > 0
                              ? '${avgSec}d'
                              : 'Real-Time',
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    key: const Key('waiter_header_test_bell_btn'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.accentGold,
                      foregroundColor: const Color(0xFF16120F),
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
                    onPressed: () =>
                        ctrl.triggerTestBell(preferServer: !widget.previewOnly),
                    icon: const Icon(Icons.notifications_active_rounded, size: 15),
                    label: const Text(
                      'Uji Bel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: [
                const WaiterQrStickersTab(),
                WaiterActiveCallsTab(
                  activeCalls: state.activeCalls,
                  settings: state.settings,
                  onAckDefault: (id) => ctrl.acknowledgeCall(id),
                  onAckSecondary: (id) => ctrl.acknowledgeCall(
                    id,
                    customMessage: state.settings.secondaryQuickReplyMessage,
                  ),
                  onResolve: (id) => ctrl.resolveCall(id),
                  onTestRing: () =>
                      ctrl.triggerTestBell(preferServer: !widget.previewOnly),
                ),
                WaiterSettingsTab(
                  initialSettings: state.settings,
                  isSaving: state.isSavingSettings,
                  pushDiagnostics: state.pushDiagnostics,
                  onSyncPush: widget.previewOnly
                      ? null
                      : () => ctrl.refreshPushDiagnostics(
                            requestPermission: true,
                            forceResync: true,
                          ),
                  onTestAlarmPush: widget.previewOnly
                      ? null
                      : () async {
                          await ctrl.triggerLocalAlarmNotificationTest();
                          await ctrl.triggerTestBell(preferServer: true);
                        },
                  onSave: (next) async {
                    await ctrl.saveSettings(next);
                  },
                  onTestBell: () =>
                      ctrl.triggerTestBell(preferServer: !widget.previewOnly),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BusinessModuleBottomNavBar(
        currentIndex: _currentIndex,
        items: [
          const BusinessModuleNavItem(
            key: Key('waiter_nav_qr'),
            icon: Icons.qr_code_2_outlined,
            activeIcon: Icons.qr_code_2_rounded,
            label: 'Sticker QR',
          ),
          BusinessModuleNavItem(
            key: const Key('waiter_nav_calls'),
            icon: Icons.notifications_none_rounded,
            activeIcon: Icons.notifications_active_rounded,
            label: 'Panggilan',
            badgeCount: state.activeCalls.length,
          ),
          const BusinessModuleNavItem(
            key: Key('waiter_nav_settings'),
            icon: Icons.tune_outlined,
            activeIcon: Icons.tune_rounded,
            label: 'Pengaturan',
          ),
        ],
        onTap: (idx) => setState(() => _currentIndex = idx),
      ),
    );
  }
}

class _KpiMetric extends StatelessWidget {
  final String label;
  final String value;

  const _KpiMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.accentGold,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
