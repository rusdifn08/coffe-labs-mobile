import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/brew_visual_catalog.dart';
import '../../../../repositories/recipe_repository.dart';
import '../../../../screens/add_recipe_screen.dart';
import '../../../../services/api_service.dart';
import '../../../../services/coffee_translator.dart';
import '../../../../services/language_service.dart';
import '../../../../services/seed_data.dart';
import '../../../../shared/design_system/atoms/coffee_bean_icon.dart';
import '../../../../theme/app_theme.dart';
import '../../../../utils/barista_utils.dart';

/// Responsive World-Recipe Grid Picker modeled 1:1 after `RecipeFeedGridCard`.
class WorldRecipeLivePickerSheet extends ConsumerStatefulWidget {
  final String? selectedTitle;
  final List<Map<String, dynamic>>? initialRecipes;

  const WorldRecipeLivePickerSheet({
    super.key,
    this.selectedTitle,
    this.initialRecipes,
  });

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    String? selectedTitle,
    List<Map<String, dynamic>>? initialRecipes,
  }) {
    final screenW = MediaQuery.of(context).size.width;
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: BoxConstraints(maxWidth: math.min(screenW, 1020)),
      builder: (_) => WorldRecipeLivePickerSheet(
        selectedTitle: selectedTitle,
        initialRecipes: initialRecipes,
      ),
    );
  }

  @override
  ConsumerState<WorldRecipeLivePickerSheet> createState() =>
      _WorldRecipeLivePickerSheetState();
}

