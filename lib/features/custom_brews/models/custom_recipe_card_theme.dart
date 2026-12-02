import 'package:flutter/material.dart';

class CustomCardThemePreset {
  final String id;
  final String nameId;
  final String nameEn;
  final Color gradientStart;
  final Color gradientEnd;
  final Color surfaceColor;
  final Color accentColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;
  final Color metricBgColor;
  final Color previewDotColor;
  final bool isDark;

  const CustomCardThemePreset({
    required this.id,
    required this.nameId,
    required this.nameEn,
    required this.gradientStart,
    required this.gradientEnd,
    required this.surfaceColor,
    required this.accentColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.metricBgColor,
    required this.previewDotColor,
    this.isDark = false,
  });

  static const CustomCardThemePreset autoOption = CustomCardThemePreset(
    id: 'auto',
    nameId: 'Otomatis',
    nameEn: 'Smart Auto',
    gradientStart: Color(0xFF9A3412),
    gradientEnd: Color(0xFFF59E0B),
    surfaceColor: Color(0xFFFFFBF5),
    accentColor: Color(0xFFB45309),
    borderColor: Color(0xFFFDE68A),
    titleColor: Color(0xFF2C1810),
    subtitleColor: Color(0xFF785A46),
    metricBgColor: Color(0xFFFEF3C7),
    previewDotColor: Color(0xFFD97706),
  );

  static const CustomCardThemePreset roastGold = CustomCardThemePreset(
    id: 'roast_gold',
    nameId: 'Amber Roast',
    nameEn: 'Amber Roast',
    gradientStart: Color(0xFFB45309),
    gradientEnd: Color(0xFFE59849),
    surfaceColor: Color(0xFFFFFBF5),
    accentColor: Color(0xFFB45309),
    borderColor: Color(0xFFF5D8B0),
    titleColor: Color(0xFF2C1810),
    subtitleColor: Color(0xFF7A5638),
    metricBgColor: Color(0xFFFEF3C7),
    previewDotColor: Color(0xFFD97706),
  );

  static const CustomCardThemePreset berryVelvet = CustomCardThemePreset(
    id: 'berry_velvet',
    nameId: 'Berry Wine',
    nameEn: 'Berry Wine',
    gradientStart: Color(0xFF9D174D),
    gradientEnd: Color(0xFFEC4899),
    surfaceColor: Color(0xFFFFF5F8),
    accentColor: Color(0xFFBE185D),
    borderColor: Color(0xFFFBCFE8),
    titleColor: Color(0xFF4A0D25),
    subtitleColor: Color(0xFF8C3B5C),
    metricBgColor: Color(0xFFFCE7F3),
    previewDotColor: Color(0xFFDB2777),
  );

  static const CustomCardThemePreset citrusSun = CustomCardThemePreset(
    id: 'citrus_sun',
    nameId: 'Citrus Sun',
    nameEn: 'Citrus Sun',
    gradientStart: Color(0xFFD97706),
    gradientEnd: Color(0xFFF59E0B),
    surfaceColor: Color(0xFFFFFBEB),
    accentColor: Color(0xFFB45309),
    borderColor: Color(0xFFFDE68A),
    titleColor: Color(0xFF422006),
    subtitleColor: Color(0xFF855814),
    metricBgColor: Color(0xFFFEF3C7),
    previewDotColor: Color(0xFFF59E0B),
  );

  static const CustomCardThemePreset emeraldBotanical = CustomCardThemePreset(
    id: 'emerald_botanical',
    nameId: 'Botanical',
    nameEn: 'Botanical Jade',
    gradientStart: Color(0xFF065F46),
    gradientEnd: Color(0xFF10B981),
    surfaceColor: Color(0xFFF2FBF7),
    accentColor: Color(0xFF047857),
    borderColor: Color(0xFFA7F3D0),
    titleColor: Color(0xFF063B2C),
    subtitleColor: Color(0xFF2D6A56),
    metricBgColor: Color(0xFFD1FAE5),
    previewDotColor: Color(0xFF10B981),
  );

  static const CustomCardThemePreset glacierTeal = CustomCardThemePreset(
    id: 'glacier_teal',
    nameId: 'Glacier Iced',
    nameEn: 'Glacier Iced',
    gradientStart: Color(0xFF0369A1),
    gradientEnd: Color(0xFF0EA5E9),
    surfaceColor: Color(0xFFF0F9FF),
    accentColor: Color(0xFF0284C7),
    borderColor: Color(0xFFBAE6FD),
    titleColor: Color(0xFF0C3652),
    subtitleColor: Color(0xFF336685),
    metricBgColor: Color(0xFFE0F2FE),
    previewDotColor: Color(0xFF0EA5E9),
  );

