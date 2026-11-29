import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../repositories/recipe_repository.dart';
import '../../../../services/seed_data.dart';
import '../../../../theme/app_theme.dart';

/// Full-height Searchable Recipe Picker modeled directly after World Recipe.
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
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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

  Future<void> _loadRepositoryRecipes() async {
    if (widget.initialRecipes != null) return;
    try {
      final repo = ref.read(recipeRepositoryProvider);
      final list = await repo.getRecipes();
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

  int _totalDurationSec(Map<String, dynamic> r) {
    final explicit = (r['totalTimeSeconds'] as num?)?.toInt();
    if (explicit != null && explicit > 0) return explicit;
    final steps = r['steps'] as List? ?? const [];
    var sum = 0;
    for (final s in steps) {
      if (s is Map) {
        sum += ((s['durationSeconds'] ?? s['timeSeconds'] ?? 30) as num).toInt();
      }
    }
    return sum > 0 ? sum : 180;
  }

  List<Map<String, dynamic>> get _filtered {
    return _allRecipes.where((r) {
      final id = (r['id'] as num?)?.toInt() ?? -1;
      final isCustom = r['isCustom'] == true || id >= 500;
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
      height: MediaQuery.of(context).size.height * 0.88,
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
                        'Cari resep World Champions, favorit, atau racikan Anda',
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

          // Results List
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Belum ada resep yang cocok dengan pencarian Anda.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final r = items[idx];
                      final title = (r['title'] ?? 'Manual Brew').toString();
                      final author = (r['author'] ?? 'Coffee Labs').toString();
                      final method = (r['method'] ?? r['category'] ?? 'V60').toString();
                      final dose = ((r['coffeeWeightGrams'] as num?) ?? 15).toInt();
                      final water = ((r['totalWaterWeightGrams'] as num?) ?? 225).toInt();
                      final temp = ((r['waterTempCelsius'] as num?) ?? 92).toInt();
                      final dur = _totalDurationSec(r);
                      final mm = (dur ~/ 60).toString().padLeft(2, '0');
                      final ss = (dur % 60).toString().padLeft(2, '0');
                      final stepsCount = (r['steps'] as List?)?.length ?? 3;
                      final isSel = widget.selectedTitle == title;

                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => Navigator.of(context).pop(r),
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSel
                                  ? AppTheme.primaryBrown
                                  : AppTheme.borderWarm,
                              width: isSel ? 1.6 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      method,
                                      style: const TextStyle(
                                        color: AppTheme.primaryBrown,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      author,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.textMuted,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  if (isSel)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppTheme.primaryBrown,
                                      size: 18,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppTheme.textDark,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${dose}g : ${water}ml · $temp°C · $stepsCount tahap · $mm:$ss',
                                style: const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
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
