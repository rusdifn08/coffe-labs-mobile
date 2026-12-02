import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../screens/dial_in_assistant_screen.dart';
import '../../../screens/four_six_calculator_screen.dart';
import '../../../services/language_service.dart';
import '../../../theme/app_theme.dart';
import '../../voice_recipe/domain/voice_recipe_models.dart';
import '../../voice_recipe/presentation/screens/voice_recipe_creator_sheet.dart';

Future<void> showCustomBrewsToolsSheet(
  BuildContext context, {
  required VoidCallback onOpenAddRecipe,
}) {
  final isEn = LanguageService.isEnglish;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => Container(
      decoration: const BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        24 + MediaQuery.of(ctx).viewPadding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.tune_rounded,
                  color: AppTheme.primaryBrown,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEn ? 'Precision Brew Tools' : 'Tools & Kalkulator Seduh',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      isEn
                          ? 'Calculators, Dial-In & Voice AI catalog tools'
                          : 'Kalkulator 4:6, Dial-In & Asisten Suara AI',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ToolsSheetItem(
            key: const Key('tools_sheet_46_btn'),
            icon: CupertinoIcons.timer,
            accentColor: const Color(0xFF9A3412),
            title: isEn ? '4:6 Method Calculator' : 'Kalkulator Metode 4:6',
            subtitle: isEn
                ? 'Tetsu Kasuya sweetness & acidity balance'
                : 'Atur rasio manis, asam, dan kekuatan seduhan',
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FourSixCalculatorScreen()),
              );
            },
          ),
          const SizedBox(height: 10),
          _ToolsSheetItem(
            key: const Key('tools_sheet_dialin_btn'),
            icon: CupertinoIcons.slider_horizontal_below_rectangle,
            accentColor: const Color(0xFF0369A1),
            title: isEn ? 'Espresso & Filter Dial-In' : 'Asisten Dial-In Kopi',
            subtitle: isEn
                ? 'Fix sour, bitter, or channeling shots quickly'
                : 'Diagnosa rasa asam, pahit & kalibrasi gilingan',
            onTap: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DialInAssistantScreen()),
              );
            },
          ),
          const SizedBox(height: 10),
          _ToolsSheetItem(
            key: const Key('tools_sheet_voice_analyze_btn'),
            icon: CupertinoIcons.waveform_path_ecg,
            accentColor: const Color(0xFFD97706),
            title: isEn ? 'Voice AI & Catalog Analyzer' : 'Voice AI & Analisis Resep',
            subtitle: isEn
                ? 'Search dominant acidity, beans, or generate recipe'
                : 'Cari rasa dominan, kopi tertentu & buat resep suara',
            onTap: () {
              Navigator.pop(ctx);
              showVoiceRecipeCreatorSheet(
                context,
                initialMode: VoiceCommandMode.searchAnalyze,
              );
            },
          ),
          const SizedBox(height: 10),
          _ToolsSheetItem(
            key: const Key('tools_sheet_add_manual_btn'),
            icon: Icons.add_circle_outline_rounded,
            accentColor: const Color(0xFF047857),
            title: isEn ? 'Create Recipe Manually' : 'Buat Resep Baru Manual',
            subtitle: isEn
                ? 'Open full recipe builder with step editor'
                : 'Buka editor lengkap dengan tahapan step presisi',
            onTap: () {
              Navigator.pop(ctx);
              onOpenAddRecipe();
            },
          ),
        ],
      ),
    ),
  );
}

class _ToolsSheetItem extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ToolsSheetItem({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.bgCream,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                CupertinoIcons.chevron_right,
                size: 16,
                color: AppTheme.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
