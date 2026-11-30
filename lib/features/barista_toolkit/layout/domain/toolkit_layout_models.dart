import 'package:flutter/foundation.dart';

/// Canonical section identifiers used across the Barista Toolkit.
abstract final class ToolkitSectionIds {
  static const String proBusinessSuite = 'PRO_BUSINESS_SUITE';
  static const String learningBrew = 'LEARNING_BREW';
  static const String ecosystem = 'EKOSISTEM_KOMUNITAS';
  static const String extractionAi = 'LAB_EKSTRAKSI_AI';
  static const String coffeeScience = 'SAINS_KOPI';

  static const List<String> canonicalOrder = [
    proBusinessSuite,
    learningBrew,
    ecosystem,
    extractionAi,
    coffeeScience,
  ];

  static const Map<String, List<String>> canonicalItemsBySection = {
    proBusinessSuite: [
      'PRO_PLAN_HUB',
      'BUSINESS_PLAN_HUB',
    ],
    learningBrew: [
      'GAME_BREW_3D',
      'EBOOK_DRM_LIBRARY',
      'LMS_EBOOK_ACADEMY',
      'BREW_DOCTOR',
    ],
    ecosystem: [
      'MARKETPLACE_KOPI',
      'COFFEE_ROASTERY',
      'BEANS_RADAR',
      'CAFE_RADAR',
      'JURNAL_BREW',
      'SOCIAL_COFFEE',
      'FAVORITE_RECIPES',
      'LIVE_BREW_QR',
    ],
    extractionAi: [
      'SMART_BREW_AI',
      'AI_BEAN_SCANNER',
      'DIAL_IN_ASSISTANT',
      'GRINDER_MATRIX',
      'FOUR_SIX_CALC',
      'TDS_EXTRACTION',
    ],
    coffeeScience: [
      'WATER_CHEMISTRY',
      'BEAN_FRESHNESS',
      'SMART_SCALE',
      'CUPPING_FLAVOR',
    ],
  };

  static final Set<String> allCanonicalItemKeys = {
    for (final list in canonicalItemsBySection.values) ...list,
  };
}

/// Grid presentation modes for Barista Toolkit sections.
enum ToolkitGridDensity {
  comfortable2Col(id: 'grid_2', labelId: '2 Kolom', labelEn: '2 Columns'),
  compact3Col(id: 'grid_3', labelId: '3 Kolom', labelEn: '3 Columns'),
  list1Col(id: 'list_1', labelId: 'Daftar', labelEn: 'List');

  const ToolkitGridDensity({
    required this.id,
    required this.labelId,
    required this.labelEn,
  });

  final String id;
  final String labelId;
  final String labelEn;

  String localizedLabel(bool isEn) => isEn ? labelEn : labelId;

  static ToolkitGridDensity fromId(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    for (final density in ToolkitGridDensity.values) {
      if (density.id == normalized) return density;
    }
    return ToolkitGridDensity.comfortable2Col;
  }
}

/// Curated 1-tap workflow presets for different Barista roles.
enum ToolkitPresetId {
  standard(
    id: 'standard',
    titleId: 'Standar Coffee Labs',
    titleEn: 'Coffee Labs Default',
    descriptionId:
        'Urutan bawaan seimbang: Learning Brew, Ekosistem, Lab Ekstraksi, dan Sains Kopi.',
    descriptionEn:
        'Balanced default order: Learning Brew, Ecosystem, Extraction Lab, and Coffee Science.',
  ),
  dailyBarista(
    id: 'daily_barista',
    titleId: 'Barista Harian',
    titleEn: 'Daily Barista',
    descriptionId:
        'Prioritaskan Smart Brew AI, Asisten Dial-In, Jurnal Brew, dan Live Brew QR di atas.',
    descriptionEn:
        'Prioritizes Smart Brew AI, Dial-In Assistant, Brew Journal, and Live Brew QR.',
  ),
  cafeBusiness(
    id: 'cafe_business',
    titleId: 'Bisnis & Kafe',
    titleEn: 'Cafe & Business',
    descriptionId:
        'Tonjolkan Ekosistem, Live Brew QR, Coffee Roastery, Marketplace, dan Cafe Radar.',
    descriptionEn:
        'Highlights Ecosystem, Live Brew QR, Coffee Roastery, Marketplace, and Cafe Radar.',
  ),
  coffeeScientist(
    id: 'coffee_scientist',
    titleId: 'Sains & Kalibrasi',
    titleEn: 'Science & Calibration',
    descriptionId:
        'Letakkan Lab Ekstraksi & AI serta Sains Kopi teratas untuk kalibrasi presisi.',
    descriptionEn:
        'Places Extraction Lab and Coffee Science first for precision calibration.',
  ),
  learningFocus(
    id: 'learning_focus',
    titleId: 'Fokus Belajar',
    titleEn: 'Learning Focus',
    descriptionId:
        'Fokus pada Game Brew 3D, E-Book DRM, Akademi LMS, dan Brew Doctor.',
    descriptionEn:
        'Focuses on Game Brew 3D, DRM E-Books, LMS Academy, and Brew Doctor.',
  );

