import 'dart:math' as math;

import 'package:flutter/material.dart';

class ProfileThemePresetOption {
  final String id;
  final String label;
  final List<Color> gradientColors;
  final bool businessOnly;

  const ProfileThemePresetOption({
    required this.id,
    required this.label,
    required this.gradientColors,
    this.businessOnly = false,
  });
}

const List<ProfileThemePresetOption> kProfileThemePresets = [
  ProfileThemePresetOption(
    id: 'STANDARD_CREAM',
    label: 'Warm Alabaster',
    gradientColors: [Color(0xFFF9F5EE), Color(0xFFEDE2D3)],
  ),
  ProfileThemePresetOption(
    id: 'SAPPHIRE_CLASSIC',
    label: 'Sapphire Pro',
    gradientColors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
  ),
  ProfileThemePresetOption(
    id: 'ESPRESSO_NOIR',
    label: 'Espresso Noir',
    gradientColors: [Color(0xFF1F1612), Color(0xFF4A2E1B)],
  ),
  ProfileThemePresetOption(
    id: 'MATCHA_CREAM',
    label: 'Sage Botanical',
    gradientColors: [Color(0xFF065F46), Color(0xFF34D399)],
  ),
  ProfileThemePresetOption(
    id: 'TERRACOTTA_ROAST',
    label: 'Terracotta Roast',
    gradientColors: [Color(0xFF9A3412), Color(0xFFEA580C)],
  ),
  ProfileThemePresetOption(
    id: 'GOLD_OBSIDIAN_BRAND',
    label: 'Gold Obsidian',
    gradientColors: [Color(0xFF1C1917), Color(0xFFD97706)],
    businessOnly: true,
  ),
  ProfileThemePresetOption(
    id: 'ROYAL_ROASTERY_EMERALD',
    label: 'Royal Roastery',
    gradientColors: [Color(0xFF064E3B), Color(0xFF059669)],
    businessOnly: true,
  ),
  ProfileThemePresetOption(
    id: 'CUSTOM_PHOTO_BANNER',
    label: 'Foto Banner HD',
    gradientColors: [Color(0xFF3F2E21), Color(0xFF6B4226)],
  ),
];

const List<String> kPresetBaristaTitles = [
  'Barista Profesional',
  'Hanya Tukang Kopi',
  'Home Brewer Enthusiast',
  'Manual Brew Nerd',
  'Sensory & Cupping Geek',
  'Espresso Dial-In Hunter',
  'Coffee Roaster',
  'Slow Bar Artisan',
  'Penikmat V60 Garis Keras',
  'Latte Art Artist',
];

const List<({String key, String glyph})> kTitleIcons = [
  (key: 'sparkles', glyph: '✦'),
  (key: 'coffee', glyph: '☕'),
  (key: 'drop', glyph: '💧'),
  (key: 'fire', glyph: '🔥'),
  (key: 'lab', glyph: '🧪'),
  (key: 'trophy', glyph: '🏆'),
  (key: 'art', glyph: '🎨'),
  (key: 'bean', glyph: '🫘'),
];

String resolveTitleIconGlyph(String keyOrGlyph) {
  for (final item in kTitleIcons) {
    if (item.key == keyOrGlyph || item.glyph == keyOrGlyph) return item.glyph;
  }
  return '✦';
}

class ProIdentitySettings {
  final String displayTier;
  final String verifiedKind;
  final String verifiedColorHex;
  final String avatarFrameKind;
  final String? customBaristaTitle;
  final String customTitleIcon;
  final String? customTitleColorHex;
  final String profileTheme;
  final String? avatarUrl;
  final String? avatarPublicId;
  final String? avatarBlurHash;
  final String? bannerUrl;
  final String? bannerPublicId;
  final String? bannerBlurHash;
  final String bio;
  final String instagramHandle;
  final String tiktokHandle;
  final String youtubeHandle;
  final List<String> showcaseGear;
  final bool showGearOnProfile;
  final int creatorTotalWorldRecipes;
  final int creatorTotalRecipeBrews;

