import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../theme/app_theme.dart';
import '../../../../../widgets/toolkit_vector_icons.dart';
import '../../controllers/toolkit_layout_controller.dart';
import '../../domain/toolkit_layout_models.dart';
import '../toolkit_catalog_snapshot.dart';

class ToolkitLayoutSettingsScreen extends ConsumerStatefulWidget {
  final ToolkitCatalogSnapshot catalog;

  const ToolkitLayoutSettingsScreen({
    super.key,
    required this.catalog,
  });

  @override
  ConsumerState<ToolkitLayoutSettingsScreen> createState() =>
      _ToolkitLayoutSettingsScreenState();
}

class _ToolkitLayoutSettingsScreenState
    extends ConsumerState<ToolkitLayoutSettingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  late String _selectedSectionId;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    final initialSections = ref.read(toolkitLayoutProvider).config.sections;
    _selectedSectionId = initialSections.isNotEmpty
        ? initialSections.first.sectionId
        : ToolkitSectionIds.learningBrew;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  bool get _isEn => widget.catalog.isEn;

  String _sectionTitle(String sectionId) {
    return widget.catalog.sectionsById[sectionId]?.title ?? sectionId;
  }

  ToolkitToolMeta? _toolMeta(String featureKey) {
    return widget.catalog.toolsByKey[featureKey];
  }

  @override
  Widget build(BuildContext context) {
    final layoutState = ref.watch(toolkitLayoutProvider);
    final controller = ref.read(toolkitLayoutProvider.notifier);
    final config = layoutState.config;

    // Ensure selected section always points to an existing section.
    if (!config.sections.any((s) => s.sectionId == _selectedSectionId) &&
        config.sections.isNotEmpty) {
      _selectedSectionId = config.sections.first.sectionId;
    }

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          _isEn ? 'Toolkit Layout' : 'Atur Barista Toolkit',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppTheme.textDark,
          ),
        ),
        actions: [
          IconButton(
            key: const Key('layout_undo_btn'),
            tooltip: _isEn ? 'Undo' : 'Urungkan',
            onPressed: layoutState.canUndo
                ? () {
                    HapticFeedback.selectionClick();
                    controller.undo();
                  }
                : null,
            icon: const Icon(Icons.undo_rounded, size: 21),
          ),
          IconButton(
            key: const Key('layout_redo_btn'),
            tooltip: _isEn ? 'Redo' : 'Ulangi',
            onPressed: layoutState.canRedo
                ? () {
                    HapticFeedback.selectionClick();
                    controller.redo();
                  }
                : null,
            icon: const Icon(Icons.redo_rounded, size: 21),
          ),
          IconButton(
            key: const Key('layout_reset_btn'),
            tooltip: _isEn ? 'Reset Default' : 'Reset Default',
            onPressed: config.isCustomized
                ? () => _confirmReset(context, controller)
                : null,
            icon: const Icon(Icons.restart_alt_rounded, size: 22),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSummaryStrip(config, controller),
          if (layoutState.lastNotice != null)
            _buildNoticeStrip(layoutState.lastNotice!, controller),
          _buildSegmentedTabs(),
          const SizedBox(height: 8),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildSectionsTab(config, controller),
                _buildToolsTab(config, controller),
                _buildPresetsTab(config, controller),
              ],
            ),
          ),
          _buildBottomBar(context, config),
        ],
      ),
    );
  }

  Widget _buildSummaryStrip(
    ToolkitLayoutConfig config,
    ToolkitLayoutController controller,
  ) {
    final statusLabel = _isEn
        ? '${config.visibleToolCount}/${config.totalToolCount} tools active • ${config.pinnedItemKeys.length} pinned'
        : '${config.visibleToolCount}/${config.totalToolCount} alat aktif • ${config.pinnedItemKeys.length} disematkan';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderWarm),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.dashboard_customize_rounded,
              size: 16,
              color: AppTheme.primaryBrown,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                statusLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
            ),
            if (config.hasHiddenElements) ...[
              const SizedBox(width: 6),
              Material(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  key: const Key('layout_show_all_btn'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.showAllHidden();
                  },
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text(
                      _isEn ? 'Show All' : 'Tampilkan Semua',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8D4E00),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNoticeStrip(String message, ToolkitLayoutController controller) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3E0),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFFFCC80)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: Color(0xFFE65100),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF8D4E00),
                ),
              ),
            ),
            InkWell(
              onTap: controller.clearNotice,
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(Icons.close_rounded,
                    size: 16, color: Color(0xFF8D4E00)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 40,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: const Color(0xFFEEE5DA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: TabBar(
          controller: _tabController,
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          indicator: BoxDecoration(
            color: AppTheme.primaryBrown,
            borderRadius: BorderRadius.circular(9),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryBrown.withValues(alpha: 0.18),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          labelColor: Colors.white,
          unselectedLabelColor: AppTheme.textDark,
          labelStyle:
              const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          unselectedLabelStyle:
              const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          tabs: [
            Tab(
              key: const Key('layout_tab_sections'),
              child: Text(
                _isEn ? 'Sections' : 'Bagian',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Tab(
              key: const Key('layout_tab_tools'),
              child: Text(
                _isEn ? 'Tool Positions' : 'Posisi Alat',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Tab(
              key: const Key('layout_tab_presets'),
              child: Text(
                _isEn ? 'Presets' : 'Preset',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionsTab(
    ToolkitLayoutConfig config,
    ToolkitLayoutController controller,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF3EC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.drag_indicator_rounded,
                  size: 16,
                  color: AppTheme.primaryBrown,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isEn
                        ? 'Drag the handle or use arrows to reorder toolkit sections, collapse or hide them.'
                        : 'Seret ikon titik atau gunakan panah untuk mengatur urutan, melipat, atau menyembunyikan bagian.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textDark,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            buildDefaultDragHandles: false,
            itemCount: config.sections.length,
            onReorderItem: (oldIdx, newIdx) {
              HapticFeedback.selectionClick();
              controller.reorderSections(oldIdx, newIdx);
            },
            itemBuilder: (context, index) {
              final section = config.sections[index];
              final meta = widget.catalog.sectionsById[section.sectionId];
              final visibleInSection = section.itemKeys
                  .where((k) => !config.hiddenItemKeys.contains(k))
                  .length;

              return Padding(
                key: Key('section_item_${section.sectionId}'),
                padding: const EdgeInsets.only(bottom: 10),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: section.isVisible ? 1.0 : 0.62,
                  child: Material(
                    color: AppTheme.surfaceWhite,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: section.isVisible
                              ? AppTheme.borderWarm
                              : const Color(0xFFD6CEC6),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ReorderableDragStartListener(
                                index: index,
                                child: const Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Icon(
                                    Icons.drag_indicator_rounded,
                                    color: AppTheme.textMuted,
                                    size: 20,
                                  ),
                                ),
                              ),
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color:
                                      meta?.badgeBg ?? const Color(0xFFFAF3EC),
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color:
                                        meta?.borderColor ?? AppTheme.borderWarm,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: meta?.icon ??
                                    const Icon(Icons.widgets_rounded, size: 18),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      meta?.title ?? section.sectionId,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                    Text(
                                      _isEn
                                          ? '$visibleInSection/${section.itemKeys.length} tools visible • ${section.isVisible ? (section.isCollapsed ? 'Collapsed' : 'Expanded') : 'Hidden'}'
                                          : '$visibleInSection/${section.itemKeys.length} alat tampil • ${section.isVisible ? (section.isCollapsed ? 'Dilipat' : 'Terbuka') : 'Disembunyikan'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _CompactStepButton(
                                key: Key('section_up_${section.sectionId}'),
                                icon: Icons.keyboard_arrow_up_rounded,
                                enabled: index > 0,
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  controller.moveSectionStep(
                                      section.sectionId, -1);
                                },
                              ),
                              const SizedBox(width: 4),
                              _CompactStepButton(
                                key: Key('section_down_${section.sectionId}'),
                                icon: Icons.keyboard_arrow_down_rounded,
                                enabled: index < config.sections.length - 1,
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  controller.moveSectionStep(
                                      section.sectionId, 1);
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _ActionPillButton(
                                key: Key(
                                    'section_collapse_${section.sectionId}'),
                                icon: section.isCollapsed
                                    ? Icons.unfold_more_rounded
                                    : Icons.unfold_less_rounded,
                                label: section.isCollapsed
                                    ? (_isEn ? 'Expand' : 'Buka Lipatan')
                                    : (_isEn ? 'Collapse' : 'Lipat Bagian'),
                                active: section.isCollapsed,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  controller.toggleSectionCollapsed(
                                      section.sectionId);
                                },
                              ),
                              _ActionPillButton(
                                key: Key('section_hide_${section.sectionId}'),
                                icon: section.isVisible
                                    ? Icons.visibility_rounded
                                    : Icons.visibility_off_rounded,
                                label: section.isVisible
                                    ? (_isEn ? 'Visible' : 'Ditampilkan')
                                    : (_isEn ? 'Hidden' : 'Disembunyikan'),
                                active: !section.isVisible,
                                warningStyle: !section.isVisible,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  controller.toggleSectionVisibility(
                                      section.sectionId);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildToolsTab(
    ToolkitLayoutConfig config,
    ToolkitLayoutController controller,
  ) {
    final trimmedQuery = _searchQuery.trim().toLowerCase();
    final selectedSection = config.sections.firstWhere(
      (s) => s.sectionId == _selectedSectionId,
      orElse: () => config.sections.first,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            key: const Key('layout_tool_search_field'),
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            style: const TextStyle(fontSize: 13, color: AppTheme.textDark),
            decoration: InputDecoration(
              isDense: true,
              hintText: _isEn
                  ? 'Search tool to pin, move or hide...'
                  : 'Cari alat untuk sematkan, pindah bagian, atau atur...',
              hintStyle:
                  const TextStyle(fontSize: 12, color: AppTheme.textMuted),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 19,
                color: AppTheme.primaryBrown,
              ),
              suffixIcon: trimmedQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppTheme.surfaceWhite,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.borderWarm),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.borderWarm),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: AppTheme.primaryBrown, width: 1.3),
              ),
            ),
          ),
        ),
        if (trimmedQuery.isEmpty) ...[
          SizedBox(
            height: 36,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: config.sections.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final s = config.sections[idx];
                final isSelected = s.sectionId == selectedSection.sectionId;
                return ChoiceChip(
                  key: Key('section_filter_${s.sectionId}'),
                  label: Text(
                    '${_sectionTitle(s.sectionId)} (${s.itemKeys.length})',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.white : AppTheme.textDark,
                    ),
                  ),
                  selected: isSelected,
                  showCheckmark: false,
                  selectedColor: AppTheme.primaryBrown,
                  backgroundColor: AppTheme.surfaceWhite,
                  side: BorderSide(
                    color:
                        isSelected ? AppTheme.primaryBrown : AppTheme.borderWarm,
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedSectionId = s.sectionId);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _sectionTitle(selectedSection.sectionId),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
                if (selectedSection.itemKeys.length > 1)
                  _ActionPillButton(
                    key: const Key('section_sort_az_btn'),
                    icon: Icons.sort_by_alpha_rounded,
                    label: _isEn ? 'Sort A-Z' : 'Urut A-Z',
                    onTap: () {
                      HapticFeedback.selectionClick();
                      controller.sortSectionAlphabetically(
                        selectedSection.sectionId,
                        widget.catalog.titleByKey,
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: selectedSection.itemKeys.isEmpty
                ? _buildEmptySectionState(selectedSection.sectionId)
                : ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    buildDefaultDragHandles: false,
                    itemCount: selectedSection.itemKeys.length,
                    onReorderItem: (oldIdx, newIdx) {
                      HapticFeedback.selectionClick();
                      controller.reorderItemInSection(
                        selectedSection.sectionId,
                        oldIdx,
                        newIdx,
                      );
                    },
                    itemBuilder: (context, index) {
                      final featureKey = selectedSection.itemKeys[index];
                      return _buildToolCardItem(
                        config: config,
                        controller: controller,
                        featureKey: featureKey,
                        sectionId: selectedSection.sectionId,
                        indexInSection: index,
                        sectionLength: selectedSection.itemKeys.length,
                        reorderable: true,
                      );
                    },
                  ),
          ),
        ] else ...[
          Expanded(
            child: _buildSearchResultsList(config, controller, trimmedQuery),
          ),
        ],
      ],
    );
  }

  Widget _buildSearchResultsList(
    ToolkitLayoutConfig config,
    ToolkitLayoutController controller,
    String query,
  ) {
    final matches = <({String featureKey, String sectionId})>[];
    for (final s in config.sections) {
      for (final key in s.itemKeys) {
        final meta = _toolMeta(key);
        final haystack =
            '${meta?.title ?? key} ${meta?.subtitle ?? ''} ${_sectionTitle(s.sectionId)}'
                .toLowerCase();
        if (haystack.contains(query)) {
          matches.add((featureKey: key, sectionId: s.sectionId));
        }
      }
    }

    if (matches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _isEn
                ? 'No tools match your search.'
                : 'Tidak ada alat yang sesuai dengan pencarian.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: matches.length,
      itemBuilder: (context, idx) {
        final match = matches[idx];
        return _buildToolCardItem(
          config: config,
          controller: controller,
          featureKey: match.featureKey,
          sectionId: match.sectionId,
          indexInSection: 0,
          sectionLength: 1,
          reorderable: false,
          showSectionLabel: true,
        );
      },
    );
  }

  Widget _buildEmptySectionState(String sectionId) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderWarm),
          ),
          child: Text(
            _isEn
                ? 'All tools in ${_sectionTitle(sectionId)} were moved to other sections. Use "Move Section" on any tool to return it here.'
                : 'Semua alat di bagian ${_sectionTitle(sectionId)} telah dipindahkan ke bagian lain. Ketuk "Pindah Bagian" pada alat mana pun untuk mengembalikannya ke sini.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textMuted,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolCardItem({
    required ToolkitLayoutConfig config,
    required ToolkitLayoutController controller,
    required String featureKey,
    required String sectionId,
    required int indexInSection,
    required int sectionLength,
    required bool reorderable,
    bool showSectionLabel = false,
  }) {
    final meta = _toolMeta(featureKey);
    final isPinned = config.isItemPinned(featureKey);
    final isHidden = config.isItemHidden(featureKey);

    return Padding(
      key: Key('tool_item_$featureKey'),
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: isHidden ? 0.58 : 1.0,
        child: Material(
          color: AppTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isPinned
                    ? AppTheme.accentAmber.withValues(alpha: 0.85)
                    : AppTheme.borderWarm,
                width: isPinned ? 1.25 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (reorderable)
                      ReorderableDragStartListener(
                        index: indexInSection,
                        child: const Padding(
                          padding: EdgeInsets.all(5),
                          child: Icon(
                            Icons.drag_indicator_rounded,
                            color: AppTheme.textMuted,
                            size: 20,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 4),
                    _buildToolIconBox(meta),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            meta?.title ?? featureKey,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textDark,
                            ),
                          ),
                          Text(
                            showSectionLabel
                                ? '${_sectionTitle(sectionId)} • ${isHidden ? (_isEn ? 'Hidden' : 'Tersembunyi') : (isPinned ? (_isEn ? 'Pinned' : 'Disematkan') : (_isEn ? 'Active' : 'Aktif'))}'
                                : (meta?.subtitle ?? ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (reorderable) ...[
                      _CompactStepButton(
                        key: Key('tool_up_$featureKey'),
                        icon: Icons.keyboard_arrow_up_rounded,
                        enabled: indexInSection > 0,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          controller.moveItemStepInSection(
                            sectionId,
                            featureKey,
                            -1,
                          );
                        },
                      ),
                      const SizedBox(width: 4),
                      _CompactStepButton(
                        key: Key('tool_down_$featureKey'),
                        icon: Icons.keyboard_arrow_down_rounded,
                        enabled: indexInSection < sectionLength - 1,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          controller.moveItemStepInSection(
                            sectionId,
                            featureKey,
                            1,
                          );
                        },
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _ActionPillButton(
                      key: Key('tool_pin_$featureKey'),
                      icon: isPinned
                          ? Icons.push_pin_rounded
                          : Icons.push_pin_outlined,
                      label: isPinned
                          ? (_isEn ? 'Pinned' : 'Disematkan')
                          : (_isEn ? 'Pin Top' : 'Sematkan'),
                      active: isPinned,
                      goldAccent: isPinned,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        controller.togglePinItem(featureKey);
                      },
                    ),
                    _ActionPillButton(
                      key: Key('tool_move_$featureKey'),
                      icon: Icons.drive_file_move_rounded,
                      label: _isEn ? 'Move Section' : 'Pindah Bagian',
                      onTap: () => _showMoveSectionSheet(
                        context,
                        controller,
                        config,
                        featureKey,
                        sectionId,
                      ),
                    ),
                    _ActionPillButton(
                      key: Key('tool_hide_$featureKey'),
                      icon: isHidden
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      label: isHidden
                          ? (_isEn ? 'Hidden' : 'Disembunyikan')
                          : (_isEn ? 'Visible' : 'Tampil'),
                      active: isHidden,
                      warningStyle: isHidden,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        controller.toggleHideItem(featureKey);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToolIconBox(ToolkitToolMeta? meta) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: meta?.gradientColors ??
              const [Color(0xFFFAF3EC), Color(0xFFF3E7DC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(9),
      ),
      alignment: Alignment.center,
      child: meta == null
          ? const Icon(Icons.widgets_rounded,
              color: AppTheme.primaryBrown, size: 17)
          : (meta.fallbackIcon != null
              ? Icon(meta.fallbackIcon, color: meta.primaryColor, size: 17)
              : ToolkitVectorIcon(
                  type: meta.iconType,
                  size: 17,
                  primaryColor: meta.primaryColor,
                  secondaryColor: meta.secondaryColor,
                )),
    );
  }

  Widget _buildPresetsTab(
    ToolkitLayoutConfig config,
    ToolkitLayoutController controller,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        _buildSectionSubheading(
          _isEn ? 'Pinned Quick Dock' : 'Urutan Alat Disematkan',
        ),
        const SizedBox(height: 8),
        _buildPinnedDockEditor(config, controller),
        const SizedBox(height: 16),
        _buildSectionSubheading(
          _isEn ? 'Grid Density & Banner' : 'Tampilan Grid & Banner',
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < ToolkitGridDensity.values.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _buildDensityOption(
                  density: ToolkitGridDensity.values[i],
                  selected: config.gridDensity == ToolkitGridDensity.values[i],
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.setGridDensity(ToolkitGridDensity.values[i]);
                  },
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Material(
          color: AppTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 19,
                  color: AppTheme.primaryBrown,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isEn
                            ? 'Show Pro Suite Header Banner'
                            : 'Tampilkan Banner Header Pro Suite',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textDark,
                        ),
                      ),
                      Text(
                        _isEn
                            ? 'Hide banner to bring tools even higher up'
                            : 'Sembunyikan banner agar alat langsung berada di paling atas',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Switch.adaptive(
                  key: const Key('toggle_banner_switch'),
                  value: config.showBanner,
                  activeTrackColor: AppTheme.primaryBrown,
                  onChanged: (value) {
                    HapticFeedback.selectionClick();
                    controller.setShowBanner(value);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildSectionSubheading(
          _isEn ? '1-Tap Workflow Presets' : 'Preset Workflow 1-Ketuk',
        ),
        const SizedBox(height: 8),
        for (final preset in ToolkitPresetId.values) ...[
          _buildPresetCard(
            preset: preset,
            isActive: config.activePresetId == preset.id,
            onTap: () {
              HapticFeedback.selectionClick();
              controller.applyPreset(preset);
            },
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        _buildSectionSubheading(
          _isEn ? 'Backup & Transfer Layout' : 'Cadangan & Transfer Tata Letak',
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('export_layout_json_btn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryBrown,
                  side: const BorderSide(color: AppTheme.borderWarm),
                  backgroundColor: AppTheme.surfaceWhite,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final exported = controller.exportBackupJson();
                  await Clipboard.setData(ClipboardData(text: exported));
                  if (!mounted) return;
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        _isEn
                            ? 'Toolkit layout JSON copied to clipboard.'
                            : 'Konfigurasi JSON tata letak disalin ke clipboard.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_all_rounded, size: 17),
                label: Text(
                  _isEn ? 'Copy JSON' : 'Salin JSON',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('import_layout_json_btn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryBrown,
                  side: const BorderSide(color: AppTheme.borderWarm),
                  backgroundColor: AppTheme.surfaceWhite,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _showImportJsonDialog(context, controller),
                icon: const Icon(Icons.file_download_outlined, size: 17),
                label: Text(
                  _isEn ? 'Import JSON' : 'Impor JSON',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPinnedDockEditor(
    ToolkitLayoutConfig config,
    ToolkitLayoutController controller,
  ) {
    if (config.pinnedItemKeys.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderWarm),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.push_pin_outlined,
              size: 18,
              color: AppTheme.accentAmber,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _isEn
                    ? 'No pinned tools yet. Tap "Pin Top" on any tool in the Tools tab to add a quick shortcut section at the top.'
                    : 'Belum ada alat disematkan. Ketuk "Sematkan" pada alat di tab Posisi Alat untuk menampilkan akses cepat di paling atas.',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.textMuted,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: Column(
        children: [
          for (var i = 0; i < config.pinnedItemKeys.length; i++) ...[
            if (i > 0) const Divider(height: 10, color: AppTheme.dividerColor),
            Row(
              children: [
                _buildToolIconBox(_toolMeta(config.pinnedItemKeys[i])),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _toolMeta(config.pinnedItemKeys[i])?.title ??
                        config.pinnedItemKeys[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
                _CompactStepButton(
                  key: Key('pinned_up_${config.pinnedItemKeys[i]}'),
                  icon: Icons.keyboard_arrow_up_rounded,
                  enabled: i > 0,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    controller.reorderPinnedItems(i, i - 1);
                  },
                ),
                const SizedBox(width: 4),
                _CompactStepButton(
                  key: Key('pinned_down_${config.pinnedItemKeys[i]}'),
                  icon: Icons.keyboard_arrow_down_rounded,
                  enabled: i < config.pinnedItemKeys.length - 1,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    controller.reorderPinnedItems(i, i + 1);
                  },
                ),
                const SizedBox(width: 4),
                IconButton(
                  key: Key('pinned_remove_${config.pinnedItemKeys[i]}'),
                  constraints:
                      const BoxConstraints(minWidth: 30, minHeight: 30),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.close_rounded,
                      size: 16, color: AppTheme.textMuted),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    controller.togglePinItem(config.pinnedItemKeys[i]);
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDensityOption({
    required ToolkitGridDensity density,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final IconData icon;
    switch (density) {
      case ToolkitGridDensity.comfortable2Col:
        icon = Icons.grid_view_rounded;
      case ToolkitGridDensity.compact3Col:
        icon = Icons.apps_rounded;
      case ToolkitGridDensity.list1Col:
        icon = Icons.view_agenda_rounded;
    }

    return Material(
      color: selected ? AppTheme.primaryBrown : AppTheme.surfaceWhite,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: Key('density_${density.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppTheme.primaryBrown : AppTheme.borderWarm,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 19,
                color: selected ? Colors.white : AppTheme.primaryBrown,
              ),
              const SizedBox(height: 4),
              Text(
                density.localizedLabel(_isEn),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppTheme.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPresetCard({
    required ToolkitPresetId preset,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    final IconData icon;
    switch (preset) {
      case ToolkitPresetId.standard:
        icon = Icons.auto_awesome_mosaic_rounded;
      case ToolkitPresetId.dailyBarista:
        icon = CupertinoIcons.flame_fill;
      case ToolkitPresetId.cafeBusiness:
        icon = Icons.storefront_rounded;
      case ToolkitPresetId.coffeeScientist:
        icon = Icons.science_rounded;
      case ToolkitPresetId.learningFocus:
        icon = Icons.school_rounded;
    }

    return Material(
      color: AppTheme.surfaceWhite,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: Key('preset_${preset.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive ? AppTheme.primaryBrown : AppTheme.borderWarm,
              width: isActive ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppTheme.primaryBrown.withValues(alpha: 0.12)
                      : const Color(0xFFFAF3EC),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 19, color: AppTheme.primaryBrown),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            preset.localizedTitle(_isEn),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ),
                        if (isActive) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF8E1),
                              borderRadius: BorderRadius.circular(6),
                              border:
                                  Border.all(color: const Color(0xFFFFD54F)),
                            ),
                            child: Text(
                              _isEn ? 'Active' : 'Aktif',
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF8D4E00),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      preset.localizedDescription(_isEn),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionSubheading(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: AppTheme.textDark,
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, ToolkitLayoutConfig config) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        border: const Border(top: BorderSide(color: AppTheme.borderWarm)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryBrown.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              const Icon(
                Icons.cloud_done_outlined,
                size: 17,
                color: Color(0xFF2E7D32),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  config.isCustomized
                      ? (_isEn
                          ? 'Custom layout saved automatically'
                          : 'Tata letak kustom tersimpan otomatis')
                      : (_isEn
                          ? 'Default Coffee Labs layout'
                          : 'Tata letak standar Coffee Labs'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                key: const Key('layout_done_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryBrown,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: Text(
                  _isEn ? 'Done' : 'Selesai',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showMoveSectionSheet(
    BuildContext context,
    ToolkitLayoutController controller,
    ToolkitLayoutConfig config,
    String featureKey,
    String currentSectionId,
  ) async {
    final toolTitle = _toolMeta(featureKey)?.title ?? featureKey;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEn
                      ? 'Move "$toolTitle" to Section'
                      : 'Pindahkan "$toolTitle" ke Bagian',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                for (final section in config.sections) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: section.sectionId == currentSectionId
                          ? const Color(0xFFFAF3EC)
                          : AppTheme.surfaceWhite,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        key: Key('move_target_${section.sectionId}'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          Navigator.pop(sheetCtx);
                          if (section.sectionId != currentSectionId) {
                            controller.moveItemToSection(
                              featureKey,
                              section.sectionId,
                            );
                            setState(() {
                              _selectedSectionId = section.sectionId;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: section.sectionId == currentSectionId
                                  ? AppTheme.primaryBrown
                                  : AppTheme.borderWarm,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${_sectionTitle(section.sectionId)} (${section.itemKeys.length})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                              ),
                              Icon(
                                section.sectionId == currentSectionId
                                    ? Icons.check_circle_rounded
                                    : Icons.arrow_forward_ios_rounded,
                                size: section.sectionId == currentSectionId
                                    ? 18
                                    : 14,
                                color: section.sectionId == currentSectionId
                                    ? AppTheme.primaryBrown
                                    : AppTheme.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmReset(
    BuildContext context,
    ToolkitLayoutController controller,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          _isEn ? 'Reset Toolkit Layout?' : 'Reset Tata Letak Toolkit?',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.textDark,
          ),
        ),
        content: Text(
          _isEn
              ? 'All sections, tool positions, pins, and visibility settings will return to Coffee Labs defaults.'
              : 'Urutan bagian, posisi alat, alat disematkan, dan pengaturan tampil akan dikembalikan ke standar awal Coffee Labs.',
          style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(_isEn ? 'Cancel' : 'Batal'),
          ),
          FilledButton(
            key: const Key('confirm_layout_reset_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryBrown,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(_isEn ? 'Reset' : 'Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      HapticFeedback.mediumImpact();
      controller.resetToDefault();
    }
  }

  Future<void> _showImportJsonDialog(
    BuildContext context,
    ToolkitLayoutController controller,
  ) async {
    final textCtrl = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          _isEn ? 'Import Layout JSON' : 'Impor Tata Letak JSON',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppTheme.textDark,
          ),
        ),
        content: TextField(
          key: const Key('import_json_text_field'),
          controller: textCtrl,
          maxLines: 6,
          style: const TextStyle(fontSize: 12),
          decoration: InputDecoration(
            hintText: '{"schema_version": 2, "sections": [...]}',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(_isEn ? 'Cancel' : 'Batal'),
          ),
          FilledButton(
            key: const Key('confirm_import_json_btn'),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryBrown,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(_isEn ? 'Apply' : 'Terapkan'),
          ),
        ],
      ),
    );
    final raw = textCtrl.text;
    textCtrl.dispose();
    if (submitted == true) {
      controller.importBackupJson(raw);
    }
  }
}

class _CompactStepButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  const _CompactStepButton({
    super.key,
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled ? const Color(0xFFFAF3EC) : const Color(0xFFF3EFEA),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: enabled ? onPressed : null,
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: enabled ? AppTheme.borderWarm : Colors.transparent,
            ),
          ),
          child: Icon(
            icon,
            size: 19,
            color: enabled
                ? AppTheme.primaryBrown
                : AppTheme.textMuted.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

class _ActionPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool goldAccent;
  final bool warningStyle;

  const _ActionPillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.goldAccent = false,
    this.warningStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color border;
    final Color fg;

    if (goldAccent && active) {
      bg = const Color(0xFFFFF8E1);
      border = const Color(0xFFFFD54F);
      fg = const Color(0xFF8D4E00);
    } else if (warningStyle && active) {
      bg = const Color(0xFFFBE9E7);
      border = const Color(0xFFFFAB91);
      fg = const Color(0xFFBF360C);
    } else if (active) {
      bg = const Color(0xFFFAF3EC);
      border = AppTheme.primaryBrown.withValues(alpha: 0.45);
      fg = AppTheme.primaryBrown;
    } else {
      bg = const Color(0xFFF9F6F0);
      border = AppTheme.borderWarm;
      fg = AppTheme.textDark;
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: fg),
              const SizedBox(width: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
