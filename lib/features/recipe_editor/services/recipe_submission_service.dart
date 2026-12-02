import 'package:flutter/material.dart';

import '../../../../services/api_service.dart';
import '../../../../services/profile_service.dart';
import '../../../../theme/app_theme.dart';
import '../data/method_brew_blueprint.dart';
import '../models/recipe_editor_controllers.dart';
import '../models/recipe_ingredient_draft.dart';
import '../models/recipe_step_draft.dart';

class RecipeSubmissionService {
  static Future<bool> submitRecipe({
    required BuildContext context,
    required List<RecipeStepDraft> steps,
    required String selectedCategory,
    required bool isIcedMethod,
    required RecipeEditorControllers controllers,
    MethodBrewBlueprint? blueprint,
    List<RecipeIngredientDraft> extraIngredients = const [],
    int? editingRecipeId,
    String? cardThemeId,
    String? cardBadgeText,
    String? cardPattern,
    String? originalCreatedAt,
  }) async {
    if (steps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan minimal 1 step seduh!')),
      );
      return false;
    }

    try {
      final bp = blueprint ?? MethodBrewBlueprint.forMethodId('hario_v60');
      var totalTime = 0;
      var cumulativeWater = 0;
      final List<Map<String, dynamic>> parsedSteps = [];

      for (int i = 0; i < steps.length; i++) {
        final s = steps[i];
        final time = s.effectiveDurationSeconds;
        final water =
            (int.tryParse(s.waterCtrl.text.trim()) ?? 0).clamp(0, 5000);
        totalTime += time;
        cumulativeWater += water;

        final rawTitle = s.titleCtrl.text.trim();
        final stepTitle = rawTitle.isEmpty ? 'Step ${i + 1}' : rawTitle;
        final rawInstruction = s.instructionCtrl.text.trim();
        final instruction = rawInstruction.isNotEmpty
            ? rawInstruction
            : RecipeStepDraft.buildSmartInstruction(
                title: stepTitle,
                waterMl: water,
                durationSec: s.durationInHours
                    ? (int.tryParse(s.durationCtrl.text.trim()) ?? 16)
                    : time,
                cumulativeWaterMl: cumulativeWater,
                stepIndex: i,
                isLastStep: i == steps.length - 1,
                style: bp.style,
                coffeeDoseG:
                    num.tryParse(controllers.coffee.text.trim())?.toDouble() ??
                        15.0,
                waterTempC:
                    num.tryParse(controllers.temp.text.trim())?.toDouble() ??
                        92.0,
                phaseType: s.phaseType,
                durationInHours: s.durationInHours,
              );

        parsedSteps.add({
          'stepOrder': i + 1,
          'title': stepTitle,
          'durationSeconds': time,
          'waterAddedGrams': water,
          'timeSeconds': time,
          'waterGrams': water,
          'cumulativeWaterGrams': cumulativeWater,
          'instruction': instruction,
        });
      }

      final coffeeGrams =
          (num.tryParse(controllers.coffee.text.trim()) ?? 15).clamp(1, 500);
      final inputWater = int.tryParse(controllers.water.text.trim()) ?? 0;
      final totalWaterGrams = inputWater > 0
          ? inputWater
          : (cumulativeWater > 0 ? cumulativeWater : 225);
      final iceGrams = isIcedMethod
          ? (int.tryParse(controllers.ice.text.trim()) ?? 90).clamp(0, 2000)
          : 0;
      final tempCelsius =
          (int.tryParse(controllers.temp.text.trim()) ?? 92).clamp(2, 100);

      final titleText = controllers.title.text.trim().isEmpty
          ? 'Resep $selectedCategory Saya'
          : controllers.title.text.trim();
      final authorText = controllers.author.text.trim().isEmpty
          ? 'Barista 🇮🇩'
          : controllers.author.text.trim();
      final beanText = controllers.bean.text.trim().isEmpty
          ? 'Arabika Nusantara Single Origin'
          : controllers.bean.text.trim();
      final methodText = controllers.method.text.trim().isEmpty
          ? selectedCategory
          : controllers.method.text.trim();
      final grindText = controllers.grind.text.trim().isEmpty
          ? bp.recommendedGrindPreset
          : controllers.grind.text.trim();
      final tastingText = controllers.tasting.text.trim().isEmpty
          ? 'Sweet, Balanced, Clean Finish'
          : controllers.tasting.text.trim();
      final descText = controllers.desc.text.trim().isEmpty
          ? 'Resep ${bp.architectureBadge} ($methodText) pada suhu $tempCelsius°C dengan gilingan $grindText.'
          : controllers.desc.text.trim();

      final userAvatar = await ProfileService.getUserImagePath();

      // Build explicit ingredients payload combining core coffee + core liquid + custom/method extras
      final ingredientsPayload = <Map<String, dynamic>>[
        {
          'name': 'Biji Kopi ($beanText)',
          'amount': '${coffeeGrams}g ($grindText)',
          'role': bp.style == EditorBrewStyle.espresso
              ? 'Espresso Base'
              : 'Kopi Utama',
          'icon': 'coffee_beans',
        },
        {
          'name': bp.style == EditorBrewStyle.espresso
              ? 'Hasil Ekstraksi Espresso 9-Bar'
              : (bp.style == EditorBrewStyle.coldBrew
                  ? 'Air Dingin / Mineral ($tempCelsius°C)'
                  : 'Air Seduh ($tempCelsius°C)'),
          'amount': '$totalWaterGrams ${bp.liquidUnit}',
          'role': bp.liquidLabel,
          'icon': 'water',
        },
        for (final extra in extraIngredients) extra.toPayloadJson(),
      ];

      final Map<String, dynamic> payload = {
        'title': titleText,
        'author': authorText,
        'coverImageUrl': userAvatar,
        'authorAvatarUrl': userAvatar,
        'authorImageUrl': userAvatar,
        'beanName': beanText,
        'grindSize': grindText,
        'method': methodText,
        'category': selectedCategory,
        'waterTempCelsius': tempCelsius,
        'coffeeWeightGrams': coffeeGrams,
        'totalWaterWeightGrams': totalWaterGrams,
        'iceWeightGrams': iceGrams,
        'waterPpm': bp.style == EditorBrewStyle.espresso ? '100-130 ppm' : '75 ppm',
        'tastingNotes': tastingText,
        'totalTimeSeconds': totalTime,
        'description': descText,
        'isCustom': true,
        'cardThemeId': cardThemeId ?? '',
        'cardBadgeText': cardBadgeText ?? '',
        'cardPattern': (cardPattern ?? '').trim().isNotEmpty ? cardPattern : 'waves',
        if (originalCreatedAt != null && originalCreatedAt.trim().isNotEmpty)
          'createdAt': originalCreatedAt,
        'ingredients': ingredientsPayload,
        'steps': parsedSteps,
      };

      final isUpdate = editingRecipeId != null && editingRecipeId > 0;
      if (isUpdate) {
        await ApiService.updateRecipe(editingRecipeId, payload);
      } else {
        await ApiService.createRecipe(payload);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isUpdate
                  ? 'Perubahan resep berhasil disimpan!'
                  : 'Resep berhasil disimpan & siap digunakan!',
            ),
            backgroundColor: AppTheme.primaryBrown,
          ),
        );
        Navigator.pop(context, true);
      }
      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan resep: $e')),
        );
      }
      return false;
    }
  }
}