class _WorldRecipeLivePickerSheetState
    extends ConsumerState<WorldRecipeLivePickerSheet> {
  static const List<String> _methods = [
    'Semua',
    'V60',
    'Kalita',
    'AeroPress',
    'Origami',
    'Japanese',
    'Chemex',
    'French Press',
    'Espresso',
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _allRecipes = const [];
  Set<int> _favoriteIds = const {};
  int _categoryTab = 0; // 0: World Champions, 1: Resep Saya, 2: Favorit
  String _selectedMethod = 'Semua';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _allRecipes = widget.initialRecipes ?? SeedData.getDefaultRecipes();
    unawaited(_loadRepositoryRecipes());
  }

  Future<void> _loadRepositoryRecipes({bool forceRefresh = false}) async {
    if (widget.initialRecipes != null) return;
    try {
      final repo = ref.read(recipeRepositoryProvider);
      final list = await repo.getRecipes(forceRefresh: forceRefresh);
      final favs = await repo.getFavorites();
      if (!mounted) return;
      setState(() {
        if (list.isNotEmpty) _allRecipes = list;
        _favoriteIds = favs;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 120), () {
      if (mounted) setState(() => _query = val.trim().toLowerCase());
    });
  }

  List<Map<String, dynamic>> get _filtered {
    return _allRecipes.where((r) {
      final id = (r['id'] as num?)?.toInt() ?? -1;
      final isCustom = r['isCustom'] == true;
      if (_categoryTab == 0 && isCustom) return false;
      if (_categoryTab == 1 && !isCustom) return false;
      if (_categoryTab == 2 && !_favoriteIds.contains(id)) return false;

      if (_selectedMethod != 'Semua') {
        final m = '${r['method'] ?? ''} ${r['category'] ?? ''}'.toLowerCase();
        if (!m.contains(_selectedMethod.toLowerCase())) return false;
      }

      if (_query.isNotEmpty) {
        final hay =
            '${r['title'] ?? ''} ${r['author'] ?? ''} ${r['method'] ?? ''} ${r['beanName'] ?? ''} ${r['variety'] ?? ''}'
                .toLowerCase();
        if (!hay.contains(_query)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: AppTheme.bgCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.borderWarm,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 10, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pilih Resep & Metode Seduh',
                        style: TextStyle(
                          color: AppTheme.textDark,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Desain World Recipes • Cari juara dunia, favorit, atau racikan Anda',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    CupertinoIcons.xmark_circle_fill,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),

          // Instant Search Input
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              style: const TextStyle(color: AppTheme.textDark, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Cari V60, 4:6, Dual-Temp, James Hoffmann...',
                hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                prefixIcon: const Icon(
                  CupertinoIcons.search,
                  size: 17,
                  color: AppTheme.primaryBrown,
                ),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 16),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.borderWarm),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppTheme.primaryBrown,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),

          // Segmented Category Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: AppTheme.borderWarm),
              ),
              child: Row(
                children: [
                  _catBtn(0, '🏆 Juara Dunia'),
                  _catBtn(1, '✍️ Resep Saya'),
                  _catBtn(2, '❤️ Favorit'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Horizontal Brewing Method Filter Chips
          SizedBox(
            height: 34,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _methods.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final m = _methods[idx];
                final selected = _selectedMethod == m;
                return ChoiceChip(
                  label: Text(
                    m == 'Japanese' ? 'Japanese Iced' : m,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppTheme.textDark,
                    ),
                  ),
                  selected: selected,
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: AppTheme.primaryBrown,
                  side: BorderSide(
                    color: selected ? AppTheme.primaryBrown : AppTheme.borderWarm,
                  ),
                  onSelected: (_) => setState(() => _selectedMethod = m),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // Responsive World-Recipes Style Card Grid
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _categoryTab == 1
                                ? Icons.edit_note_rounded
                                : Icons.coffee_outlined,
                            size: 36,
                            color: AppTheme.primaryBrown.withValues(alpha: 0.6),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _categoryTab == 1
                                ? 'Belum ada Resep Saya (racikan buatan bar Anda sendiri).'
                                : 'Belum ada resep yang cocok dengan pencarian Anda.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (_categoryTab == 1) ...[
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.primaryBrown,
                              ),
                              onPressed: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const AddRecipeScreen(),
                                  ),
                                );
                                await _loadRepositoryRecipes(forceRefresh: true);
                              },
                              icon: const Icon(Icons.add_rounded, size: 17),
                              label: const Text('Buat Resep Bar Baru'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth;
                      final crossAxisCount = w >= 840 ? 4 : (w >= 540 ? 3 : 2);
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 222,
                        ),
                        itemCount: items.length,
                        itemBuilder: (_, idx) {
                          final raw = items[idx];
                          final isSel = widget.selectedTitle ==
                              (raw['title'] ?? '').toString();
                          return _WorldRecipePickerCard(
                            rawRecipe: raw,
                            isSelected: isSel,
                            onSelect: () => Navigator.of(context).pop(raw),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _catBtn(int index, String label) {
    final active = _categoryTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _categoryTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: active ? AppTheme.primaryBrown : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                color: active ? Colors.white : AppTheme.textDark,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorldRecipePickerCard extends StatelessWidget {
  final Map<String, dynamic> rawRecipe;
  final bool isSelected;
  final VoidCallback onSelect;

  const _WorldRecipePickerCard({
    required this.rawRecipe,
    required this.isSelected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isEn = LanguageService.isEnglish;
    final recipe = ApiService.sanitizeRecipe(rawRecipe);
    final rawTitle = recipe['title'] as String;
    final title = isEn ? CoffeeTranslator.translateTitle(rawTitle) : rawTitle;
    final rawAuthor = recipe['author'] as String;
    final authorName = BaristaUtils.cleanName(rawAuthor);
    final countryCode = BaristaUtils.countryCode(rawAuthor);
    final category = recipe['category'] as String;
    final shortGrind = BaristaUtils.shortGrindLabel(recipe['grindSize']?.toString());
    final coffeeWeight = (recipe['coffeeWeightGrams'] as num?) ?? 15;
    final totalWater = (recipe['totalWaterWeightGrams'] as num?) ?? 225;
    final iceWeight = (recipe['iceWeightGrams'] as num?)?.toInt() ?? 0;
    final pourCount = BrewVisualCatalog.countPours(recipe);
    final noteVisuals = (recipe['tastingNotes'] ?? '')
        .toString()
        .split(',')
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .take(2)
        .map((n) => BrewVisualCatalog.matchNote(n))
        .toList();

    return RepaintBoundary(
      child: Material(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onSelect,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected
                    ? AppTheme.accentGold
                    : AppTheme.primaryBrown.withValues(alpha: 0.12),
                width: isSelected ? 2.0 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? AppTheme.accentGold.withValues(alpha: 0.24)
                      : AppTheme.primaryBrown.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    BaristaAvatar(
                      imageUrl: BaristaUtils.imageUrlFromRecipe(recipe),
                      radius: 15,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF6EFEA),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppTheme.primaryBrown.withValues(alpha: 0.22),
                                  width: 0.7,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CoffeeBeanIcon(
                                    size: 8.5,
                                    color: AppTheme.primaryBrown,
                                  ),
                                  const SizedBox(width: 2.5),
                                  Text(
                                    '${coffeeWeight}g',
                                    style: const TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryBrown,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 3),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F3FA),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: Colors.blue.withValues(alpha: 0.25),
                                  width: 0.7,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    iceWeight > 0
                                        ? CupertinoIcons.snow
                                        : CupertinoIcons.drop_fill,
                                    size: 8.5,
                                    color: const Color(0xFF1976D2),
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    iceWeight > 0
                                        ? '${totalWater + iceWeight}g'
                                        : '${totalWater}ml',
                                    style: const TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1976D2),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                SizedBox(
                  height: 16,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          authorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ),
                      if (countryCode.isNotEmpty) ...[
                        const SizedBox(width: 4),
                        BaristaFlagBadge(
                          countryCode: countryCode,
                          height: 10,
                          width: 14,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: 36,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 12.5,
                            height: 1.25,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 22,
                  child: Row(
                    children: [
                      ...noteVisuals.map(
                        (nv) => Container(
                          margin: const EdgeInsets.only(right: 4),
                          padding: const EdgeInsets.all(3.5),
                          decoration: BoxDecoration(
                            color: nv.color.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: nv.color.withValues(alpha: 0.25),
                              width: 0.8,
                            ),
                          ),
                          child: Text(nv.emoji, style: const TextStyle(fontSize: 10)),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryBrown.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${pourCount}x Pour',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryBrown,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  height: 16,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          category
                              .replaceAll('V60 Pour Over', 'V60')
                              .replaceAll('Japanese Iced', 'Japanese'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              CupertinoIcons.circle_grid_hex,
                              size: 10,
                              color: AppTheme.primaryBrown,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                shortGrind,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.primaryBrown,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  height: 30,
                  child: ElevatedButton.icon(
                    onPressed: onSelect,
                    icon: Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : CupertinoIcons.play_arrow_solid,
                      size: 12,
                      color: Colors.white,
                    ),
                    label: Text(
                      isSelected ? 'Terpilih' : 'Pilih Resep',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSelected
                          ? const Color(0xFF16A34A)
                          : AppTheme.primaryBrown,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