  static const CustomCardThemePreset royalIndigo = CustomCardThemePreset(
    id: 'royal_indigo',
    nameId: 'Geisha Indigo',
    nameEn: 'Geisha Indigo',
    gradientStart: Color(0xFF4338CA),
    gradientEnd: Color(0xFF7C3AED),
    surfaceColor: Color(0xFFF6F4FF),
    accentColor: Color(0xFF5B21B6),
    borderColor: Color(0xFFDDD6FE),
    titleColor: Color(0xFF23164B),
    subtitleColor: Color(0xFF57448E),
    metricBgColor: Color(0xFFEDE9FE),
    previewDotColor: Color(0xFF7C3AED),
  );

  static const CustomCardThemePreset espressoNoir = CustomCardThemePreset(
    id: 'espresso_noir',
    nameId: 'Espresso Luxe',
    nameEn: 'Espresso Luxe',
    gradientStart: Color(0xFF1D1410),
    gradientEnd: Color(0xFF4A2B18),
    surfaceColor: Color(0xFF211712),
    accentColor: Color(0xFFF4C465),
    borderColor: Color(0xFF5D3A24),
    titleColor: Colors.white,
    subtitleColor: Color(0xFFD6C3B3),
    metricBgColor: Color(0xFF36251C),
    previewDotColor: Color(0xFFF4C465),
    isDark: true,
  );

  static const List<CustomCardThemePreset> selectorPresets = [
    autoOption,
    roastGold,
    berryVelvet,
    citrusSun,
    emeraldBotanical,
    glacierTeal,
    royalIndigo,
    espressoNoir,
  ];

  static const List<String> patternOptions = [
    'waves',
    'dots',
    'rings',
    'minimal',
  ];

  static const List<String> badgePresets = [
    '',
    'Signature',
    'Daily Driver',
    'Competition',
    'Iced Special',
    'Morning Cup',
    'Experimental',
  ];

  static CustomCardThemePreset resolvePresetById(String? id) {
    final clean = (id ?? '').trim();
    for (final p in selectorPresets) {
      if (p.id == clean && p.id != 'auto') return p;
    }
    return roastGold;
  }

  static CustomCardThemePreset resolveTheme(Map<String, dynamic> recipe) {
    final explicitId = (recipe['cardThemeId'] ?? '').toString().trim();
    if (explicitId.isNotEmpty && explicitId != 'auto') {
      return resolvePresetById(explicitId);
    }

    final notes = (recipe['tastingNotes'] ?? '').toString().toLowerCase();
    final method = '${recipe['method'] ?? ''} ${recipe['category'] ?? ''} ${recipe['title'] ?? ''}'.toLowerCase();
    final ice = (recipe['iceWeightGrams'] as num?)?.toInt() ?? 0;

    if (ice > 0 ||
        method.contains('japanese') ||
        method.contains('cold brew') ||
        method.contains('iced') ||
        method.contains('freddo')) {
      return glacierTeal;
    }
    if (notes.contains('berry') ||
        notes.contains('strawberry') ||
        notes.contains('wine') ||
        notes.contains('grape') ||
        notes.contains('cherry') ||
        notes.contains('hibiscus') ||
        method.contains('wine')) {
      return berryVelvet;
    }
    if (notes.contains('citrus') ||
        notes.contains('lemon') ||
        notes.contains('orange') ||
        notes.contains('bergamot') ||
        notes.contains('peach') ||
        notes.contains('mango')) {
      return citrusSun;
    }
    if (notes.contains('jasmine') ||
        notes.contains('floral') ||
        notes.contains('lavender') ||
        notes.contains('rose') ||
        notes.contains('tea') ||
        method.contains('geisha') ||
        method.contains('gesha')) {
      return royalIndigo;
    }
    if (notes.contains('matcha') ||
        notes.contains('herb') ||
        notes.contains('mint') ||
        notes.contains('pandan') ||
        notes.contains('green')) {
      return emeraldBotanical;
    }
    if (method.contains('espresso') ||
        method.contains('moka') ||
        notes.contains('dark chocolate') ||
        notes.contains('cocoa')) {
      return espressoNoir;
    }
    return roastGold;
  }
}
