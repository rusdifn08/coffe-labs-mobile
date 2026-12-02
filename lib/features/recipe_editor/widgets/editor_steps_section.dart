import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../data/method_brew_blueprint.dart';
import '../models/recipe_step_draft.dart';
import 'editor_step_card.dart';

class EditorStepsSection extends StatelessWidget {
  final List<RecipeStepDraft> steps;
  final bool autoSyncWater;
  final MethodBrewBlueprint? blueprint;
  final VoidCallback onAddStep;
  final ValueChanged<int> onRemoveStep;
  final ValueChanged<bool?> onAutoSyncChanged;
  final VoidCallback? onStepsDataChanged;
  final ValueChanged<int>? onStepInstructionManualEdit;
  final ValueChanged<int>? onStepResetSmartInstruction;

  const EditorStepsSection({
    super.key,
    required this.steps,
    required this.autoSyncWater,
    this.blueprint,
    required this.onAddStep,
    required this.onRemoveStep,
    required this.onAutoSyncChanged,
    this.onStepsDataChanged,
    this.onStepInstructionManualEdit,
    this.onStepResetSmartInstruction,
  });

  @override
  Widget build(BuildContext context) {
    final bp = blueprint ?? MethodBrewBlueprint.forMethodId('hario_v60');
    var runningWater = 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6.0),
                child: Text(
                  bp.sectionStepsTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
            ),
            TextButton.icon(
              key: const Key('editor_add_step_btn'),
              onPressed: onAddStep,
              icon: const Icon(
                CupertinoIcons.add_circled_solid,
                color: AppTheme.primaryBrown,
              ),
              label: const Text(
                'Tambah Step',
                style: TextStyle(
                  color: AppTheme.primaryBrown,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        if (bp.autoSyncWaterFromSteps)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Checkbox(
                  value: autoSyncWater,
                  activeColor: AppTheme.primaryBrown,
                  onChanged: onAutoSyncChanged,
                ),
                const Expanded(
                  child: Text(
                    'Otomatis jumlahkan air step ke total air & deskripsi pintar',
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Alur step disesuaikan otomatis dengan arsitektur ${bp.architectureBadge}.',
              style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
            ),
          ),
        ...List.generate(steps.length, (index) {
          final step = steps[index];
          final stepWater = int.tryParse(step.waterCtrl.text.trim()) ?? 0;
          runningWater += stepWater;
          final currentTarget = runningWater;

          return EditorStepCard(
            index: index,
            step: step,
            stepWater: stepWater,
            currentTarget: currentTarget,
            blueprint: bp,
            onRemove: () => onRemoveStep(index),
            onWaterOrDurationChanged: onStepsDataChanged,
            onInstructionManualEdit: onStepInstructionManualEdit != null
                ? () => onStepInstructionManualEdit!(index)
                : null,
            onResetSmartInstruction: onStepResetSmartInstruction != null
                ? () => onStepResetSmartInstruction!(index)
                : null,
          );
        }),
      ],
    );
  }
}