  const ProIdentitySettings({
    this.displayTier = 'Pro',
    this.verifiedKind = 'PRO_SAPPHIRE_BLUE',
    this.verifiedColorHex = '#2563EB',
    this.avatarFrameKind = 'CIRCLE_PRO_RING',
    this.customBaristaTitle = 'Barista Profesional',
    this.customTitleIcon = 'sparkles',
    this.customTitleColorHex,
    this.profileTheme = 'SAPPHIRE_CLASSIC',
    this.avatarUrl,
    this.avatarPublicId,
    this.avatarBlurHash,
    this.bannerUrl,
    this.bannerPublicId,
    this.bannerBlurHash,
    this.bio = '',
    this.instagramHandle = '',
    this.tiktokHandle = '',
    this.youtubeHandle = '',
    this.showcaseGear = const ['Comandante C40 MK4', 'Hario V60 Ceramic', 'Timemore Black Mirror'],
    this.showGearOnProfile = true,
    this.creatorTotalWorldRecipes = 0,
    this.creatorTotalRecipeBrews = 0,
  });

  ProIdentitySettings copyWith({
    String? displayTier,
    String? verifiedKind,
    String? verifiedColorHex,
    String? avatarFrameKind,
    String? customBaristaTitle,
    String? customTitleIcon,
    String? customTitleColorHex,
    String? profileTheme,
    String? avatarUrl,
    String? avatarPublicId,
    String? avatarBlurHash,
    String? bannerUrl,
    String? bannerPublicId,
    String? bannerBlurHash,
    String? bio,
    String? instagramHandle,
    String? tiktokHandle,
    String? youtubeHandle,
    List<String>? showcaseGear,
    bool? showGearOnProfile,
    int? creatorTotalWorldRecipes,
    int? creatorTotalRecipeBrews,
  }) {
    return ProIdentitySettings(
      displayTier: displayTier ?? this.displayTier,
      verifiedKind: verifiedKind ?? this.verifiedKind,
      verifiedColorHex: verifiedColorHex ?? this.verifiedColorHex,
      avatarFrameKind: avatarFrameKind ?? this.avatarFrameKind,
      customBaristaTitle: customBaristaTitle ?? this.customBaristaTitle,
      customTitleIcon: customTitleIcon ?? this.customTitleIcon,
      customTitleColorHex: customTitleColorHex ?? this.customTitleColorHex,
      profileTheme: profileTheme ?? this.profileTheme,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatarPublicId: avatarPublicId ?? this.avatarPublicId,
      avatarBlurHash: avatarBlurHash ?? this.avatarBlurHash,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      bannerPublicId: bannerPublicId ?? this.bannerPublicId,
      bannerBlurHash: bannerBlurHash ?? this.bannerBlurHash,
      bio: bio ?? this.bio,
      instagramHandle: instagramHandle ?? this.instagramHandle,
      tiktokHandle: tiktokHandle ?? this.tiktokHandle,
      youtubeHandle: youtubeHandle ?? this.youtubeHandle,
      showcaseGear: showcaseGear ?? this.showcaseGear,
      showGearOnProfile: showGearOnProfile ?? this.showGearOnProfile,
      creatorTotalWorldRecipes:
          creatorTotalWorldRecipes ?? this.creatorTotalWorldRecipes,
      creatorTotalRecipeBrews:
          creatorTotalRecipeBrews ?? this.creatorTotalRecipeBrews,
    );
  }

