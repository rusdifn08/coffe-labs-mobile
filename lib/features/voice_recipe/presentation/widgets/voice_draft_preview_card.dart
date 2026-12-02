import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/voice_recipe_models.dart';

class VoiceDraftPreviewCard extends StatelessWidget {
  final VoiceRecipeDraft draft;
  final bool isSaving;
  final VoidCallback onMinusDose;
  final VoidCallback onPlusDose;
  final VoidCallback onMinusTemp;
  final VoidCallback onPlusTemp;
  final void Function(int idx, double deltaMl) onStepWater;
  final void Function(int idx, int deltaSec) onStepDuration;
  final VoidCallback? onApplyToEditor;
  final VoidCallback onSaveRecipe;
  final VoidCallback onStartBrew;

  const VoiceDraftPreviewCard({
    super.key,
    required this.draft,
    required this.isSaving,
    required this.onMinusDose,
    required this.onPlusDose,
    required this.onMinusTemp,
    required this.onPlusTemp,
    required this.onStepWater,
    required this.onStepDuration,
    this.onApplyToEditor,
    required this.onSaveRecipe,
    required this.onStartBrew,
  });

  String _fmtSec(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Widget _assumedTag() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.accentAmber.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        '✨ Diisi AI',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.bold,
          color: Color(0xFF92400E),
        ),
      ),
    );
  }

  Widget _stepper({
    required String label,
    required String value,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
    bool isAssumed = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isAssumed
            ? AppTheme.accentAmber.withValues(alpha: 0.08)
            : AppTheme.bgCream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isAssumed
              ? AppTheme.accentAmber.withValues(alpha: 0.45)
              : AppTheme.primaryBrown.withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
              if (isAssumed) _assumedTag(),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _miniBtn(Icons.remove_rounded, onMinus),
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              _miniBtn(Icons.add_rounded, onPlus),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppTheme.primaryBrown.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 15, color: AppTheme.primaryBrown),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primaryBrown.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  CupertinoIcons.sparkles,
                  size: 18,
                  color: AppTheme.primaryBrown,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      draft.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      '${draft.methodDisplayName} • ${draft.beanName} (${draft.beanProcess})',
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
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _stepper(
                  label: 'Dosis Kopi',
                  value: '${draft.coffeeDoseG.toStringAsFixed(1)} g',
                  onMinus: onMinusDose,
                  onPlus: onPlusDose,
                  isAssumed: draft.assumedFields.contains('coffee_dose_g'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _stepper(
                  label: 'Suhu Air',
                  value: '${draft.primaryTempC}°C',
                  onMinus: onMinusTemp,
                  onPlus: onPlusTemp,
                  isAssumed: draft.assumedFields.contains('primary_temp_c'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.bgCream,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Total ${draft.waterTotalMl.toStringAsFixed(0)} ml • Rasio 1:${draft.brewRatio.toStringAsFixed(1)} • ${_fmtSec(draft.targetDurationSec)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryBrown,
                    ),
                  ),
                ),
                if (draft.assumedFields.contains('target_grind_microns')) ...[
                  const SizedBox(width: 6),
                  _assumedTag(),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            draft.translatedGrinderPill != null
                ? '⚙️ ${draft.grindLabel} (${draft.targetGrindMicrons} µm) → ${draft.translatedGrinderPill}'
                : '⚙️ Gilingan: ${draft.grindLabel} (${draft.targetGrindMicrons} µm)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5, color: AppTheme.textDark),
          ),
          const SizedBox(height: 10),
          const Text(
            'Tahapan Tuang (Quick-Edit ±5 ml / ±5 dtk):',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < draft.pourSteps.length; i++) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.bgCream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${i + 1}. ${_fmtSec(draft.pourSteps[i].startSec)}–${_fmtSec(draft.pourSteps[i].endSec)} • ${draft.pourSteps[i].title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ),
                      Text(
                        'Total ${draft.pourSteps[i].cumulativeMl.toStringAsFixed(0)}ml',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryBrown,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _miniBtn(Icons.remove, () => onStepWater(i, -5)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '+${draft.pourSteps[i].pourMl.toStringAsFixed(0)}ml',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                      _miniBtn(Icons.add, () => onStepWater(i, 5)),
                      const Spacer(),
                      _miniBtn(Icons.remove, () => onStepDuration(i, -5)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '${draft.pourSteps[i].durationSec}d',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                      _miniBtn(Icons.add, () => onStepDuration(i, 5)),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (onApplyToEditor != null) ...[
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentAmber,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: onApplyToEditor,
              icon: const Icon(CupertinoIcons.doc_text_fill, size: 17),
              label: const Text(
                'Isi Otomatis ke Form Pembuatan Resep',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryBrown,
                    side: const BorderSide(color: AppTheme.primaryBrown),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: isSaving ? null : onSaveRecipe,
                  icon: const Icon(CupertinoIcons.bookmark_fill, size: 16),
                  label: Text(
                    isSaving ? 'Menyimpan...' : 'Simpan Resep',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBrown,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: onStartBrew,
                  icon: const Icon(CupertinoIcons.play_fill, size: 16),
                  label: const Text(
                    'Mulai Seduh',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
