import 'package:flutter/material.dart';

class RecipeStepDraft {
  final TextEditingController titleCtrl;
  final TextEditingController durationCtrl;
  final TextEditingController waterCtrl;
  final TextEditingController instructionCtrl;

  /// True when loaded from a custom existing recipe or edited directly by user.
  /// When false, [syncSmartInstruction] keeps description synchronized with water & duration.
  bool isInstructionCustomized;

  RecipeStepDraft({
    String title = '',
    String duration = '35',
    String water = '50',
    String instruction = '',
    this.isInstructionCustomized = false,
  })  : titleCtrl = TextEditingController(text: title),
        durationCtrl = TextEditingController(text: duration),
        waterCtrl = TextEditingController(text: water),
        instructionCtrl = TextEditingController(text: instruction);

  static String buildSmartInstruction({
    required String title,
    required int waterMl,
    required int durationSec,
    required int cumulativeWaterMl,
    required int stepIndex,
    bool isLastStep = false,
  }) {
    if (waterMl <= 0) {
      return 'Biarkan fase ekstraksi / drawdown berjalan selama $durationSec detik (total air $cumulativeWaterMl ml).';
    }
    if (stepIndex == 0 || title.toLowerCase().contains('bloom')) {
      return 'Tuang $waterMl ml air melingkar untuk membasahi bubuk kopi selama $durationSec detik hingga target $cumulativeWaterMl ml.';
    }
    if (isLastStep) {
      return 'Tuang sisa $waterMl ml air perlahan di tengah selama $durationSec detik hingga total $cumulativeWaterMl ml lalu biarkan drawdown.';
    }
    return 'Tuang $waterMl ml air secara spiral perlahan selama $durationSec detik hingga mencapai total $cumulativeWaterMl ml.';
  }

  void syncSmartInstruction({
    required int cumulativeWaterMl,
    required int stepIndex,
    bool isLastStep = false,
    bool force = false,
  }) {
    if (!force && isInstructionCustomized) return;
    final waterMl = (int.tryParse(waterCtrl.text.trim()) ?? 0).clamp(0, 5000);
    final durationSec = (int.tryParse(durationCtrl.text.trim()) ?? 30).clamp(1, 3600);
    final nextText = buildSmartInstruction(
      title: titleCtrl.text.trim(),
      waterMl: waterMl,
      durationSec: durationSec,
      cumulativeWaterMl: cumulativeWaterMl,
      stepIndex: stepIndex,
      isLastStep: isLastStep,
    );
    if (instructionCtrl.text != nextText) {
      instructionCtrl.text = nextText;
    }
    if (force) {
      isInstructionCustomized = false;
    }
  }

  void dispose() {
    titleCtrl.dispose();
    durationCtrl.dispose();
    waterCtrl.dispose();
    instructionCtrl.dispose();
  }
}