  factory ProIdentitySettings.fromJson(Map<String, dynamic> j) {
    final links = (j['social_links_json'] as Map?)?.cast<String, dynamic>() ?? const {};
    final gear = (j['showcase_gear_json'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.trim().isNotEmpty)
            .toList() ??
        const [];
    return ProIdentitySettings(
      displayTier: (j['display_tier'] ?? 'Pro').toString(),
      verifiedKind: (j['verified_kind'] ?? 'PRO_SAPPHIRE_BLUE').toString(),
      verifiedColorHex: (j['verified_color_hex'] ?? '#2563EB').toString(),
      avatarFrameKind: (j['avatar_frame_kind'] ?? 'CIRCLE_PRO_RING').toString(),
      customBaristaTitle: j['custom_barista_title']?.toString(),
      customTitleIcon: (j['custom_title_icon'] ?? 'sparkles').toString(),
      customTitleColorHex: j['custom_title_color_hex']?.toString(),
      profileTheme: (j['profile_theme'] ?? 'SAPPHIRE_CLASSIC').toString(),
      avatarUrl: j['avatar_url']?.toString(),
      bannerUrl: j['banner_url']?.toString(),
      bio: (j['bio'] ?? '').toString(),
      instagramHandle: (links['instagram'] ?? '').toString(),
      tiktokHandle: (links['tiktok'] ?? '').toString(),
      youtubeHandle: (links['youtube'] ?? '').toString(),
      showcaseGear: gear,
      showGearOnProfile: j['show_gear_on_profile'] != false,
      creatorTotalWorldRecipes:
          ((j['creator_total_world_recipes'] as num?) ?? 0).toInt(),
      creatorTotalRecipeBrews:
          ((j['creator_total_recipe_brews'] as num?) ?? 0).toInt(),
    );
  }

  Map<String, dynamic> toUpsertJson() => {
        'custom_barista_title': customBaristaTitle,
        'custom_title_icon': customTitleIcon,
        'custom_title_color_hex': customTitleColorHex,
        'profile_theme': profileTheme,
        'bio': bio,
        if (avatarUrl != null && avatarUrl!.isNotEmpty) 'avatar_url': avatarUrl,
        if (avatarPublicId != null)
          'avatar_cloudinary_public_id': avatarPublicId,
        if (avatarBlurHash != null) 'avatar_blurhash': avatarBlurHash,
        if (bannerUrl != null && bannerUrl!.isNotEmpty) 'banner_url': bannerUrl,
        if (bannerPublicId != null)
          'banner_cloudinary_public_id': bannerPublicId,
        if (bannerBlurHash != null) 'banner_blurhash': bannerBlurHash,
        'social_links_json': {
          'instagram': instagramHandle.trim(),
          'tiktok': tiktokHandle.trim(),
          'youtube': youtubeHandle.trim(),
        },
        'showcase_gear_json': showcaseGear,
        'show_gear_on_profile': showGearOnProfile,
      };
}

class GrinderCatalogItem {
  final String grinderCode;
  final String brandName;
  final String modelName;
  final String burrType;
  final double micronsPerClick;
  final double zeroBurrOffsetMicrons;
  final double minClicks;
  final double maxClicks;
  final double clickStep;
  final String displayUnit;

  const GrinderCatalogItem({
    required this.grinderCode,
    required this.brandName,
    required this.modelName,
    required this.burrType,
    required this.micronsPerClick,
    this.zeroBurrOffsetMicrons = 0.0,
    this.minClicks = 5.0,
    this.maxClicks = 60.0,
    this.clickStep = 1.0,
    this.displayUnit = 'Clicks',
  });

  String get fullName => '$brandName $modelName';

