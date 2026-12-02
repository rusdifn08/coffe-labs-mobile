import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CustomBrewFloatingDock extends StatelessWidget {
  final VoidCallback onVoiceTap;
  final VoidCallback onAddTap;

  const CustomBrewFloatingDock({
    super.key,
    required this.onVoiceTap,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(36),
        border: Border.all(
          color: const Color(0xFFE7D8C9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4E2710).withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Large Voice AI Button (icon-first, zero text clutter)
          Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('brew_selection_voice_ai_btn'),
              borderRadius: BorderRadius.circular(28),
              onTap: () {
                HapticFeedback.mediumImpact();
                onVoiceTap();
              },
              child: Ink(
                width: 78,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFF59E0B),
                      Color(0xFFD97706),
                      Color(0xFF8D4925),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFD97706).withValues(alpha: 0.36),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      CupertinoIcons.mic_fill,
                      color: Colors.white,
                      size: 26,
                    ),
                    Positioned(
                      top: 9,
                      right: 13,
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xFFFEF3C7),
                        size: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Professional Icon-Only "+" Button (no text)
          Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('brew_selection_add_btn'),
              borderRadius: BorderRadius.circular(28),
              onTap: () {
                HapticFeedback.lightImpact();
                onAddTap();
              },
              child: Ink(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF4E2710),
                      Color(0xFF7A4420),
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0xFFF4C465),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4E2710).withValues(alpha: 0.34),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 28,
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
