import 'package:flutter/material.dart';

/// Display metadata for a Barista Toolkit section header.
class ToolkitSectionMeta {
  final String sectionId;
  final String title;
  final String subtitle;
  final Widget icon;
  final Color badgeBg;
  final Color borderColor;
  final Widget? Function(int visibleCount, bool isTrial)? trailingBuilder;

  const ToolkitSectionMeta({
    required this.sectionId,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badgeBg,
    required this.borderColor,
    this.trailingBuilder,
  });
}

/// Lightweight visual descriptor for a Barista Toolkit card inside the layout
/// customization studio.
class ToolkitToolMeta {
  final String featureKey;
  final String title;
  final String subtitle;
  final String iconType;
  final IconData? fallbackIcon;
  final Color primaryColor;
  final Color secondaryColor;
  final List<Color> gradientColors;

  const ToolkitToolMeta({
    required this.featureKey,
    required this.title,
    required this.subtitle,
    required this.iconType,
    this.fallbackIcon,
    required this.primaryColor,
    required this.secondaryColor,
    required this.gradientColors,
  });
}

/// Bundled catalog metadata passed from [ToolkitScreen] to the Layout Studio.
class ToolkitCatalogSnapshot {
  final Map<String, ToolkitSectionMeta> sectionsById;
  final Map<String, ToolkitToolMeta> toolsByKey;
  final bool isEn;

  const ToolkitCatalogSnapshot({
    required this.sectionsById,
    required this.toolsByKey,
    required this.isEn,
  });

  Map<String, String> get titleByKey => {
        for (final entry in toolsByKey.entries) entry.key: entry.value.title,
      };
}
