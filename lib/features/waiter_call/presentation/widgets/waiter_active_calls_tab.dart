import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/waiter_call_models.dart';

class WaiterActiveCallsTab extends StatelessWidget {
  final List<WaiterCallItem> activeCalls;
  final WaiterCallSettings settings;
  final ValueChanged<String> onAckDefault;
  final ValueChanged<String> onAckSecondary;
  final ValueChanged<String> onResolve;
  final VoidCallback onTestRing;

  const WaiterActiveCallsTab({
    super.key,
    required this.activeCalls,
    required this.settings,
    required this.onAckDefault,
    required this.onAckSecondary,
    required this.onResolve,
    required this.onTestRing,
  });

  @override
  Widget build(BuildContext context) {
    final ringing = activeCalls.where((c) => c.isRinging).toList();
    final acknowledged =
        activeCalls.where((c) => c.status == WaiterCallStatus.acknowledged).toList();

    if (activeCalls.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFECE2D6)),
            ),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFAF3E8),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    size: 30,
                    color: AppTheme.primaryBrown,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Belum Ada Panggilan Meja Aktif',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Saat pelanggan memindai QR stiker meja dan mengetuk "Panggil Waiters", bel & notifikasi 1-tap langsung berdering di sini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const Key('waiter_empty_test_bell_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryBrown,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: onTestRing,
                  icon: const Icon(Icons.ring_volume_rounded, size: 17),
                  label: const Text(
                    'Simulasi Panggilan Masuk',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (ringing.isNotEmpty) ...[
          Text(
            'SEDANG BERDERING (${ringing.length})',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFFB91C1C),
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 8),
          for (final item in ringing)
            _CallQueueCard(
              item: item,
              defaultReply: settings.defaultQuickReplyMessage,
              onAckDefault: () => onAckDefault(item.id),
              onAckSecondary: () => onAckSecondary(item.id),
              onResolve: () => onResolve(item.id),
            ),
          const SizedBox(height: 12),
        ],
        if (acknowledged.isNotEmpty) ...[
          Text(
            'SEDANG DILAYANI (${acknowledged.length})',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF15803D),
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 8),
          for (final item in acknowledged)
            _CallQueueCard(
              item: item,
              defaultReply: settings.defaultQuickReplyMessage,
              onAckDefault: () => onAckDefault(item.id),
              onAckSecondary: () => onAckSecondary(item.id),
              onResolve: () => onResolve(item.id),
            ),
        ],
      ],
    );
  }
}

class _CallQueueCard extends StatelessWidget {
  final WaiterCallItem item;
  final String defaultReply;
  final VoidCallback onAckDefault;
  final VoidCallback onAckSecondary;
  final VoidCallback onResolve;

  const _CallQueueCard({
    required this.item,
    required this.defaultReply,
    required this.onAckDefault,
    required this.onAckSecondary,
    required this.onResolve,
  });

  @override
  Widget build(BuildContext context) {
    final isRinging = item.isRinging;
    final isUrgent = item.status == WaiterCallStatus.escalatedUrgent;
    final accent = isRinging
        ? (isUrgent ? const Color(0xFFDC2626) : const Color(0xFFD97706))
        : const Color(0xFF16A34A);

    if (!isRinging) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF10B981).withValues(alpha: 0.45),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF059669).withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              decoration: const BoxDecoration(
                color: Color(0xFFF0FDF4),
                borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                border: Border(
                  bottom: BorderSide(color: Color(0xFFDCFCE7)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      item.reason.icon,
                      color: const Color(0xFF15803D),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.seatLabel} • ${item.zoneArea}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.reason.labelId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF15803D),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.directions_walk_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'OTW MEJA',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.guestNote != null &&
                      item.guestNote!.trim().isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.bgCream,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: AppTheme.borderWarm),
                      ),
                      child: Text(
                        '"${item.guestNote!.trim()}"',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontStyle: FontStyle.italic,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ),
                  ],
                  if (item.quickReplyMessage != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 15,
                            color: Color(0xFF15803D),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Balasan: "${item.quickReplyMessage}" • ${item.claimedByName ?? 'Barista'}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF15803D),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      key: Key('waiter_card_resolve_${item.id}'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryBrown,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: onResolve,
                      icon: const Icon(Icons.done_all_rounded, size: 20),
                      label: const Text(
                        'Selesai Dilayani',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isRinging ? accent.withValues(alpha: 0.65) : const Color(0xFFBBF7D0),
          width: isRinging ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item.reason.icon, color: accent, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.seatLabel} • ${item.zoneArea}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      item.reason.labelId,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isRinging ? (isUrgent ? 'PRIORITAS' : 'BERDERING') : 'OTW MEJA',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          if (item.guestNote != null && item.guestNote!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '"${item.guestNote!.trim()}"',
              style: const TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: AppTheme.textDark,
              ),
            ),
          ],
          if (!isRinging && item.quickReplyMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              'Balasan: "${item.quickReplyMessage}" • ${item.claimedByName ?? 'Barista'}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF15803D),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (isRinging) ...[
                FilledButton.icon(
                  key: Key('waiter_card_ack_${item.id}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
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
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: Text(
                    defaultReply,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryBrown,
                    side: const BorderSide(color: AppTheme.primaryBrown),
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
              ] else
                FilledButton.icon(
                  key: Key('waiter_card_resolve_${item.id}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryBrown,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: onResolve,
                  icon: const Icon(Icons.done_all_rounded, size: 16),
                  label: const Text(
                    'Selesai Dilayani',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
