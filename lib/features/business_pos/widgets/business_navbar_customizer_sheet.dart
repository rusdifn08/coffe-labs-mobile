import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/business_theme.dart';
import '../models/business_enterprise_models.dart';
import '../providers/business_enterprise_provider.dart';

enum _NavbarSlotTarget { left, center, right }

/// Modal interaktif untuk mengustomisasi 3 slot tombol operasional di Navbar Bawah
/// (`Kiri`, `Tengah Melayang / Notch`, `Kanan`) agar pengguna bebas memasang
/// Live Brew, Radar, Kasir, Display, Stock, Waiters Call, Google Review, dll.
Future<void> showBusinessNavbarCustomizerSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const BusinessNavbarCustomizerSheet(),
  );
}

class BusinessNavbarCustomizerSheet extends ConsumerStatefulWidget {
  const BusinessNavbarCustomizerSheet({super.key});

  @override
  ConsumerState<BusinessNavbarCustomizerSheet> createState() =>
      _BusinessNavbarCustomizerSheetState();
}

class _BusinessNavbarCustomizerSheetState
    extends ConsumerState<BusinessNavbarCustomizerSheet> {
  _NavbarSlotTarget _activeTarget = _NavbarSlotTarget.center;

  void _assignModuleToSlot(int tabIndex) {
    final notifier = ref.read(businessEnterpriseProvider.notifier);
    final s = ref.read(businessEnterpriseProvider).settings;
    var left = s.navSlotLeftIndex;
    var center = s.navSlotCenterIndex;
    var right = s.navSlotRightIndex;

    switch (_activeTarget) {
      case _NavbarSlotTarget.left:
        if (center == tabIndex) center = left;
        if (right == tabIndex) right = left;
        left = tabIndex;
        break;
      case _NavbarSlotTarget.center:
        if (left == tabIndex) left = center;
        if (right == tabIndex) right = center;
        center = tabIndex;
        break;
      case _NavbarSlotTarget.right:
        if (left == tabIndex) left = right;
        if (center == tabIndex) center = right;
        right = tabIndex;
        break;
    }

    HapticFeedback.selectionClick();
    notifier.updateSettings(
      s.copyWith(
        navSlotLeftIndex: left,
        navSlotCenterIndex: center,
        navSlotRightIndex: right,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(businessEnterpriseProvider).settings;
    final notifier = ref.read(businessEnterpriseProvider.notifier);

    final leftOpt = BusinessNavSlotOption.byTabIndex(
      settings.navSlotLeftIndex,
      fallbackIndex: 1,
    );
    final centerOpt = BusinessNavSlotOption.byTabIndex(
      settings.navSlotCenterIndex,
      fallbackIndex: 2,
    );
    final rightOpt = BusinessNavSlotOption.byTabIndex(
      settings.navSlotRightIndex,
      fallbackIndex: 3,
    );

    final activeSlotTabIndex = switch (_activeTarget) {
      _NavbarSlotTarget.left => leftOpt.tabIndex,
      _NavbarSlotTarget.center => centerOpt.tabIndex,
      _NavbarSlotTarget.right => rightOpt.tabIndex,
    };

    final maxH = MediaQuery.of(context).size.height * 0.86;

    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: const BoxDecoration(
        color: BusinessTheme.cardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: BusinessTheme.borderSubtle,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.space_dashboard_rounded,
                color: BusinessTheme.goldAccent,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Customisasi Navbar Bawah',
                  style: TextStyle(
                    color: BusinessTheme.textLight,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                key: const Key('nav_custom_reset_btn'),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  notifier.updateSettings(
                    settings.copyWith(
                      navSlotLeftIndex: 1,
                      navSlotCenterIndex: 2,
                      navSlotRightIndex: 3,
                    ),
                  );
                },
                child: const Text(
                  'Reset Default',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: BusinessTheme.espressoPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Visual preview & selector 5 slot navbar bawah
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: BusinessTheme.bgDark,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: BusinessTheme.borderSubtle),
            ),
            child: Row(
              children: [
                _FixedSlotPreview(
                  icon: Icons.home_rounded,
                  label: 'Home',
                ),
                _EditableSlotChip(
                  key: const Key('nav_custom_slot_left'),
                  option: leftOpt,
                  roleLabel: 'Kiri',
                  selected: _activeTarget == _NavbarSlotTarget.left,
                  onTap: () =>
                      setState(() => _activeTarget = _NavbarSlotTarget.left),
                ),
                _EditableSlotChip(
                  key: const Key('nav_custom_slot_center'),
                  option: centerOpt,
                  roleLabel: 'Tengah',
                  isCenterNotch: true,
                  selected: _activeTarget == _NavbarSlotTarget.center,
                  onTap: () =>
                      setState(() => _activeTarget = _NavbarSlotTarget.center),
                ),
                _EditableSlotChip(
                  key: const Key('nav_custom_slot_right'),
                  option: rightOpt,
                  roleLabel: 'Kanan',
                  selected: _activeTarget == _NavbarSlotTarget.right,
                  onTap: () =>
                      setState(() => _activeTarget = _NavbarSlotTarget.right),
                ),
                _FixedSlotPreview(
                  icon: Icons.settings_rounded,
                  label: 'Setting',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'PILIH MODUL UNTUK SLOT ${_activeTarget == _NavbarSlotTarget.left ? "KIRI" : (_activeTarget == _NavbarSlotTarget.center ? "TENGAH UTAMA" : "KANAN")}',
              style: const TextStyle(
                color: BusinessTheme.goldAccent,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: GridView.builder(
              shrinkWrap: true,
              itemCount: BusinessNavSlotOption.customizableModules.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 125,
                mainAxisExtent: 74,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemBuilder: (context, idx) {
                final opt = BusinessNavSlotOption.customizableModules[idx];
                final isAssignedHere = activeSlotTabIndex == opt.tabIndex;
                final usedElsewhere = !isAssignedHere &&
                    (leftOpt.tabIndex == opt.tabIndex ||
                        centerOpt.tabIndex == opt.tabIndex ||
                        rightOpt.tabIndex == opt.tabIndex);
                return InkWell(
                  key: Key('nav_custom_mod_${opt.tabIndex}'),
                  borderRadius: BorderRadius.circular(13),
                  onTap: () => _assignModuleToSlot(opt.tabIndex),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isAssignedHere
                          ? BusinessTheme.espressoPrimary
                          : (usedElsewhere
                              ? const Color(0xFFFFF8EC)
                              : Colors.white),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: isAssignedHere
                            ? BusinessTheme.goldAccent
                            : (usedElsewhere
                                ? BusinessTheme.goldAccent.withValues(alpha: 0.5)
                                : BusinessTheme.borderSubtle),
                        width: isAssignedHere ? 1.8 : 1.0,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isAssignedHere ? opt.activeIcon : opt.icon,
                          size: 21,
                          color: isAssignedHere
                              ? Colors.white
                              : BusinessTheme.espressoPrimary,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          opt.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isAssignedHere
                                ? Colors.white
                                : BusinessTheme.textLight,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              key: const Key('nav_custom_done_btn'),
              style: ElevatedButton.styleFrom(
                backgroundColor: BusinessTheme.espressoPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Selesai & Terapkan',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FixedSlotPreview extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FixedSlotPreview({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Opacity(
        opacity: 0.65,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: BusinessTheme.textMuted),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: BusinessTheme.textMuted,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Text(
              'Tetap',
              style: TextStyle(
                color: BusinessTheme.textMutedDark,
                fontSize: 8.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableSlotChip extends StatelessWidget {
  final BusinessNavSlotOption option;
  final String roleLabel;
  final bool selected;
  final bool isCenterNotch;
  final VoidCallback onTap;

  const _EditableSlotChip({
    super.key,
    required this.option,
    required this.roleLabel,
    required this.selected,
    this.isCenterNotch = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? BusinessTheme.goldAccent.withValues(alpha: 0.16)
                : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? BusinessTheme.goldAccent
                  : BusinessTheme.borderSubtle,
              width: selected ? 1.8 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(isCenterNotch ? 6 : 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCenterNotch
                      ? BusinessTheme.espressoPrimary
                      : BusinessTheme.bgDark,
                ),
                child: Icon(
                  option.activeIcon,
                  size: isCenterNotch ? 16 : 15,
                  color: isCenterNotch
                      ? Colors.white
                      : BusinessTheme.espressoPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                option.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: BusinessTheme.textLight,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                roleLabel,
                style: TextStyle(
                  color: selected
                      ? BusinessTheme.goldAccent
                      : BusinessTheme.textMuted,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
