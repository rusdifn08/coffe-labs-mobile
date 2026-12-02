import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../data/brew_visual_catalog.dart';
import '../../../services/api_service.dart';
import '../../../shared/design_system/atoms/coffee_bean_icon.dart';
import '../../../utils/barista_utils.dart';
import '../../brew_methods/models/brew_method_item.dart';
import '../models/custom_recipe_card_theme.dart';
import 'custom_card_pattern_painter.dart';

class CustomRecipeProCard extends StatelessWidget {
  final Map<String, dynamic> rawRecipe;
  final VoidCallback onTap;
  final VoidCallback onBrewTap;
  final VoidCallback onEditTap;
  final VoidCallback onOpenActions;
  final bool isPreview;

  const CustomRecipeProCard({
    super.key,
    required this.rawRecipe,
    required this.onTap,
    required this.onBrewTap,
    required this.onEditTap,
    required this.onOpenActions,
    this.isPreview = false,
  });

  String _formatTime(int seconds) {
    if (seconds >= 3600) {
      final h = seconds ~/ 3600;
      return '${h}j';
    }
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  BrewMethodItem _matchMethodItem(String rawMethod, String rawCategory) {
    final needle = '${rawMethod.toLowerCase()} ${rawCategory.toLowerCase()}';
    for (final m in BrewMethodItem.allMethods) {
      if (needle.contains(m.title.toLowerCase()) ||
          needle.contains(m.titleId.toLowerCase()) ||
          needle.contains(m.filterKey.toLowerCase())) {
        return m;
      }
    }
    return BrewMethodItem.allMethods.firstWhere(
      (m) => m.id == 'hario_v60',
      orElse: () => BrewMethodItem.allMethods.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipe = ApiService.sanitizeRecipe(rawRecipe);
    final int id = (recipe['id'] as num?)?.toInt() ?? 1;
    final String title = (recipe['title'] ?? 'Resep Custom').toString();
    final String method = (recipe['method'] ?? 'Hario V60').toString();
    final String category = (recipe['category'] ?? 'V60').toString();
    final String beanName = (recipe['beanName'] ?? 'Arabika Nusantara').toString().split('(').first.trim();
    final int timeSec = (recipe['totalTimeSeconds'] as num?)?.toInt() ?? 130;
    final num coffee = (recipe['coffeeWeightGrams'] as num?) ?? 15;
    final num water = (recipe['totalWaterWeightGrams'] as num?) ?? 225;
    final num ice = (recipe['iceWeightGrams'] as num?) ?? 0;
    final int tempC = (recipe['waterTempCelsius'] as num?)?.toInt() ?? 92;
    final num totalLiquid = water + ice;
    final String ratio = '1:${(totalLiquid / (coffee > 0 ? coffee : 15)).toStringAsFixed(1)}';
    final int pourCount = BrewVisualCatalog.countPours(recipe);
    final String badgeText = (recipe['cardBadgeText'] ?? '').toString().trim();
    final String pattern = (recipe['cardPattern'] ?? 'waves').toString().trim();
    final CustomCardThemePreset theme = CustomCardThemePreset.resolveTheme(recipe);
    final BrewMethodItem matchedMethod = _matchMethodItem(method, category);

    final rawNotes = (recipe['tastingNotes'] ?? '').toString().split(',');
    final noteVisuals = rawNotes
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .take(3)
        .map((n) => BrewVisualCatalog.matchNote(n))
        .toList();

    final String grindShort = BaristaUtils.shortGrindLabel(recipe['grindSize']?.toString());

    return GestureDetector(
      key: isPreview ? null : Key('custom_recipe_card_$id'),
      behavior: HitTestBehavior.opaque,
      onTap: isPreview ? null : onTap,
      onLongPress: isPreview ? null : onOpenActions,
      child: Container(
        decoration: BoxDecoration(
          color: theme.surfaceColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: theme.borderColor, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: theme.gradientStart.withValues(alpha: theme.isDark ? 0.25 : 0.14),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Colorful Gradient Banner Header with 3D Brew Asset & Actions Menu
            SizedBox(
              height: 62,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [theme.gradientStart, theme.gradientEnd],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: CustomCardPatternPainter(pattern: pattern),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.14),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            matchedMethod.imageAsset,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Icon(
                              CupertinoIcons.flame_fill,
                              size: 20,
                              color: theme.accentColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                method,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10.5,
                                  letterSpacing: 0.1,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.35),
                                    width: 0.7,
                                  ),
                                ),
                                child: Text(
                                  badgeText.isNotEmpty ? badgeText : '$tempC°C · $grindShort',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Material(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: const CircleBorder(),
                          child: InkWell(
                            key: isPreview ? null : Key('custom_recipe_menu_$id'),
                            customBorder: const CircleBorder(),
                            onTap: isPreview ? null : onOpenActions,
                            child: const SizedBox(
                              width: 28,
                              height: 28,
                              child: Icon(
                                Icons.more_vert_rounded,
                                size: 17,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 2. Card Body: Title, Bean, Colorful Tasting Notes, Metrics, Brew + Edit
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 34,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.titleColor,
                            fontSize: 13,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        CoffeeBeanIcon(size: 10, color: theme.accentColor),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            beanName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: theme.subtitleColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),

                    // Colorful Tasting Note Icon Badges + Pour Count
                    SizedBox(
                      height: 24,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ...noteVisuals.map((nv) {
                              return Container(
                                width: 22,
                                height: 22,
                                margin: const EdgeInsets.only(right: 4),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: theme.isDark
                                      ? nv.color.withValues(alpha: 0.28)
                                      : nv.color.withValues(alpha: 0.16),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: nv.color.withValues(alpha: 0.65),
                                    width: 1.0,
                                  ),
                                ),
                                child: Text(nv.emoji, style: const TextStyle(fontSize: 11)),
                              );
                            }),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                              decoration: BoxDecoration(
                                color: theme.metricBgColor,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: theme.accentColor.withValues(alpha: 0.35),
                                  width: 0.7,
                                ),
                              ),
                              child: Text(
                                '${pourCount}x Pour',
                                style: TextStyle(
                                  color: theme.isDark ? theme.accentColor : theme.titleColor,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Colorful Metrics Chips
                    SizedBox(
                      height: 22,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _MetricPill(
                              icon: CupertinoIcons.circle_fill,
                              text: '${coffee}g',
                              bgColor: theme.isDark
                                  ? const Color(0xFF3E2723)
                                  : const Color(0xFFF6EFEA),
                              fgColor: theme.isDark
                                  ? const Color(0xFFF3D5B5)
                                  : const Color(0xFF6B3A19),
                            ),
                            const SizedBox(width: 4),
                            _MetricPill(
                              icon: ice > 0 ? CupertinoIcons.snow : CupertinoIcons.drop_fill,
                              text: ice > 0 ? '${water}g+$ice' : '${water}ml',
                              bgColor: theme.isDark
                                  ? const Color(0xFF10344A)
                                  : const Color(0xFFE6F4FE),
                              fgColor: theme.isDark
                                  ? const Color(0xFF7DD3FC)
                                  : const Color(0xFF0369A1),
                            ),
                            const SizedBox(width: 4),
                            _MetricPill(
                              icon: CupertinoIcons.timer,
                              text: '${_formatTime(timeSec)} · $ratio',
                              bgColor: theme.metricBgColor,
                              fgColor: theme.isDark ? theme.accentColor : theme.titleColor,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const Spacer(),

                    // Bottom Action Bar: Prominent Brew CTA + Dedicated Edit Pencil Button
                    SizedBox(
                      height: 32,
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: isPreview ? null : onBrewTap,
                              icon: Icon(
                                CupertinoIcons.play_arrow_solid,
                                size: 12,
                                color: theme.isDark ? const Color(0xFF1D1410) : Colors.white,
                              ),
                              label: Text(
                                'Brew',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: theme.isDark ? const Color(0xFF1D1410) : Colors.white,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.accentColor,
                                disabledBackgroundColor: theme.accentColor,
                                padding: EdgeInsets.zero,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Material(
                            color: theme.metricBgColor,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              key: isPreview ? null : Key('custom_recipe_edit_$id'),
                              borderRadius: BorderRadius.circular(10),
                              onTap: isPreview ? null : onEditTap,
                              child: Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: theme.accentColor.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Icon(
                                  CupertinoIcons.pencil,
                                  size: 15,
                                  color: theme.accentColor,
                                ),
                              ),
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
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color bgColor;
  final Color fgColor;

  const _MetricPill({
    required this.icon,
    required this.text,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 9, color: fgColor),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(
              color: fgColor,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