  const ToolkitPresetId({
    required this.id,
    required this.titleId,
    required this.titleEn,
    required this.descriptionId,
    required this.descriptionEn,
  });

  final String id;
  final String titleId;
  final String titleEn;
  final String descriptionId;
  final String descriptionEn;

  String localizedTitle(bool isEn) => isEn ? titleEn : titleId;
  String localizedDescription(bool isEn) =>
      isEn ? descriptionEn : descriptionId;

  static ToolkitPresetId? fromId(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    for (final preset in ToolkitPresetId.values) {
      if (preset.id == normalized) return preset;
    }
    return null;
  }
}

/// Layout state for a single Toolkit section.
@immutable
class ToolkitSectionLayout {
  final String sectionId;
  final List<String> itemKeys;
  final bool isVisible;
  final bool isCollapsed;

  const ToolkitSectionLayout({
    required this.sectionId,
    required this.itemKeys,
    this.isVisible = true,
    this.isCollapsed = false,
  });

  ToolkitSectionLayout copyWith({
    String? sectionId,
    List<String>? itemKeys,
    bool? isVisible,
    bool? isCollapsed,
  }) {
    return ToolkitSectionLayout(
      sectionId: sectionId ?? this.sectionId,
      itemKeys: itemKeys ?? this.itemKeys,
      isVisible: isVisible ?? this.isVisible,
      isCollapsed: isCollapsed ?? this.isCollapsed,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'section_id': sectionId,
      'item_keys': itemKeys,
      'is_visible': isVisible,
      'is_collapsed': isCollapsed,
    };
  }

  factory ToolkitSectionLayout.fromJson(Map<String, dynamic> json) {
    final rawKeys = json['item_keys'];
    final parsedKeys = <String>[];
    if (rawKeys is List) {
      for (final item in rawKeys) {
        final key = item?.toString().trim() ?? '';
        if (key.isNotEmpty) parsedKeys.add(key);
      }
    }
    return ToolkitSectionLayout(
      sectionId: json['section_id']?.toString().trim() ?? '',
      itemKeys: List<String>.unmodifiable(parsedKeys),
      isVisible: json['is_visible'] is bool ? json['is_visible'] as bool : true,
      isCollapsed:
          json['is_collapsed'] is bool ? json['is_collapsed'] as bool : false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ToolkitSectionLayout &&
        other.sectionId == sectionId &&
        other.isVisible == isVisible &&
        other.isCollapsed == isCollapsed &&
        listEquals(other.itemKeys, itemKeys);
  }

  @override
  int get hashCode =>
      Object.hash(sectionId, isVisible, isCollapsed, Object.hashAll(itemKeys));
}

/// Complete, schema-versioned layout configuration for `ToolkitScreen`.
@immutable
class ToolkitLayoutConfig {
  static const int currentSchemaVersion = 2;
  static const int maxPinnedItems = 8;

  final int schemaVersion;
  final List<ToolkitSectionLayout> sections;
  final List<String> pinnedItemKeys;
  final Set<String> hiddenItemKeys;
  final ToolkitGridDensity gridDensity;
  final bool showBanner;
  final String? activePresetId;
  final int updatedAtMs;

  const ToolkitLayoutConfig({
    this.schemaVersion = currentSchemaVersion,
    required this.sections,
    this.pinnedItemKeys = const [],
    this.hiddenItemKeys = const {},
    this.gridDensity = ToolkitGridDensity.comfortable2Col,
    this.showBanner = true,
    this.activePresetId,
    this.updatedAtMs = 0,
  });