  factory GrinderCatalogItem.fromJson(Map<String, dynamic> j) {
    return GrinderCatalogItem(
      grinderCode: (j['grinder_code'] ?? '').toString(),
      brandName: (j['brand_name'] ?? '').toString(),
      modelName: (j['model_name'] ?? '').toString(),
      burrType: (j['burr_type'] ?? 'Conical Steel').toString(),
      micronsPerClick: ((j['microns_per_click'] as num?) ?? 30.0).toDouble(),
      zeroBurrOffsetMicrons:
          ((j['zero_burr_offset_microns'] as num?) ?? 0.0).toDouble(),
      minClicks: ((j['min_clicks'] as num?) ?? 5.0).toDouble(),
      maxClicks: ((j['max_clicks'] as num?) ?? 60.0).toDouble(),
      clickStep: ((j['click_step'] as num?) ?? 1.0).toDouble(),
      displayUnit: (j['display_unit'] ?? 'Clicks').toString(),
    );
  }
}

const List<GrinderCatalogItem> kBundledGrinderCatalog = [
  GrinderCatalogItem(
    grinderCode: 'COMANDANTE_C40_STD',
    brandName: 'Comandante',
    modelName: 'C40 MK4 (Standard)',
    burrType: 'Nitro Blade Conical',
    micronsPerClick: 30.0,
    minClicks: 8,
    maxClicks: 45,
  ),
  GrinderCatalogItem(
    grinderCode: 'COMANDANTE_C40_REDCLIX',
    brandName: 'Comandante',
    modelName: 'C40 MK4 (Red Clix)',
    burrType: 'Nitro Blade Conical',
    micronsPerClick: 15.0,
    minClicks: 16,
    maxClicks: 90,
  ),
  GrinderCatalogItem(
    grinderCode: 'TIMEMORE_C2_C3',
    brandName: 'Timemore',
    modelName: 'Chestnut C2 / C3',
    burrType: 'S2C 660 Conical',
    micronsPerClick: 42.0,
    zeroBurrOffsetMicrons: 40.0,
    minClicks: 8,
    maxClicks: 32,
  ),
  GrinderCatalogItem(
    grinderCode: 'TIMEMORE_SCULPTOR_078',
    brandName: 'Timemore',
    modelName: 'Sculptor 078',
    burrType: '78mm Turbo Flat',
    micronsPerClick: 55.0,
    zeroBurrOffsetMicrons: 90.0,
    minClicks: 1,
    maxClicks: 16,
    clickStep: 0.5,
    displayUnit: 'Dial',
  ),
  GrinderCatalogItem(
    grinderCode: '1ZPRESSO_K_ULTRA',
    brandName: '1Zpresso',
    modelName: 'K-Ultra / K-Max',
    burrType: '48mm Heptagonal',
    micronsPerClick: 20.0,
    zeroBurrOffsetMicrons: 30.0,
    minClicks: 20,
    maxClicks: 95,
  ),
  GrinderCatalogItem(
    grinderCode: '1ZPRESSO_ZP6_SPECIAL',
    brandName: '1Zpresso',
    modelName: 'ZP6 Special',
    burrType: '48mm Clarity Burr',
    micronsPerClick: 22.0,
    zeroBurrOffsetMicrons: 60.0,
    minClicks: 15,
    maxClicks: 70,
  ),
  GrinderCatalogItem(
    grinderCode: '1ZPRESSO_JX_PRO',
    brandName: '1Zpresso',
    modelName: 'JX-Pro / J-Ultra',
    burrType: '48mm Conical',
    micronsPerClick: 12.5,
    zeroBurrOffsetMicrons: 40.0,
    minClicks: 20,
    maxClicks: 120,
  ),
  GrinderCatalogItem(
    grinderCode: 'KINGRINDER_K6',
    brandName: 'KINGrinder',
    modelName: 'K6 External',
    burrType: '48mm Heptagonal',
    micronsPerClick: 16.0,
    zeroBurrOffsetMicrons: 20.0,
    minClicks: 25,
    maxClicks: 130,
  ),
  GrinderCatalogItem(
    grinderCode: 'FELLOW_ODE_GEN2',
    brandName: 'Fellow',
    modelName: 'Ode Brew Grinder G2',
    burrType: '64mm SSP/Gen2 Flat',
    micronsPerClick: 60.0,
    zeroBurrOffsetMicrons: 220.0,
    minClicks: 1,
    maxClicks: 11,
    clickStep: 0.3,
    displayUnit: 'Dial',
  ),
  GrinderCatalogItem(
    grinderCode: 'DF64_GEN2',
    brandName: 'Turin/DF',
    modelName: 'DF64 Gen 2',
    burrType: '64mm Flat DLC',
    micronsPerClick: 14.0,
    zeroBurrOffsetMicrons: 50.0,
    minClicks: 10,
    maxClicks: 90,
    displayUnit: 'Dial',
  ),
  GrinderCatalogItem(
    grinderCode: 'BARATZA_ENCORE',
    brandName: 'Baratza',
    modelName: 'Encore / ESP',
    burrType: '40mm M2 Conical',
    micronsPerClick: 35.0,
    zeroBurrOffsetMicrons: 150.0,
    minClicks: 4,
    maxClicks: 40,
    displayUnit: 'Setting',
  ),
  GrinderCatalogItem(
    grinderCode: 'LATINA_SUMBA_N600',
    brandName: 'Latina',
    modelName: 'N600 / Sumba Electric',
    burrType: '60mm Flat Steel',
    micronsPerClick: 95.0,
    zeroBurrOffsetMicrons: 120.0,
    minClicks: 1,
    maxClicks: 8,
    clickStep: 0.5,
    displayUnit: 'Dial',
  ),
];

class ProBaristaLabSettings {
  final String activeGrinderCode;
  final String? customGrinderName;
  final double? customMicronsPerClick;
  final double userZeroClickOffset;
  final bool autoScaleWorldRecipes;
  final double preferredCoffeeDoseG;
  final double preferredBrewRatio;
  final String flavorBiasMode;
  final String waterProfilePreset;
  final int customWaterGhPpm;
  final int customWaterKhPpm;
  final bool ttsVoiceEnabled;
  final String ttsLanguageMode;
  final int ttsPreAlertLeadSec;
  final double ttsSpeechRate;
  final double ttsVoicePitch;
  final String ambientBrewSoundscape;

