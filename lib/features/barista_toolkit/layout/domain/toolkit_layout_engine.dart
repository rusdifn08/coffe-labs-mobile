import 'dart:convert';

import 'toolkit_layout_models.dart';

/// Result wrapper returned by pure layout transformations.
class ToolkitLayoutMutationResult {
  final ToolkitLayoutConfig config;
  final bool changed;
  final String? notice;

  const ToolkitLayoutMutationResult({
    required this.config,
    required this.changed,
    this.notice,
  });
}

/// Pure, deterministic layout manipulation & self-healing reconciliation engine
/// for the Barista Toolkit.
class ToolkitLayoutEngine {
  ToolkitLayoutEngine._();

  static int normalizeReorderTarget(int oldIndex, int flutterNewIndex) {
    return flutterNewIndex > oldIndex ? flutterNewIndex - 1 : flutterNewIndex;
  }

  /// Self-heals any loaded/imported configuration against the canonical toolkit
  /// schema:
  /// 1. Removes duplicate or obsolete `sectionId` / `featureKey` entries.
  /// 2. Preserves custom section order, cross-section item placement, pins,
  ///    collapse states, and visibility flags.
  /// 3. Automatically injects newly released sections or feature keys into
  ///    their canonical home sections so app updates never hide new features.
  /// 4. Guarantees at least 1 visible section and 1 visible tool overall.
  static ToolkitLayoutConfig reconcile(
    ToolkitLayoutConfig raw, {
    ToolkitLayoutConfig? canonical,
  }) {
    final baseline = canonical ?? ToolkitLayoutConfig.defaults();

    final canonicalSectionIds = <String>[
      for (final s in baseline.sections) s.sectionId,
    ];
    final canonicalSectionSet = canonicalSectionIds.toSet();
    final canonicalKeyToHomeSection = <String, String>{};
    final canonicalItemsBySection = <String, List<String>>{};

    for (final s in baseline.sections) {
      canonicalItemsBySection[s.sectionId] = s.itemKeys;
      for (final key in s.itemKeys) {
        canonicalKeyToHomeSection[key] = s.sectionId;
      }
    }

    final seenSections = <String>{};
    final placedKeys = <String>{};
    final workingSections = <ToolkitSectionLayout>[];

    for (final s in raw.sections) {
      if (!canonicalSectionSet.contains(s.sectionId)) continue;
      if (!seenSections.add(s.sectionId)) continue;

      final uniqueItems = <String>[];
      for (final key in s.itemKeys) {
        if (!canonicalKeyToHomeSection.containsKey(key)) continue;
        if (placedKeys.add(key)) {
          uniqueItems.add(key);
        }
      }
      workingSections.add(s.copyWith(itemKeys: uniqueItems));
    }

    // Append any canonical sections missing from raw layout.
    for (final s in baseline.sections) {
      if (seenSections.add(s.sectionId)) {
        final items = <String>[];
        for (final key in s.itemKeys) {
          if (placedKeys.add(key)) {
            items.add(key);
          }
        }
        workingSections.add(s.copyWith(itemKeys: items));
      }
    }

    // Re-inject any missing canonical feature keys into their canonical home.
    for (final entry in canonicalKeyToHomeSection.entries) {
      final key = entry.key;
      final homeSectionId = entry.value;
      if (!placedKeys.contains(key)) {
        final idx =
            workingSections.indexWhere((s) => s.sectionId == homeSectionId);
        if (idx >= 0) {
          final target = workingSections[idx];
          workingSections[idx] = target.copyWith(
            itemKeys: [...target.itemKeys, key],
          );
          placedKeys.add(key);
        }
      }
    }

    // Clean hidden items (valid canonical keys only).
    final cleanHidden = <String>{
      for (final k in raw.hiddenItemKeys)
        if (canonicalKeyToHomeSection.containsKey(k)) k,
    };

    // Clean pinned items (valid, unique, not hidden, max cap).
    final cleanPinned = <String>[];
    final seenPinned = <String>{};
    for (final k in raw.pinnedItemKeys) {
      if (!canonicalKeyToHomeSection.containsKey(k)) continue;
      if (cleanHidden.contains(k)) continue;
      if (seenPinned.add(k)) {
        cleanPinned.add(k);
        if (cleanPinned.length >= ToolkitLayoutConfig.maxPinnedItems) break;
      }
    }

    // Safety Invariant 1: at least one section must be visible.
    if (!workingSections.any((s) => s.isVisible) &&
        workingSections.isNotEmpty) {
      workingSections[0] = workingSections[0].copyWith(isVisible: true);
    }

    // Safety Invariant 2: visible sections combined must expose >= 1 visible tool.
    var visibleToolsCount = 0;
    for (final s in workingSections) {
      if (!s.isVisible) continue;
      for (final k in s.itemKeys) {
        if (!cleanHidden.contains(k)) visibleToolsCount++;
      }
    }
    if (visibleToolsCount == 0) {
      for (final s in workingSections) {
        if (s.isVisible) {
          cleanHidden.removeAll(s.itemKeys);
        }
      }
      // If all items happen to be in hidden sections while visible section was emptied:
      final stillVisibleCount = workingSections
          .where((s) => s.isVisible)
          .expand((s) => s.itemKeys)
          .where((k) => !cleanHidden.contains(k))
          .length;
      if (stillVisibleCount == 0) {
        for (var i = 0; i < workingSections.length; i++) {
          if (workingSections[i].itemKeys.isNotEmpty) {
            workingSections[i] = workingSections[i].copyWith(isVisible: true);
            cleanHidden.removeAll(workingSections[i].itemKeys);
            break;
          }
        }
      }
    }

    final finalizedSections = List<ToolkitSectionLayout>.unmodifiable([
      for (final s in workingSections)
        s.copyWith(itemKeys: List<String>.unmodifiable(s.itemKeys)),
    ]);

    return ToolkitLayoutConfig(
      schemaVersion: ToolkitLayoutConfig.currentSchemaVersion,
      sections: finalizedSections,
      pinnedItemKeys: List<String>.unmodifiable(cleanPinned),
      hiddenItemKeys: Set<String>.unmodifiable(cleanHidden),
      gridDensity: raw.gridDensity,
      showBanner: raw.showBanner,
      activePresetId: raw.activePresetId,
      updatedAtMs: raw.updatedAtMs,
    );
  }

