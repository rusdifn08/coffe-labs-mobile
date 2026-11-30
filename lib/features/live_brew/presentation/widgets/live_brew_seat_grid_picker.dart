import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/live_brew_mirror_models.dart';

/// Grid 2 kolom profesional untuk memilih Meja / Kursi Kafe atau mode Personal / Takeaway
/// saat akan menyeduh atau memulai siaran Live Brew.
class LiveBrewSeatGridPicker extends StatelessWidget {
  final List<CafeSeatModel> seats;
  final String? selectedSeatId;
  final bool canManageTableStudio;
  final String requiredStudioTierLabel;
  final bool isLoading;
  final ValueChanged<String?> onSelectSeat;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenSeatStudio;
  final VoidCallback? onUpgradeStudio;

  const LiveBrewSeatGridPicker({
    super.key,
    required this.seats,
    required this.selectedSeatId,
    required this.canManageTableStudio,
    this.requiredStudioTierLabel = 'Business',
    this.isLoading = false,
    required this.onSelectSeat,
    this.onRefresh,
    this.onOpenSeatStudio,
    this.onUpgradeStudio,
  });

  IconData _iconForSeat(CafeSeatKind kind) {
    switch (kind) {
      case CafeSeatKind.kursiBar:
        return Icons.chair_alt_rounded;
      case CafeSeatKind.vipRoom:
        return Icons.weekend_rounded;
      case CafeSeatKind.outdoor:
        return Icons.deck_rounded;
      case CafeSeatKind.takeawayCounter:
        return Icons.local_mall_rounded;
      case CafeSeatKind.meja:
        return Icons.table_restaurant_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool showActionCard = !canManageTableStudio || seats.isEmpty;
    final int itemCount = showActionCard ? 2 : (1 + seats.length);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Pilih Meja / Target Siaran',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppTheme.textDark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.borderWarm),
              ),
              child: Text(
                canManageTableStudio && seats.isNotEmpty
                    ? '${seats.length} Meja'
                    : 'Personal',
                style: const TextStyle(
                  color: AppTheme.primaryBrown,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (onRefresh != null) ...[
              const SizedBox(width: 4),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: isLoading ? null : onRefresh,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: isLoading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.primaryBrown,
                          ),
                        )
                      : const Icon(
                          Icons.refresh_rounded,
                          size: 16,
                          color: AppTheme.primaryBrown,
                        ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 272),
          child: GridView.builder(
            shrinkWrap: true,
            physics: itemCount > 4
                ? const BouncingScrollPhysics()
                : const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              mainAxisExtent: 84,
            ),
            itemCount: itemCount,
            itemBuilder: (_, idx) {
              if (idx == 0) {
                return _buildPersonalCard(selected: selectedSeatId == null);
              }
              if (!canManageTableStudio) {
                return _buildUpgradeStudioCard();
              }
              if (seats.isEmpty) {
                return _buildCreateSeatActionCard();
              }
              final seat = seats[idx - 1];
              return _buildSeatCard(
                seat,
                selected: selectedSeatId == seat.id,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPersonalCard({required bool selected}) {
    return _GridCardSurface(
      selected: selected,
      onTap: () => onSelectSeat(null),
      icon: Icons.sensors_rounded,
      iconBg: selected
          ? AppTheme.primaryBrown.withValues(alpha: 0.14)
          : const Color(0xFFF3ECE2),
      iconColor: AppTheme.primaryBrown,
      statusLabel: 'Takeaway',
      statusBg: const Color(0xFFF5EFE6),
      statusColor: AppTheme.primaryBrown,
      title: 'Personal / Tamu',
      subtitle: 'Link Kode 13-Digit',
    );
  }

  Widget _buildSeatCard(CafeSeatModel seat, {required bool selected}) {
    final bool hasOrders = seat.activeItemsCount > 0;
    final bool hasSession = seat.activeLiveSessionId != null;
    final String statusLabel = hasOrders
        ? '${seat.activeItemsCount} Item'
        : (hasSession ? 'LIVE' : 'Kosong');
    final Color statusBg = hasOrders
        ? const Color(0xFFFFF7ED)
        : (hasSession ? const Color(0xFFECFDF5) : const Color(0xFFF5EFE6));
    final Color statusColor = hasOrders
        ? const Color(0xFFEA580C)
        : (hasSession ? const Color(0xFF15803D) : AppTheme.textMuted);

    return _GridCardSurface(
      selected: selected,
      onTap: () => onSelectSeat(seat.id),
      icon: _iconForSeat(seat.seatKind),
      iconBg: selected
          ? AppTheme.primaryBrown.withValues(alpha: 0.14)
          : const Color(0xFFF5EFE6),
      iconColor: AppTheme.primaryBrown,
      statusLabel: statusLabel,
      statusBg: statusBg,
      statusColor: statusColor,
      title: seat.seatLabel,
      subtitle: '${seat.zoneArea} · ${seat.capacityPersons} org',
    );
  }

  Widget _buildCreateSeatActionCard() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onOpenSeatStudio,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppTheme.primaryBrown.withValues(alpha: 0.35),
            ),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.add_circle_outline_rounded,
                    size: 16,
                    color: AppTheme.primaryBrown,
                  ),
                  SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'Tambah Meja',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppTheme.primaryBrown,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4),
              Text(
                'Buat QR meja di Studio',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppTheme.textMuted, fontSize: 10.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpgradeStudioCard() {
    return Material(
      color: const Color(0xFFFFFBF2),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onUpgradeStudio,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 15,
                    color: Color(0xFFB45309),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'Meja ($requiredStudioTierLabel)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF92400E),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Ketuk untuk buka QR Meja',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Color(0xFFB45309), fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GridCardSurface extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String statusLabel;
  final Color statusBg;
  final Color statusColor;
  final String title;
  final String subtitle;

  const _GridCardSurface({
    required this.selected,
    required this.onTap,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.statusLabel,
    required this.statusBg,
    required this.statusColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppTheme.primaryBrown.withValues(alpha: 0.07)
          : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppTheme.primaryBrown : AppTheme.borderWarm,
              width: selected ? 1.8 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryBrown.withValues(
                  alpha: selected ? 0.08 : 0.03,
                ),
                blurRadius: selected ? 8 : 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 14, color: iconColor),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      statusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: AppTheme.primaryBrown,
                    ),
                  ],
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