  const ProBaristaLabSettings({
    this.activeGrinderCode = 'COMANDANTE_C40_STD',
    this.customGrinderName,
    this.customMicronsPerClick,
    this.userZeroClickOffset = 0.0,
    this.autoScaleWorldRecipes = true,
    this.preferredCoffeeDoseG = 15.0,
    this.preferredBrewRatio = 15.0,
    this.flavorBiasMode = 'BALANCED',
    this.waterProfilePreset = 'SCA_BALANCED',
    this.customWaterGhPpm = 70,
    this.customWaterKhPpm = 35,
    this.ttsVoiceEnabled = true,
    this.ttsLanguageMode = 'id-ID',
    this.ttsPreAlertLeadSec = 5,
    this.ttsSpeechRate = 1.0,
    this.ttsVoicePitch = 1.0,
    this.ambientBrewSoundscape = 'NONE',
  });

  ProBaristaLabSettings copyWith({
    String? activeGrinderCode,
    String? customGrinderName,
    double? customMicronsPerClick,
    double? userZeroClickOffset,
    bool? autoScaleWorldRecipes,
    double? preferredCoffeeDoseG,
    double? preferredBrewRatio,
    String? flavorBiasMode,
    String? waterProfilePreset,
    int? customWaterGhPpm,
    int? customWaterKhPpm,
    bool? ttsVoiceEnabled,
    String? ttsLanguageMode,
    int? ttsPreAlertLeadSec,
    double? ttsSpeechRate,
    double? ttsVoicePitch,
    String? ambientBrewSoundscape,
  }) {
    return ProBaristaLabSettings(
      activeGrinderCode: activeGrinderCode ?? this.activeGrinderCode,
      customGrinderName: customGrinderName ?? this.customGrinderName,
      customMicronsPerClick:
          customMicronsPerClick ?? this.customMicronsPerClick,
      userZeroClickOffset: userZeroClickOffset ?? this.userZeroClickOffset,
      autoScaleWorldRecipes:
          autoScaleWorldRecipes ?? this.autoScaleWorldRecipes,
      preferredCoffeeDoseG: preferredCoffeeDoseG ?? this.preferredCoffeeDoseG,
      preferredBrewRatio: preferredBrewRatio ?? this.preferredBrewRatio,
      flavorBiasMode: flavorBiasMode ?? this.flavorBiasMode,
      waterProfilePreset: waterProfilePreset ?? this.waterProfilePreset,
      customWaterGhPpm: customWaterGhPpm ?? this.customWaterGhPpm,
      customWaterKhPpm: customWaterKhPpm ?? this.customWaterKhPpm,
      ttsVoiceEnabled: ttsVoiceEnabled ?? this.ttsVoiceEnabled,
      ttsLanguageMode: ttsLanguageMode ?? this.ttsLanguageMode,
      ttsPreAlertLeadSec: ttsPreAlertLeadSec ?? this.ttsPreAlertLeadSec,
      ttsSpeechRate: ttsSpeechRate ?? this.ttsSpeechRate,
      ttsVoicePitch: ttsVoicePitch ?? this.ttsVoicePitch,
      ambientBrewSoundscape:
          ambientBrewSoundscape ?? this.ambientBrewSoundscape,
    );
  }

