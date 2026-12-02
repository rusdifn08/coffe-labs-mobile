import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/auth_service.dart';
import '../../../../theme/app_theme.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../domain/waiter_call_models.dart';
import '../controllers/waiter_call_controller.dart';

class GlobalWaiterCallOverlayHost extends ConsumerStatefulWidget {
  final Widget child;
  const GlobalWaiterCallOverlayHost({super.key, required this.child});

  @override
  ConsumerState<GlobalWaiterCallOverlayHost> createState() =>
      _GlobalWaiterCallOverlayHostState();
}

class _GlobalWaiterCallOverlayHostState
    extends ConsumerState<GlobalWaiterCallOverlayHost>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  Timer? _tickTimer;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = ref.read(authControllerProvider).value;
      ref.read(waiterCallControllerProvider.notifier).syncBusinessSession(user);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(ref.read(waiterCallControllerProvider.notifier).onAppResumed());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tickTimer?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _ensureTicker(bool needsTick) {
    if (needsTick && _tickTimer == null) {
      _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!needsTick && _tickTimer != null) {
      _tickTimer?.cancel();
      _tickTimer = null;
    }
  }

  String _formatElapsed(DateTime createdAt) {
    final sec = DateTime.now().difference(createdAt).inSeconds.clamp(0, 3599);
    final mm = (sec ~/ 60).toString().padLeft(2, '0');
    final ss = (sec % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AuthUser?>>(authControllerProvider, (_, next) {
      ref
          .read(waiterCallControllerProvider.notifier)
          .syncBusinessSession(next.value);
    });

    final waiterState = ref.watch(waiterCallControllerProvider);
    final urgentCall = waiterState.urgentRingingCall;
    _ensureTicker(urgentCall != null);

    return Stack(
      children: [
        widget.child,
        if (urgentCall != null)
          Positioned.fill(
            child: _UrgentBellFullscreen(
              key: const Key('global_waiter_call_banner'),
              call: urgentCall,
              settings: waiterState.settings,
              elapsedText: _formatElapsed(urgentCall.createdAt),
              pulse: _pulseCtrl,
              onAckDefault: () => ref
                  .read(waiterCallControllerProvider.notifier)
                  .acknowledgeCall(urgentCall.id),
              onAckSecondary: () => ref
                  .read(waiterCallControllerProvider.notifier)
                  .acknowledgeCall(
                    urgentCall.id,
                    customMessage:
                        waiterState.settings.secondaryQuickReplyMessage,
                  ),
            ),
          ),
      ],
    );
  }
}

class _UrgentBellFullscreen extends StatelessWidget {
  final WaiterCallItem call;
  final WaiterCallSettings settings;
  final String elapsedText;
  final Animation<double> pulse;
  final VoidCallback onAckDefault;
  final VoidCallback onAckSecondary;

  const _UrgentBellFullscreen({
    super.key,
    required this.call,
    required this.settings,
    required this.elapsedText,
    required this.pulse,
    required this.onAckDefault,
    required this.onAckSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final isUrgent = call.status == WaiterCallStatus.escalatedUrgent;
    final accent =
        isUrgent ? const Color(0xFFEF4444) : const Color(0xFFF59E0B);
    final size = MediaQuery.sizeOf(context);
    final maxCardWidth = math.min(420.0, size.width - 28);

    // Material without Tooltip — host sits outside Navigator Overlay.
    return Material(
      color: Colors.transparent,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ModalBarrier(
            dismissible: false,
            color: Color(0xCC0B0705),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
                child: AnimatedBuilder(
                  animation: pulse,
                  builder: (context, child) {
                    final glow = 0.28 + (pulse.value * 0.42);
                    return Container(
                      width: maxCardWidth,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: glow),
                            blurRadius: 36,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: child,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1F1510), Color(0xFF120C09)],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: accent, width: 2.2),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Text(
                            isUrgent
                                ? 'ALARM PRIORITAS • PANGGIL WAITERS'
                                : 'PANGGILAN WAITERS MASUK',
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        AnimatedBuilder(
                          animation: pulse,
                          builder: (context, _) {
                            final scale = 1.0 + (pulse.value * 0.08);
                            return Transform.scale(
                              scale: scale,
                              child: Container(
                                width: 86,
                                height: 86,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: accent.withValues(alpha: 0.18),
                                  border: Border.all(color: accent, width: 2),
                                ),
                                child: Icon(
                                  Icons.notifications_active_rounded,
                                  color: accent,
                                  size: 44,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        Text(
                          call.seatLabel.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.4,
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          call.zoneArea,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFE7DDD3),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              Text(
                                call.reason.labelId,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (call.guestNote?.trim().isNotEmpty ?? false) ...[
                                const SizedBox(height: 4),
                                Text(
                                  call.guestNote!.trim(),
                                  textAlign: TextAlign.center,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFD6CBC0),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.timer_rounded, size: 16, color: accent),
                            const SizedBox(width: 6),
                            Text(
                              'Menunggu $elapsedText',
                              style: TextStyle(
                                color: accent,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: const Key('waiter_overlay_ack_btn'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF16A34A),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: onAckDefault,
                            icon: const Icon(Icons.check_circle_rounded, size: 20),
                            label: Text(
                              settings.defaultQuickReplyMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            key: const Key('waiter_overlay_wait2m_btn'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.accentGold,
                              side: const BorderSide(
                                color: AppTheme.accentGold,
                                width: 1.4,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: onAckSecondary,
                            child: Text(
                              settings.secondaryQuickReplyMessage,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Alarm berhenti setelah Anda menekan salah satu aksi di atas.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
