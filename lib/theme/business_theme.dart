import 'package:flutter/material.dart';

/// Executive Bright Theme & Color Palette for Coffee Labs Mode Business.
/// Clean, warm specialty-coffee ivory canvas (#F7F3EC) paired with pure crisp
/// white surfaces (#FFFFFF), rich caramel amber (#C26A1B), and deep espresso
/// typography (#231710) for effortless all-day readability.
class BusinessTheme {
  // Bright, Crisp & Warm Specialty Coffee Surfaces (Backwards-compatible token names)
  static const Color bgDark = Color(0xFFF7F3EC);
  static const Color bgSurface = Color(0xFFF0E9DF);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color surfaceCard = cardBg;
  static const Color cardElevated = Color(0xFFFFFFFF);
  static const Color cardHover = Color(0xFFFAF6F0);
  static const Color modalBg = Color(0xFFFFFFFF);

  // Borders & Dividers
  static const Color borderSubtle = Color(0xFFE6DCCE);
  static const Color borderHighlighted = Color(0xFFD4C2AC);
  static const Color borderGold = Color(0xFFD97706);

  // Brand & Executive Accents
  static const Color goldAccent = Color(0xFFC26A1B);
  static const Color goldLight = Color(0xFFF59E0B);
  static const Color amberWarm = Color(0xFFD97706);
  static const Color copperWarm = Color(0xFF8D4925);
  static const Color espressoPrimary = Color(0xFF4E2710);

  // Typography (Deep Espresso contrast on Bright Surfaces)
  static const Color textLight = Color(0xFF231710);
  static const Color textSecondary = Color(0xFF5A4537);
  static const Color textMuted = Color(0xFF7D6B5D);
  static const Color textMutedDark = Color(0xFF9E8D80);

  // Navigation Bar & Sidebar
  static const Color navBarBg = Color(0xFFFFFFFF);
  static const Color navBarBorder = Color(0xFFE6DCCE);

  // Status Indicators
  static const Color statusSuccess = Color(0xFF059669);
  static const Color statusWarning = Color(0xFFD97706);
  static const Color statusDanger = Color(0xFFDC2626);
  static const Color statusInfo = Color(0xFF2563EB);

  // Curated Bright Feature Card Accent Palette
  static const List<Color> featureAccentPalette = [
    Color(0xFFC26A1B), // 0: Caramel Amber (POS)
    Color(0xFF0F766E), // 1: Emerald Teal (Live Brew)
    Color(0xFFEA580C), // 2: Warm Tangerine (Waiters)
    Color(0xFF2563EB), // 3: Sapphire Blue (Radar)
    Color(0xFF059669), // 4: Mint Emerald (Keuangan)
    Color(0xFF7C3AED), // 5: Royal Violet (Stock / QR)
  ];

  // Pre-configured BoxDecorations
  static BoxDecoration cardDecoration({
    Color backgroundColor = cardBg,
    Color borderColor = borderSubtle,
    double borderRadius = 18.0,
    bool hasGoldGlow = false,
  }) {
    return BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: hasGoldGlow ? goldAccent.withValues(alpha: 0.45) : borderColor,
        width: 1.0,
      ),
      boxShadow: [
        BoxShadow(
          color: hasGoldGlow
              ? goldAccent.withValues(alpha: 0.14)
              : espressoPrimary.withValues(alpha: 0.06),
          blurRadius: hasGoldGlow ? 16 : 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  static BoxDecoration featureCardDecoration({
    required Color accentColor,
    double borderRadius = 22.0,
  }) {
    return BoxDecoration(
      color: cardBg,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: accentColor.withValues(alpha: 0.24),
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: accentColor.withValues(alpha: 0.08),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: espressoPrimary.withValues(alpha: 0.04),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  static BoxDecoration badgeDecoration({
    required Color color,
    double borderRadius = 8.0,
  }) {
    return BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: color.withValues(alpha: 0.35), width: 0.9),
    );
  }
}