  factory ProBaristaLabSettings.fromJson(Map<String, dynamic> j) {
    return ProBaristaLabSettings(
      activeGrinderCode:
          (j['active_grinder_code'] ?? 'COMANDANTE_C40_STD').toString(),
      customGrinderName: j['custom_grinder_name']?.toString(),
      customMicronsPerClick: (j['custom_microns_per_click'] as num?)?.toDouble(),
      userZeroClickOffset:
          ((j['user_zero_click_offset'] as num?) ?? 0.0).toDouble(),
      autoScaleWorldRecipes: j['auto_scale_world_recipes'] != false,
      preferredCoffeeDoseG:
          ((j['preferred_coffee_dose_g'] as num?) ?? 15.0).toDouble(),
      preferredBrewRatio:
          ((j['preferred_brew_ratio'] as num?) ?? 15.0).toDouble(),
      flavorBiasMode: (j['flavor_bias_mode'] ?? 'BALANCED').toString(),
      waterProfilePreset: (j['water_profile_preset'] ?? 'SCA_BALANCED').toString(),
      customWaterGhPpm: ((j['custom_water_gh_ppm'] as num?) ?? 70).toInt(),
      customWaterKhPpm: ((j['custom_water_kh_ppm'] as num?) ?? 35).toInt(),
      ttsVoiceEnabled: j['tts_voice_enabled'] != false,
      ttsLanguageMode: (j['tts_language_mode'] ?? 'id-ID').toString(),
      ttsPreAlertLeadSec: ((j['tts_pre_alert_lead_sec'] as num?) ?? 5).toInt(),
      ttsSpeechRate: ((j['tts_speech_rate'] as num?) ?? 1.0).toDouble(),
      ttsVoicePitch: ((j['tts_voice_pitch'] as num?) ?? 1.0).toDouble(),
      ambientBrewSoundscape:
          (j['ambient_brew_soundscape'] ?? 'NONE').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'active_grinder_code': activeGrinderCode,
        'custom_grinder_name': customGrinderName,
        'custom_microns_per_click': customMicronsPerClick,
        'user_zero_click_offset': userZeroClickOffset,
        'auto_scale_world_recipes': autoScaleWorldRecipes,
        'preferred_coffee_dose_g': preferredCoffeeDoseG,
        'preferred_brew_ratio': preferredBrewRatio,
        'flavor_bias_mode': flavorBiasMode,
        'water_profile_preset': waterProfilePreset,
        'custom_water_gh_ppm': customWaterGhPpm,
        'custom_water_kh_ppm': customWaterKhPpm,
        'tts_voice_enabled': ttsVoiceEnabled,
        'tts_language_mode': ttsLanguageMode,
        'tts_pre_alert_lead_sec': ttsPreAlertLeadSec,
        'tts_speech_rate': ttsSpeechRate,
        'tts_voice_pitch': ttsVoicePitch,
        'ambient_brew_soundscape': ambientBrewSoundscape,
      };
}

class TranslatedGrindResult {
  final String grinderLabel;
  final int targetMicrons;
  final double settingValue;
  final String displayUnit;
  final String formattedPill;

  const TranslatedGrindResult({
    required this.grinderLabel,
    required this.targetMicrons,
    required this.settingValue,
    required this.displayUnit,
    required this.formattedPill,
  });
}

class ScaledRecipePreview {
  final double origDoseG;
  final double targetDoseG;
  final double lambdaFactor;
  final double scaledWaterMl;
  final int scaledTempC;
  final int scaledGrindMicrons;
  final int scaledDurationSec;
  final TranslatedGrindResult translatedGrind;