  static int _nowMs([int? nowMs]) =>
      nowMs ?? DateTime.now().millisecondsSinceEpoch;

  static ToolkitLayoutMutationResult _unchanged(
    ToolkitLayoutConfig config, {
    String? notice,
  }) {
    return ToolkitLayoutMutationResult(
      config: config,
      changed: false,
      notice: notice,
    );
  }

  static ToolkitLayoutMutationResult _updated(
    ToolkitLayoutConfig previous,
    ToolkitLayoutConfig nextRaw, {
    String? presetId = 'custom',
    String? notice,
    int? nowMs,
  }) {
    final reconciled = reconcile(
      nextRaw.copyWith(
        activePresetId: presetId,
        clearActivePresetId: presetId == null,
        updatedAtMs: _nowMs(nowMs),
      ),
    );
    if (reconciled.structurallyEquals(previous)) {
      return _unchanged(previous, notice: notice);
    }
    return ToolkitLayoutMutationResult(
      config: reconciled,
      changed: true,
      notice: notice,
    );
  }

  static ToolkitLayoutMutationResult reorderSections(
    ToolkitLayoutConfig config,
    int oldIndex,
    int targetIndex, {
    int? nowMs,
  }) {
    if (oldIndex < 0 ||
        oldIndex >= config.sections.length ||
        targetIndex < 0 ||
        targetIndex >= config.sections.length ||
        oldIndex == targetIndex) {
      return _unchanged(config);
    }
    final nextSections = List<ToolkitSectionLayout>.from(config.sections);
    final moved = nextSections.removeAt(oldIndex);
    nextSections.insert(targetIndex, moved);
    return _updated(
      config,
      config.copyWith(sections: nextSections),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult moveSectionStep(
    ToolkitLayoutConfig config,
    String sectionId,
    int delta, {
    int? nowMs,
  }) {
    final idx = config.sections.indexWhere((s) => s.sectionId == sectionId);
    if (idx < 0) return _unchanged(config);
    final targetIdx = idx + delta;
    if (targetIdx < 0 || targetIdx >= config.sections.length) {
      return _unchanged(config);
    }
    return reorderSections(config, idx, targetIdx, nowMs: nowMs);
  }

  static ToolkitLayoutMutationResult toggleSectionVisibility(
    ToolkitLayoutConfig config,
    String sectionId, {
    int? nowMs,
  }) {
    final idx = config.sections.indexWhere((s) => s.sectionId == sectionId);
    if (idx < 0) return _unchanged(config);
    final current = config.sections[idx];
    final nextVisible = !current.isVisible;

    if (!nextVisible) {
      final otherVisible = config.sections
          .where((s) => s.sectionId != sectionId && s.isVisible)
          .toList();
      if (otherVisible.isEmpty) {
        return _unchanged(
          config,
          notice: 'Minimal 1 bagian harus tetap ditampilkan.',
        );
      }
      final remainingTools = otherVisible
          .expand((s) => s.itemKeys)
          .where((k) => !config.hiddenItemKeys.contains(k))
          .length;
      if (remainingTools == 0) {
        return _unchanged(
          config,
          notice: 'Minimal 1 bagian berisi alat aktif harus tetap ditampilkan.',
        );
      }
    }

    final nextSections = List<ToolkitSectionLayout>.from(config.sections);
    nextSections[idx] = current.copyWith(isVisible: nextVisible);
    return _updated(
      config,
      config.copyWith(sections: nextSections),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult toggleSectionCollapsed(
    ToolkitLayoutConfig config,
    String sectionId, {
    int? nowMs,
  }) {
    final idx = config.sections.indexWhere((s) => s.sectionId == sectionId);
    if (idx < 0) return _unchanged(config);
    final current = config.sections[idx];
    final nextSections = List<ToolkitSectionLayout>.from(config.sections);
    nextSections[idx] = current.copyWith(isCollapsed: !current.isCollapsed);
    return _updated(
      config,
      config.copyWith(sections: nextSections),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult reorderItemInSection(
    ToolkitLayoutConfig config,
    String sectionId,
    int oldIndex,
    int targetIndex, {
    int? nowMs,
  }) {
    final idx = config.sections.indexWhere((s) => s.sectionId == sectionId);
    if (idx < 0) return _unchanged(config);
    final section = config.sections[idx];
    if (oldIndex < 0 ||
        oldIndex >= section.itemKeys.length ||
        targetIndex < 0 ||
        targetIndex >= section.itemKeys.length ||
        oldIndex == targetIndex) {
      return _unchanged(config);
    }
    final nextKeys = List<String>.from(section.itemKeys);
    final moved = nextKeys.removeAt(oldIndex);
    nextKeys.insert(targetIndex, moved);
    final nextSections = List<ToolkitSectionLayout>.from(config.sections);
    nextSections[idx] = section.copyWith(itemKeys: nextKeys);
    return _updated(
      config,
      config.copyWith(sections: nextSections),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult moveItemStepInSection(
    ToolkitLayoutConfig config,
    String sectionId,
    String featureKey,
    int delta, {
    int? nowMs,
  }) {
    final idx = config.sections.indexWhere((s) => s.sectionId == sectionId);
    if (idx < 0) return _unchanged(config);
    final keys = config.sections[idx].itemKeys;
    final oldIdx = keys.indexOf(featureKey);
    if (oldIdx < 0) return _unchanged(config);
    final targetIdx = oldIdx + delta;
    if (targetIdx < 0 || targetIdx >= keys.length) return _unchanged(config);
    return reorderItemInSection(
      config,
      sectionId,
      oldIdx,
      targetIdx,
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult moveItemToSection(
    ToolkitLayoutConfig config,
    String featureKey,
    String targetSectionId, {
    int? targetIndex,
    int? nowMs,
  }) {
    if (!ToolkitSectionIds.allCanonicalItemKeys.contains(featureKey)) {
      return _unchanged(config);
    }
    final sourceIdx =
        config.sections.indexWhere((s) => s.itemKeys.contains(featureKey));
    final targetIdx =
        config.sections.indexWhere((s) => s.sectionId == targetSectionId);
    if (sourceIdx < 0 || targetIdx < 0) return _unchanged(config);

    if (sourceIdx == targetIdx) {
      if (targetIndex == null) return _unchanged(config);
      final oldIdx = config.sections[sourceIdx].itemKeys.indexOf(featureKey);
      final clamped =
          targetIndex.clamp(0, config.sections[sourceIdx].itemKeys.length - 1);
      return reorderItemInSection(
        config,
        targetSectionId,
        oldIdx,
        clamped,
        nowMs: nowMs,
      );
    }

    final nextSections = List<ToolkitSectionLayout>.from(config.sections);
    final sourceKeys = List<String>.from(nextSections[sourceIdx].itemKeys)
      ..remove(featureKey);
    nextSections[sourceIdx] =
        nextSections[sourceIdx].copyWith(itemKeys: sourceKeys);

    final targetKeys = List<String>.from(nextSections[targetIdx].itemKeys);
    final insertAt = targetIndex == null
        ? targetKeys.length
        : targetIndex.clamp(0, targetKeys.length);
    targetKeys.insert(insertAt, featureKey);
    nextSections[targetIdx] = nextSections[targetIdx].copyWith(
      itemKeys: targetKeys,
      isVisible: true,
      isCollapsed: false,
    );

    return _updated(
      config,
      config.copyWith(sections: nextSections),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult togglePinItem(
    ToolkitLayoutConfig config,
    String featureKey, {
    int? nowMs,
  }) {
    if (!ToolkitSectionIds.allCanonicalItemKeys.contains(featureKey)) {
      return _unchanged(config);
    }
    final nextPinned = List<String>.from(config.pinnedItemKeys);
    final nextHidden = Set<String>.from(config.hiddenItemKeys);

    if (nextPinned.contains(featureKey)) {
      nextPinned.remove(featureKey);
      return _updated(
        config,
        config.copyWith(pinnedItemKeys: nextPinned),
        nowMs: nowMs,
      );
    }

    if (nextPinned.length >= ToolkitLayoutConfig.maxPinnedItems) {
      return _unchanged(
        config,
        notice:
            'Maksimal ${ToolkitLayoutConfig.maxPinnedItems} alat dapat disematkan di bagian atas.',
      );
    }

    nextHidden.remove(featureKey);
    nextPinned.add(featureKey);
    return _updated(
      config,
      config.copyWith(
        pinnedItemKeys: nextPinned,
        hiddenItemKeys: nextHidden,
      ),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult reorderPinnedItems(
    ToolkitLayoutConfig config,
    int oldIndex,
    int targetIndex, {
    int? nowMs,
  }) {
    if (oldIndex < 0 ||
        oldIndex >= config.pinnedItemKeys.length ||
        targetIndex < 0 ||
        targetIndex >= config.pinnedItemKeys.length ||
        oldIndex == targetIndex) {
      return _unchanged(config);
    }
    final nextPinned = List<String>.from(config.pinnedItemKeys);
    final moved = nextPinned.removeAt(oldIndex);
    nextPinned.insert(targetIndex, moved);
    return _updated(
      config,
      config.copyWith(pinnedItemKeys: nextPinned),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult toggleHideItem(
    ToolkitLayoutConfig config,
    String featureKey, {
    int? nowMs,
  }) {
    if (!ToolkitSectionIds.allCanonicalItemKeys.contains(featureKey)) {
      return _unchanged(config);
    }
    final nextHidden = Set<String>.from(config.hiddenItemKeys);
    final nextPinned = List<String>.from(config.pinnedItemKeys);

    if (nextHidden.contains(featureKey)) {
      nextHidden.remove(featureKey);
      return _updated(
        config,
        config.copyWith(hiddenItemKeys: nextHidden),
        nowMs: nowMs,
      );
    }

    // Refuse hiding the last visible tool across visible sections.
    var remainingVisible = 0;
    for (final s in config.sections) {
      if (!s.isVisible) continue;
      for (final k in s.itemKeys) {
        if (k != featureKey && !nextHidden.contains(k)) {
          remainingVisible++;
        }
      }
    }
    if (remainingVisible == 0) {
      return _unchanged(
        config,
        notice: 'Minimal 1 alat harus tetap aktif.',
      );
    }

    nextHidden.add(featureKey);
    nextPinned.remove(featureKey);
    return _updated(
      config,
      config.copyWith(
        hiddenItemKeys: nextHidden,
        pinnedItemKeys: nextPinned,
      ),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult showAllHidden(
    ToolkitLayoutConfig config, {
    int? nowMs,
  }) {
    final nextSections = [
      for (final s in config.sections) s.copyWith(isVisible: true),
    ];
    return _updated(
      config,
      config.copyWith(
        sections: nextSections,
        hiddenItemKeys: const {},
      ),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult sortSectionAlphabetically(
    ToolkitLayoutConfig config,
    String sectionId,
    Map<String, String> titleByKey, {
    int? nowMs,
  }) {
    final idx = config.sections.indexWhere((s) => s.sectionId == sectionId);
    if (idx < 0) return _unchanged(config);
    final sortedKeys = List<String>.from(config.sections[idx].itemKeys)
      ..sort((a, b) {
        final ta = (titleByKey[a] ?? a).toLowerCase();
        final tb = (titleByKey[b] ?? b).toLowerCase();
        return ta.compareTo(tb);
      });
    final nextSections = List<ToolkitSectionLayout>.from(config.sections);
    nextSections[idx] = nextSections[idx].copyWith(itemKeys: sortedKeys);
    return _updated(
      config,
      config.copyWith(sections: nextSections),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult setGridDensity(
    ToolkitLayoutConfig config,
    ToolkitGridDensity density, {
    int? nowMs,
  }) {
    if (config.gridDensity == density) return _unchanged(config);
    return _updated(
      config,
      config.copyWith(gridDensity: density),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult setShowBanner(
    ToolkitLayoutConfig config,
    bool showBanner, {
    int? nowMs,
  }) {
    if (config.showBanner == showBanner) return _unchanged(config);
    return _updated(
      config,
      config.copyWith(showBanner: showBanner),
      nowMs: nowMs,
    );
  }

  static ToolkitLayoutMutationResult applyPreset(
    ToolkitLayoutConfig current,
    ToolkitPresetId preset, {
    int? nowMs,
  }) {
    final presetCfg = reconcile(
      ToolkitLayoutConfig.fromPreset(preset, updatedAtMs: _nowMs(nowMs)),
    );
    if (presetCfg.structurallyEquals(current) &&
        current.activePresetId == preset.id) {
      return _unchanged(current);
    }
    return ToolkitLayoutMutationResult(
      config: presetCfg,
      changed: true,
    );
  }

  static String encodeBackupJson(ToolkitLayoutConfig config) {
    final reconciled = reconcile(config);
    return const JsonEncoder.withIndent('  ').convert(reconciled.toJson());
  }

  static ToolkitLayoutConfig decodeBackupJson(String rawJson) {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('JSON tata letak kosong.');
    }
    final decoded = json.decode(trimmed);
    if (decoded is! Map) {
      throw const FormatException('Format JSON harus berupa objek konfigurasi.');
    }
    final map = Map<String, dynamic>.from(decoded);
    if (!map.containsKey('sections') && !map.containsKey('schema_version')) {
      throw const FormatException(
        'JSON tidak memiliki struktur konfigurasi Barista Toolkit yang valid.',
      );
    }
    return reconcile(ToolkitLayoutConfig.fromJson(map));
  }
}
