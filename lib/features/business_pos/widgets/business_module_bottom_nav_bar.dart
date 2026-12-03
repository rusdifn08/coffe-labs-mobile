import 'package:flutter/material.dart';
import '../../../theme/business_theme.dart';

class BusinessPortraitBottomInsetScope extends InheritedWidget {
  final double extraBottomClearance;

  const BusinessPortraitBottomInsetScope({
    super.key,
    required this.extraBottomClearance,
    required super.child,
  });

  static double of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<
                BusinessPortraitBottomInsetScope>()
            ?.extraBottomClearance ??
        0.0;
  }

  @override
  bool updateShouldNotify(BusinessPortraitBottomInsetScope oldWidget) =>
      extraBottomClearance != oldWidget.extraBottomClearance;
}

class BusinessModuleNavItem {
  final Key? key;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;
  final Color badgeColor;

  const BusinessModuleNavItem({
    this.key,
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
    this.badgeColor = BusinessTheme.statusDanger,
  });
}

/// Bottom Navigation Bar terpadu untuk seluruh modul layanan tamu Mode Bisnis
/// (Live Brew, Waiters Call, Google Review, & QR Code 3-in-1).
///
/// Didesain agar tab aktif tampak sangat jelas, tegas, dan bercahaya hangat
/// sehingga mudah dilihat oleh barista maupun kasir saat operasional sibuk.
class BusinessModuleBottomNavBar extends StatelessWidget {
  final List<BusinessModuleNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const BusinessModuleBottomNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final extraBottom = BusinessPortraitBottomInsetScope.of(context);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: BusinessTheme.borderHighlighted, width: 1.1),
        ),
        boxShadow: [
          BoxShadow(
            color: BusinessTheme.espressoPrimary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: extraBottom),
          child: SizedBox(
            height: 66,
            child: Row(
            children: List.generate(items.length, (idx) {
              final it = items[idx];
              final selected = idx == currentIndex;
              return Expanded(
                child: InkWell(
                  key: it.key,
                  onTap: () => onTap(idx),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              padding: EdgeInsets.symmetric(
                                horizontal: selected ? 16 : 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                gradient: selected
                                    ? const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFF4E2710),
                                          Color(0xFF9A501C),
                                        ],
                                      )
                                    : null,
                                color: selected ? null : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                                border: selected
                                    ? Border.all(
                                        color: const Color(0xFFFBBF24)
                                            .withValues(alpha: 0.7),
                                        width: 1.0,
                                      )
                                    : null,
                                boxShadow: selected
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFFF59E0B)
                                              .withValues(alpha: 0.42),
                                          blurRadius: 12,
                                          spreadRadius: 0.5,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Icon(
                                selected ? it.activeIcon : it.icon,
                                size: 20,
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF6B5749),
                              ),
                            ),
                            if (it.badgeCount > 0)
                              Positioned(
                                right: -3,
                                top: -4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: it.badgeColor,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Text(
                                    it.badgeCount > 99
                                        ? '99+'
                                        : '${it.badgeCount}',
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
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            it.label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: selected ? 11.5 : 10.8,
                              fontWeight:
                                  selected ? FontWeight.w900 : FontWeight.w700,
                              letterSpacing: selected ? -0.1 : 0,
                              color: selected
                                  ? const Color(0xFF3A1D0C)
                                  : const Color(0xFF6B5749),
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
      ),
    );
  }
}
