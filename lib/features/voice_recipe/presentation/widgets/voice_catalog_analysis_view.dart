import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../screens/brew_timer_screen.dart';
import '../../../../screens/recipe_detail_screen.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/voice_recipe_models.dart';

class VoiceCatalogAnalysisView extends StatelessWidget {
  final RecipeCatalogAnalyticsSummary summary;

  const VoiceCatalogAnalysisView({super.key, required this.summary});

  Widget _statPill(String label, String val, Color tint) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            val,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: tint,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.primaryBrown.withValues(alpha: 0.16),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    CupertinoIcons.chart_bar_alt_fill,
                    size: 18,
                    color: AppTheme.primaryBrown,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Analisis ${summary.totalAnalyzed} Resep Katalog (${summary.matchedCount} cocok)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                summary.insightHeadline,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.primaryBrown,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _statPill('Dominan Asam', '${summary.highAcidityCount}', const Color(0xFFD97706)),
                  _statPill('Manis', '${summary.highSweetnessCount}', const Color(0xFFDB2777)),
                  _statPill('Body Tebal', '${summary.heavyBodyCount}', AppTheme.primaryBrown),
                  _statPill('Clean/Floral', '${summary.cleanFloralCount}', const Color(0xFF059669)),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Rata-rata Katalog: Rasio 1:${summary.avgRatio} • Suhu ${summary.avgTempC.toStringAsFixed(0)}°C • ${(summary.avgDurationSec ~/ 60)}m ${summary.avgDurationSec % 60}d',
                style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
              ),
              if (summary.topBeans.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: summary.topBeans
                      .map(
                        (b) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.bgCream,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '☕ ${b.key} (${b.value})',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (summary.matches.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceWhite,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'Belum ada resep yang sangat spesifik dengan kata kunci ini. Coba sebutkan rasa (asam/manis/body tebal), metode (V60/Espresso), atau biji kopi (Gayo Wine/Ethiopia/Kintamani).',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          )
        else
          for (final item in summary.matches) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.primaryBrown.withValues(alpha: 0.14),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (item.recipe['title'] ?? 'Resep').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF059669).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${item.scorePercent}% Cocok',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF059669),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.profile.methodLabel} • ${item.profile.beanLabel} • 1:${item.profile.brewRatio}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: item.reasons
                        .map(
                          (rs) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.bgCream,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              rs,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryBrown,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryBrown,
                            side: const BorderSide(color: AppTheme.primaryBrown),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    RecipeDetailScreen(recipeData: item.recipe),
                              ),
                            );
                          },
                          child: const Text(
                            'Lihat Detail',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryBrown,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    BrewTimerScreen(recipeData: item.recipe),
                              ),
                            );
                          },
                          child: const Text(
                            '▶ Seduh',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
      ],
    );
  }
}
