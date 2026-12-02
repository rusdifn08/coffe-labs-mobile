import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../data/method_brew_blueprint.dart';
import '../models/recipe_step_draft.dart';

class EditorStepCard extends StatelessWidget {
  final int index;
  final RecipeStepDraft step;
  final int stepWater;
  final int currentTarget;
  final VoidCallback onRemove;
  final MethodBrewBlueprint? blueprint;
  final VoidCallback? onWaterOrDurationChanged;
  final VoidCallback? onInstructionManualEdit;
  final VoidCallback? onResetSmartInstruction;

  const EditorStepCard({
    super.key,
    required this.index,
    required this.step,
    required this.stepWater,
    required this.currentTarget,
    required this.onRemove,
    this.blueprint,
    this.onWaterOrDurationChanged,
    this.onInstructionManualEdit,
    this.onResetSmartInstruction,
  });

  void _stepNumericValue(
    TextEditingController ctrl, {
    required int delta,
    required int min,
    required int max,
    required int fallback,
  }) {
    final current = int.tryParse(ctrl.text.trim()) ?? fallback;
    final next = (current + delta).clamp(min, max);
    ctrl.text = next.toString();
    ctrl.selection = TextSelection.collapsed(offset: ctrl.text.length);
    onWaterOrDurationChanged?.call();
  }

  String _resolveBadgeText(MethodBrewBlueprint bp) {
    if (step.durationInHours) {
      final h = int.tryParse(step.durationCtrl.text.trim()) ?? 16;
      return '$h Jam (Alarm)';
    }
    if (bp.style == EditorBrewStyle.espresso) {
      if (step.phaseType == 'extraction' && stepWater > 0) {
        return 'Yield: $stepWater g';
      }
      if (step.phaseType == 'steam_milk' && stepWater > 0) {
        return 'Susu: $stepWater ml';
      }
      if (stepWater > 0) {
        return '+$stepWater ml';
      }
      return '9-Bar Prep';
    }
    if (bp.autoSyncWaterFromSteps && stepWater > 0) {
      return 'Target: $currentTarget ml';
    }
    if (stepWater > 0) {
      return '$stepWater ${bp.liquidUnit}';
    }
    return '';
  }

  String _volumeLabel(MethodBrewBlueprint bp) {
    if (bp.style == EditorBrewStyle.espresso) {
      if (step.phaseType == 'extraction') return 'Target Yield (g)';
      if (step.phaseType == 'steam_milk') return 'Susu (ml)';
      return 'Bahan Cair (ml)';
    }
    if (bp.autoSyncWaterFromSteps) return 'Air (ml)';
    return 'Cairan (${bp.liquidUnit})';
  }

