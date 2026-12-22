import 'package:flutter/material.dart';

enum CafeQrBundleLayout {
  tripleColumn('TRIPLE_COLUMN', '3 Kolom Horizontal'),
  stackedCards('STACKED_CARDS', 'Kartu Bertingkat'),
  heroWaiter('HERO_WAITER', 'Hero Panggil Waiters');

  final String id;
  final String label;
  const CafeQrBundleLayout(this.id, this.label);
}

class CafeQrBundleTheme {
  final String id;
  final String label;
  final Color bg;
  final Color fg;
  final Color accent;
  final Color cardBg;
  final String styleTag;

  const CafeQrBundleTheme({
    required this.id,
    required this.label,
    required this.bg,
    required this.fg,
    required this.accent,
    required this.cardBg,
    required this.styleTag,
  });

  static const List<CafeQrBundleTheme> presets = [
    CafeQrBundleTheme(
      id: 'espresso_noir',
      label: 'Espresso Noir',
      bg: Color(0xFF16120F),
      fg: Color(0xFFFAF3E8),
      accent: Color(0xFFD4A373),
      cardBg: Color(0xFF221A15),
      styleTag: 'Luxury Dark',
    ),
    CafeQrBundleTheme(
      id: 'warm_cream',
      label: 'Warm Cream',
      bg: Color(0xFFFAF3E8),
      fg: Color(0xFF2C1810),
      accent: Color(0xFF8D4E00),
      cardBg: Color(0xFFFFFFFF),
      styleTag: 'Specialty Soft',
    ),
    CafeQrBundleTheme(
      id: 'emerald_concierge',
      label: 'Emerald Concierge',
      bg: Color(0xFF064E3B),
      fg: Color(0xFFFFFFFF),
      accent: Color(0xFF6EE7B7),
      cardBg: Color(0xFF0B6B50),
      styleTag: 'Fresh Green',
    ),
    CafeQrBundleTheme(
      id: 'midnight_gold',
      label: 'Midnight Gold',
      bg: Color(0xFF0F172A),
      fg: Color(0xFFF8FAFC),
      accent: Color(0xFFFBBF24),
      cardBg: Color(0xFF1E293B),
      styleTag: 'Premium Night',
    ),
    CafeQrBundleTheme(
      id: 'sakura_blush',
      label: 'Sakura Blush',
      bg: Color(0xFFFFF1F2),
      fg: Color(0xFF881337),
      accent: Color(0xFFFB7185),
      cardBg: Color(0xFFFFFFFF),
      styleTag: 'Soft Pink',
    ),
    CafeQrBundleTheme(
      id: 'ocean_teal',
      label: 'Ocean Teal',
      bg: Color(0xFF042F2E),
      fg: Color(0xFFCCFBF1),
      accent: Color(0xFF2DD4BF),
      cardBg: Color(0xFF115E59),
      styleTag: 'Cool Teal',
    ),
    CafeQrBundleTheme(
      id: 'terracotta_roast',
      label: 'Terracotta Roast',
      bg: Color(0xFF7C2D12),
      fg: Color(0xFFFFF7ED),
      accent: Color(0xFFFDBA74),
      cardBg: Color(0xFF9A3412),
      styleTag: 'Warm Roast',
    ),
    CafeQrBundleTheme(
      id: 'matcha_studio',
      label: 'Matcha Studio',
      bg: Color(0xFFECFDF5),
      fg: Color(0xFF14532D),
      accent: Color(0xFF65A30D),
      cardBg: Color(0xFFFFFFFF),
      styleTag: 'Matcha Light',
    ),
    CafeQrBundleTheme(
      id: 'charcoal_mono',
      label: 'Charcoal Mono',
      bg: Color(0xFF111827),
      fg: Color(0xFFF9FAFB),
      accent: Color(0xFF9CA3AF),
      cardBg: Color(0xFF1F2937),
      styleTag: 'Minimal Mono',
    ),
    CafeQrBundleTheme(
      id: 'indigo_night',
      label: 'Indigo Night',
      bg: Color(0xFF1E1B4B),
      fg: Color(0xFFEEF2FF),
      accent: Color(0xFFA5B4FC),
      cardBg: Color(0xFF312E81),
      styleTag: 'Modern Indigo',
    ),
  ];
}

class CafeQrBundleSpec {
  final String cafeName;
  final String seatLabel;
  final String zoneArea;
  final String googleReviewUrl;
  final String waiterCallUrl;
  final String liveBrewUrl;
  final CafeQrBundleTheme theme;
  final CafeQrBundleLayout layout;

  const CafeQrBundleSpec({
    required this.cafeName,
    required this.seatLabel,
    required this.zoneArea,
    required this.googleReviewUrl,
    required this.waiterCallUrl,
    required this.liveBrewUrl,
    required this.theme,
    this.layout = CafeQrBundleLayout.tripleColumn,
  });
}