  factory ToolkitLayoutConfig.defaults({int updatedAtMs = 0}) {
    return ToolkitLayoutConfig(
      schemaVersion: currentSchemaVersion,
      sections: List<ToolkitSectionLayout>.unmodifiable([
        for (final id in ToolkitSectionIds.canonicalOrder)
          ToolkitSectionLayout(
            sectionId: id,
            itemKeys: List<String>.unmodifiable(
              ToolkitSectionIds.canonicalItemsBySection[id] ?? const [],
            ),
            isVisible: true,
            isCollapsed: false,
          ),
      ]),
      pinnedItemKeys: const [],
      hiddenItemKeys: const {},
      gridDensity: ToolkitGridDensity.comfortable2Col,
      showBanner: true,
      activePresetId: ToolkitPresetId.standard.id,
      updatedAtMs: updatedAtMs,
    );
  }

  factory ToolkitLayoutConfig.fromPreset(
    ToolkitPresetId preset, {
    int updatedAtMs = 0,
  }) {
    switch (preset) {
      case ToolkitPresetId.standard:
        return ToolkitLayoutConfig.defaults(updatedAtMs: updatedAtMs);
      case ToolkitPresetId.dailyBarista:
        return ToolkitLayoutConfig(
          schemaVersion: currentSchemaVersion,
          sections: List<ToolkitSectionLayout>.unmodifiable([
            const ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.proBusinessSuite,
              itemKeys: ['PRO_PLAN_HUB', 'BUSINESS_PLAN_HUB'],
            ),
            const ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.extractionAi,
              itemKeys: [
                'SMART_BREW_AI',
                'DIAL_IN_ASSISTANT',
                'GRINDER_MATRIX',
                'FOUR_SIX_CALC',
                'TDS_EXTRACTION',
                'AI_BEAN_SCANNER',
              ],
            ),
            const ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.ecosystem,
              itemKeys: [
                'JURNAL_BREW',
                'LIVE_BREW_QR',
                'FAVORITE_RECIPES',
                'SOCIAL_COFFEE',
                'BEANS_RADAR',
                'CAFE_RADAR',
                'COFFEE_ROASTERY',
                'MARKETPLACE_KOPI',
              ],
            ),
            ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.coffeeScience,
              itemKeys: List<String>.unmodifiable(
                ToolkitSectionIds
                        .canonicalItemsBySection[ToolkitSectionIds.coffeeScience] ??
                    const [],
              ),
            ),
            ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.learningBrew,
              itemKeys: List<String>.unmodifiable(
                ToolkitSectionIds
                        .canonicalItemsBySection[ToolkitSectionIds.learningBrew] ??
                    const [],
              ),
            ),
          ]),
          pinnedItemKeys: const [
            'SMART_BREW_AI',
            'DIAL_IN_ASSISTANT',
            'JURNAL_BREW',
            'LIVE_BREW_QR',
          ],
          hiddenItemKeys: const {},
          gridDensity: ToolkitGridDensity.comfortable2Col,
          showBanner: true,
          activePresetId: preset.id,
          updatedAtMs: updatedAtMs,
        );
      case ToolkitPresetId.cafeBusiness:
        return ToolkitLayoutConfig(
          schemaVersion: currentSchemaVersion,
          sections: List<ToolkitSectionLayout>.unmodifiable([
            const ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.proBusinessSuite,
              itemKeys: ['BUSINESS_PLAN_HUB', 'PRO_PLAN_HUB'],
            ),
            const ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.ecosystem,
              itemKeys: [
                'LIVE_BREW_QR',
                'COFFEE_ROASTERY',
                'MARKETPLACE_KOPI',
                'CAFE_RADAR',
                'BEANS_RADAR',
                'SOCIAL_COFFEE',
                'JURNAL_BREW',
                'FAVORITE_RECIPES',
              ],
            ),
            const ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.extractionAi,
              itemKeys: [
                'SMART_BREW_AI',
                'DIAL_IN_ASSISTANT',
                'TDS_EXTRACTION',
                'GRINDER_MATRIX',
                'FOUR_SIX_CALC',
                'AI_BEAN_SCANNER',
              ],
            ),
            ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.coffeeScience,
              itemKeys: List<String>.unmodifiable(
                ToolkitSectionIds
                        .canonicalItemsBySection[ToolkitSectionIds.coffeeScience] ??
                    const [],
              ),
            ),
            ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.learningBrew,
              itemKeys: List<String>.unmodifiable(
                ToolkitSectionIds
                        .canonicalItemsBySection[ToolkitSectionIds.learningBrew] ??
                    const [],
              ),
            ),
          ]),
          pinnedItemKeys: const [
            'LIVE_BREW_QR',
            'COFFEE_ROASTERY',
            'MARKETPLACE_KOPI',
            'SMART_BREW_AI',
          ],
          hiddenItemKeys: const {},
          gridDensity: ToolkitGridDensity.comfortable2Col,
          showBanner: true,
          activePresetId: preset.id,
          updatedAtMs: updatedAtMs,
        );
      case ToolkitPresetId.coffeeScientist:
        return ToolkitLayoutConfig(
          schemaVersion: currentSchemaVersion,
          sections: List<ToolkitSectionLayout>.unmodifiable([
            const ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.proBusinessSuite,
              itemKeys: ['PRO_PLAN_HUB', 'BUSINESS_PLAN_HUB'],
            ),
            const ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.coffeeScience,
              itemKeys: [
                'WATER_CHEMISTRY',
                'CUPPING_FLAVOR',
                'BEAN_FRESHNESS',
                'SMART_SCALE',
              ],
            ),
            const ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.extractionAi,
              itemKeys: [
                'TDS_EXTRACTION',
                'SMART_BREW_AI',
                'DIAL_IN_ASSISTANT',
                'GRINDER_MATRIX',
                'FOUR_SIX_CALC',
                'AI_BEAN_SCANNER',
              ],
            ),
            ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.learningBrew,
              itemKeys: const [
                'BREW_DOCTOR',
                'EBOOK_DRM_LIBRARY',
                'LMS_EBOOK_ACADEMY',
                'GAME_BREW_3D',
              ],
            ),
            ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.ecosystem,
              itemKeys: List<String>.unmodifiable(
                ToolkitSectionIds
                        .canonicalItemsBySection[ToolkitSectionIds.ecosystem] ??
                    const [],
              ),
            ),
          ]),
          pinnedItemKeys: const [
            'TDS_EXTRACTION',
            'WATER_CHEMISTRY',
            'CUPPING_FLAVOR',
            'BREW_DOCTOR',
          ],
          hiddenItemKeys: const {},
          gridDensity: ToolkitGridDensity.comfortable2Col,
          showBanner: true,
          activePresetId: preset.id,
          updatedAtMs: updatedAtMs,
        );
      case ToolkitPresetId.learningFocus:
        return ToolkitLayoutConfig(
          schemaVersion: currentSchemaVersion,
          sections: List<ToolkitSectionLayout>.unmodifiable([
            const ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.proBusinessSuite,
              itemKeys: ['PRO_PLAN_HUB', 'BUSINESS_PLAN_HUB'],
            ),
            const ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.learningBrew,
              itemKeys: [
                'LMS_EBOOK_ACADEMY',
                'EBOOK_DRM_LIBRARY',
                'GAME_BREW_3D',
                'BREW_DOCTOR',
              ],
            ),
            ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.coffeeScience,
              itemKeys: List<String>.unmodifiable(
                ToolkitSectionIds
                        .canonicalItemsBySection[ToolkitSectionIds.coffeeScience] ??
                    const [],
              ),
            ),
            ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.extractionAi,
              itemKeys: List<String>.unmodifiable(
                ToolkitSectionIds
                        .canonicalItemsBySection[ToolkitSectionIds.extractionAi] ??
                    const [],
              ),
            ),
            ToolkitSectionLayout(
              sectionId: ToolkitSectionIds.ecosystem,
              itemKeys: List<String>.unmodifiable(
                ToolkitSectionIds
                        .canonicalItemsBySection[ToolkitSectionIds.ecosystem] ??
                    const [],
              ),
            ),
          ]),
          pinnedItemKeys: const [
            'LMS_EBOOK_ACADEMY',
            'EBOOK_DRM_LIBRARY',
            'GAME_BREW_3D',
          ],
          hiddenItemKeys: const {},
          gridDensity: ToolkitGridDensity.comfortable2Col,
          showBanner: true,
          activePresetId: preset.id,
          updatedAtMs: updatedAtMs,
        );
    }
  }

  ToolkitLayoutConfig copyWith({
    int? schemaVersion,
    List<ToolkitSectionLayout>? sections,
    List<String>? pinnedItemKeys,
    Set<String>? hiddenItemKeys,
    ToolkitGridDensity? gridDensity,
    bool? showBanner,
    String? activePresetId,
    bool clearActivePresetId = false,
    int? updatedAtMs,
  }) {
    return ToolkitLayoutConfig(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      sections: sections ?? this.sections,
      pinnedItemKeys: pinnedItemKeys ?? this.pinnedItemKeys,
      hiddenItemKeys: hiddenItemKeys ?? this.hiddenItemKeys,
      gridDensity: gridDensity ?? this.gridDensity,
      showBanner: showBanner ?? this.showBanner,
      activePresetId:
          clearActivePresetId ? null : (activePresetId ?? this.activePresetId),
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  bool get isCustomized => !structurallyEquals(ToolkitLayoutConfig.defaults());

  int get visibleSectionCount => sections.where((s) => s.isVisible).length;

  int get visibleToolCount {
    var count = 0;
    for (final s in sections) {
      if (!s.isVisible) continue;
      for (final k in s.itemKeys) {
        if (!hiddenItemKeys.contains(k)) count++;
      }
    }
    return count;
  }

  int get totalToolCount => ToolkitSectionIds.allCanonicalItemKeys.length;

  int get hiddenSectionsCount => sections.where((s) => !s.isVisible).length;

  bool get hasHiddenElements =>
      hiddenItemKeys.isNotEmpty || sections.any((s) => !s.isVisible);

  String? sectionIdOfItem(String featureKey) {
    for (final s in sections) {
      if (s.itemKeys.contains(featureKey)) return s.sectionId;
    }
    return null;
  }

  bool isItemPinned(String featureKey) => pinnedItemKeys.contains(featureKey);

  bool isItemHidden(String featureKey) => hiddenItemKeys.contains(featureKey);

  /// Structural equality ignoring timestamp metadata (`updatedAtMs`) and
  /// `activePresetId` label differences when checking layout equivalence.
  bool structurallyEquals(ToolkitLayoutConfig other) {
    return schemaVersion == other.schemaVersion &&
        gridDensity == other.gridDensity &&
        showBanner == other.showBanner &&
        listEquals(sections, other.sections) &&
        listEquals(pinnedItemKeys, other.pinnedItemKeys) &&
        setEquals(hiddenItemKeys, other.hiddenItemKeys);
  }

  Map<String, dynamic> toJson() {
    return {
      'schema_version': schemaVersion,
      'sections': sections.map((s) => s.toJson()).toList(),
      'pinned_item_keys': pinnedItemKeys,
      'hidden_item_keys': hiddenItemKeys.toList()..sort(),
      'grid_density': gridDensity.id,
      'show_banner': showBanner,
      'active_preset_id': activePresetId,
      'updated_at_ms': updatedAtMs,
    };
  }

  factory ToolkitLayoutConfig.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sections'];
    final parsedSections = <ToolkitSectionLayout>[];
    if (rawSections is List) {
      for (final raw in rawSections) {
        if (raw is Map<String, dynamic>) {
          parsedSections.add(ToolkitSectionLayout.fromJson(raw));
        } else if (raw is Map) {
          parsedSections.add(
            ToolkitSectionLayout.fromJson(Map<String, dynamic>.from(raw)),
          );
        }
      }
    }

    final rawPinned = json['pinned_item_keys'];
    final parsedPinned = <String>[];
    if (rawPinned is List) {
      for (final item in rawPinned) {
        final key = item?.toString().trim() ?? '';
        if (key.isNotEmpty) parsedPinned.add(key);
      }
    }

    final rawHidden = json['hidden_item_keys'];
    final parsedHidden = <String>{};
    if (rawHidden is List) {
      for (final item in rawHidden) {
        final key = item?.toString().trim() ?? '';
        if (key.isNotEmpty) parsedHidden.add(key);
      }
    }

    return ToolkitLayoutConfig(
      schemaVersion: (json['schema_version'] as num?)?.toInt() ??
          currentSchemaVersion,
      sections: List<ToolkitSectionLayout>.unmodifiable(parsedSections),
      pinnedItemKeys: List<String>.unmodifiable(parsedPinned),
      hiddenItemKeys: Set<String>.unmodifiable(parsedHidden),
      gridDensity: ToolkitGridDensity.fromId(json['grid_density']?.toString()),
      showBanner:
          json['show_banner'] is bool ? json['show_banner'] as bool : true,
      activePresetId: json['active_preset_id']?.toString(),
      updatedAtMs: (json['updated_at_ms'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ToolkitLayoutConfig &&
        structurallyEquals(other) &&
        other.activePresetId == activePresetId &&
        other.updatedAtMs == updatedAtMs;
  }

  @override
  int get hashCode => Object.hash(
        schemaVersion,
        Object.hashAll(sections),
        Object.hashAll(pinnedItemKeys),
        Object.hashAll(hiddenItemKeys),
        gridDensity,
        showBanner,
        activePresetId,
        updatedAtMs,
      );
}