  @override
  Widget build(BuildContext context) {
    final bp = blueprint ?? MethodBrewBlueprint.forMethodId('hario_v60');
    final badgeText = _resolveBadgeText(bp);
    final isHours = step.durationInHours;
    final timeDelta = isHours ? 1 : 5;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.primaryBrown.withValues(alpha: 0.14),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Number badge + Step Title + Contextual Badge + Remove button
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: AppTheme.primaryBrown,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  step.titleCtrl.text.trim().isEmpty
                      ? 'Langkah ${index + 1}'
                      : step.titleCtrl.text.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              if (badgeText.isNotEmpty) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.accentAmber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badgeText,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryBrown,
                    ),
                  ),
                ),
              ],
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  CupertinoIcons.trash,
                  color: Colors.redAccent,
                  size: 18,
                ),
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Step Title Input
          TextFormField(
            controller: step.titleCtrl,
            validator: (value) {
              if ((value?.trim() ?? '').isEmpty) return 'Wajib diisi';
              return null;
            },
            onChanged: (_) => onWaterOrDurationChanged?.call(),
            decoration: InputDecoration(
              labelText: 'Nama Tahapan',
              labelStyle: const TextStyle(fontSize: 12.5),
              prefixIcon: const Icon(
                CupertinoIcons.pen,
                size: 17,
                color: AppTheme.primaryBrown,
              ),
              filled: true,
              fillColor: AppTheme.bgCream.withValues(alpha: 0.55),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: AppTheme.primaryBrown.withValues(alpha: 0.15),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: AppTheme.primaryBrown.withValues(alpha: 0.15),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // +/- 5 ml & +/- 5 detik (or -1 / +1 Jam for Cold Brew Steep) Stepper Row
          Row(
            children: [
              Expanded(
                child: _QuickStepFiveTile(
                  label: _volumeLabel(bp),
                  unit: bp.style == EditorBrewStyle.espresso &&
                          step.phaseType == 'extraction'
                      ? 'g'
                      : 'ml',
                  icon: CupertinoIcons.drop_fill,
                  controller: step.waterCtrl,
                  minusKey: Key('step_${index}_water_minus5'),
                  plusKey: Key('step_${index}_water_plus5'),
                  minusLabel: '-5',
                  plusLabel: '+5',
                  allowZero: true,
                  onMinus: () => _stepNumericValue(
                    step.waterCtrl,
                    delta: -5,
                    min: 0,
                    max: 3000,
                    fallback: 50,
                  ),
                  onPlus: () => _stepNumericValue(
                    step.waterCtrl,
                    delta: 5,
                    min: 0,
                    max: 3000,
                    fallback: 50,
                  ),
                  onTyped: onWaterOrDurationChanged,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickStepFiveTile(
                  label: isHours ? 'Durasi (Jam)' : 'Waktu (dtk)',
                  unit: isHours ? 'jam' : 'dtk',
                  icon: isHours
                      ? CupertinoIcons.moon_stars_fill
                      : CupertinoIcons.timer,
                  controller: step.durationCtrl,
                  minusKey: Key('step_${index}_time_minus5'),
                  plusKey: Key('step_${index}_time_plus5'),
                  minusLabel: isHours ? '-1' : '-5',
                  plusLabel: isHours ? '+1' : '+5',
                  allowZero: false,
                  onMinus: () => _stepNumericValue(
                    step.durationCtrl,
                    delta: -timeDelta,
                    min: isHours ? 1 : 5,
                    max: isHours ? 72 : 3600,
                    fallback: isHours ? 16 : 30,
                  ),
                  onPlus: () => _stepNumericValue(
                    step.durationCtrl,
                    delta: timeDelta,
                    min: isHours ? 1 : 5,
                    max: isHours ? 72 : 3600,
                    fallback: isHours ? 16 : 30,
                  ),
                  onTyped: onWaterOrDurationChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Smart 2-line Description Header & Field
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Deskripsi Langkah Seduh',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              if (step.isInstructionCustomized &&
                  onResetSmartInstruction != null)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: onResetSmartInstruction,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_fix_high_rounded,
                          size: 12,
                          color: AppTheme.primaryBrown,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Auto Deskripsi',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryBrown,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Auto Update',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            key: Key('step_${index}_instruction_field'),
            controller: step.instructionCtrl,
            minLines: 2,
            maxLines: 3,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: AppTheme.textDark,
            ),
            onChanged: (_) => onInstructionManualEdit?.call(),
            decoration: InputDecoration(
              hintText: 'Instruksi otomatis menyesuaikan metode, bahan & waktu...',
              hintStyle: const TextStyle(fontSize: 12),
              filled: true,
              fillColor: AppTheme.bgCream.withValues(alpha: 0.55),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: AppTheme.primaryBrown.withValues(alpha: 0.15),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: AppTheme.primaryBrown.withValues(alpha: 0.15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStepFiveTile extends StatelessWidget {
  final String label;
  final String unit;
  final IconData icon;
  final TextEditingController controller;
  final Key minusKey;
  final Key plusKey;
  final String minusLabel;
  final String plusLabel;
  final bool allowZero;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final VoidCallback? onTyped;

  const _QuickStepFiveTile({
    required this.label,
    required this.unit,
    required this.icon,
    required this.controller,
    required this.minusKey,
    required this.plusKey,
    required this.minusLabel,
    required this.plusLabel,
    required this.allowZero,
    required this.onMinus,
    required this.onPlus,
    this.onTyped,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppTheme.bgCream.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.primaryBrown.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: AppTheme.primaryBrown),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Material(
                color: AppTheme.primaryBrown,
                borderRadius: BorderRadius.circular(9),
                child: InkWell(
                  key: minusKey,
                  borderRadius: BorderRadius.circular(9),
                  onTap: onMinus,
                  child: SizedBox(
                    width: 30,
                    height: 32,
                    child: Center(
                      child: Text(
                        minusLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: TextFormField(
                  controller: controller,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                  validator: (value) {
                    final parsed = int.tryParse(value?.trim() ?? '');
                    if (parsed == null) return '!';
                    if (!allowZero && parsed <= 0) return '!';
                    if (allowZero && parsed < 0) return '!';
                    return null;
                  },
                  onChanged: (_) => onTyped?.call(),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    border: InputBorder.none,
                    suffixText: unit,
                    suffixStyle: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
              ),
              Material(
                color: AppTheme.primaryBrown,
                borderRadius: BorderRadius.circular(9),
                child: InkWell(
                  key: plusKey,
                  borderRadius: BorderRadius.circular(9),
                  onTap: onPlus,
                  child: SizedBox(
                    width: 30,
                    height: 32,
                    child: Center(
                      child: Text(
                        plusLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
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
