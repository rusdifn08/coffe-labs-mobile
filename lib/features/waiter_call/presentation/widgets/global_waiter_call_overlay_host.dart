import 'dart:async';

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
    extends ConsumerState<GlobalWaiterCallOverlayHost> {
  Timer? _tickTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = ref.read(authControllerProvider).value;
      ref.read(waiterCallControllerProvider.notifier).syncBusinessSession(user);
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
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
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: _UrgentBellBanner(
                  key: const Key('global_waiter_call_banner'),
                  call: urgentCall,
                  settings: waiterState.settings,
                  elapsedText: _formatElapsed(urgentCall.createdAt),
                  isMuted: waiterState.isMutedLocally,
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
                  onToggleMute: () => ref
                      .read(waiterCallControllerProvider.notifier)
                      .toggleLocalMute(),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _UrgentBellBanner extends StatelessWidget {
  final WaiterCallItem call;
  final WaiterCallSettings settings;
  final String elapsedText;
  final bool isMuted;
  final VoidCallback onAckDefault;
  final VoidCallback onAckSecondary;
  final VoidCallback onToggleMute;

  const _UrgentBellBanner({
    super.key,
    required this.call,
    required this.settings,
    required this.elapsedText,
    required this.isMuted,
    required this.onAckDefault,
    required this.onAckSecondary,
    required this.onToggleMute,
  });

  @override
  Widget build(BuildContext context) {
    final isUrgent = call.status == WaiterCallStatus.escalatedUrgent;
    final borderColor =
        isUrgent ? const Color(0xFFEF4444) : const Color(0xFFF59E0B);

    return Material(
      color: const Color(0xFF1B130E),
      elevation: 10,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor, width: 1.8),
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
                    color: borderColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.notifications_active_rounded,
                    color: borderColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${call.seatLabel.toUpperCase()} • ${call.zoneArea}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '${call.reason.labelId}${(call.guestNote?.isNotEmpty ?? false) ? ' • ${call.guestNote}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFE7DDD3),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: borderColor.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    elapsedText,
                    style: TextStyle(
                      color: borderColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('waiter_overlay_mute_btn'),
                  visualDensity: VisualDensity.compact,
                  tooltip: isMuted ? 'Bunyikan' : 'Senyapkan',
                  onPressed: onToggleMute,
                  icon: Icon(
                    isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                    color: Colors.white70,
                    size: 19,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.icon(
                  key: const Key('waiter_overlay_ack_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: onAckDefault,
                  icon: const Icon(Icons.check_circle_rounded, size: 16),
                  label: Text(
                    settings.defaultQuickReplyMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                OutlinedButton(
                  key: const Key('waiter_overlay_wait2m_btn'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.accentGold,
                    side: const BorderSide(color: AppTheme.accentGold),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: onAckSecondary,
                  child: const Text(
                    'Tunggu 2 Mnt',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