  const ScaledRecipePreview({
    required this.origDoseG,
    required this.targetDoseG,
    required this.lambdaFactor,
    required this.scaledWaterMl,
    required this.scaledTempC,
    required this.scaledGrindMicrons,
    required this.scaledDurationSec,
    required this.translatedGrind,
  });
}

class ProLabMath {
  ProLabMath._();

  static GrinderCatalogItem resolveGrinder(
    ProBaristaLabSettings settings,
    List<GrinderCatalogItem> catalog,
  ) {
    if (settings.activeGrinderCode == 'CUSTOM_GRINDER' &&
        (settings.customGrinderName ?? '').trim().isNotEmpty &&
        (settings.customMicronsPerClick ?? 0) >= 5.0) {
      return GrinderCatalogItem(
        grinderCode: 'CUSTOM_GRINDER',
        brandName: 'Custom',
        modelName: settings.customGrinderName!.trim(),
        burrType: 'Kalibrasi Pribadi',
        micronsPerClick: settings.customMicronsPerClick!,
        minClicks: 1,
        maxClicks: 150,
      );
    }
    return catalog.firstWhere(
      (g) => g.grinderCode == settings.activeGrinderCode,
      orElse: () => kBundledGrinderCatalog.first,
    );
  }

  static TranslatedGrindResult translateMicrons({
    required int targetMicrons,
    required GrinderCatalogItem grinder,
    double userZeroOffset = 0.0,
  }) {
    final k = math.max(5.0, grinder.micronsPerClick);
    final raw =
        (targetMicrons - grinder.zeroBurrOffsetMicrons) / k + userZeroOffset;
    final safeStep = grinder.clickStep <= 0.05 ? 1.0 : grinder.clickStep;
    final stepped = ((raw / safeStep).round() * safeStep)
        .clamp(grinder.minClicks, grinder.maxClicks)
        .toDouble();
    final valLabel = (safeStep - 1.0).abs() < 0.01
        ? stepped.round().toString()
        : stepped.toStringAsFixed(1);
    final pill = '${grinder.fullName}: $valLabel ${grinder.displayUnit}';
    return TranslatedGrindResult(
      grinderLabel: grinder.fullName,
      targetMicrons: targetMicrons,
      settingValue: stepped,
      displayUnit: grinder.displayUnit,
      formattedPill: pill,
    );
  }

  static ScaledRecipePreview scaleRecipeWithDarcy({
    required double origDoseG,
    required double origWaterMl,
    required int origTempC,
    required int origGrindMicrons,
    required int origDurationSec,
    required ProBaristaLabSettings settings,
    required GrinderCatalogItem grinder,
  }) {
    final safeOrig = math.max(5.0, origDoseG);
    final target = settings.preferredCoffeeDoseG.clamp(8.0, 60.0);
    final lambda = target / safeOrig;
    final scaledWater = (origWaterMl * lambda).roundToDouble();
    final scaledMicrons = (origGrindMicrons * math.pow(lambda, 0.22))
        .round()
        .clamp(150, 1800);
    final scaledDur = (origDurationSec * math.pow(lambda, 0.35))
        .round()
        .clamp(15, 86400);
    final tempDelta = switch (settings.flavorBiasMode) {
      'EXTRA_SWEET' || 'HEAVY_BODY' => -1,
      'BRIGHT_CLARITY' => 1,
      _ => 0,
    };
    final translated = translateMicrons(
      targetMicrons: scaledMicrons,
      grinder: grinder,
      userZeroOffset: settings.userZeroClickOffset,
    );
    return ScaledRecipePreview(
      origDoseG: safeOrig,
      targetDoseG: target,
      lambdaFactor: lambda,
      scaledWaterMl: scaledWater,
      scaledTempC: (origTempC + tempDelta).clamp(4, 100),
      scaledGrindMicrons: scaledMicrons,
      scaledDurationSec: scaledDur,
      translatedGrind: translated,
    );
  }
}
