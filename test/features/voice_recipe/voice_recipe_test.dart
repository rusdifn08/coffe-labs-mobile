import 'package:coffee_hub_mobile/features/voice_recipe/data/services/recipe_catalog_analyzer_service.dart';
import 'package:coffee_hub_mobile/features/voice_recipe/domain/voice_recipe_models.dart';
import 'package:coffee_hub_mobile/features/voice_recipe/presentation/screens/voice_recipe_creator_sheet.dart';
import 'package:coffee_hub_mobile/screens/add_recipe_screen.dart';
import 'package:coffee_hub_mobile/screens/brew_selection_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RecipeCatalogAnalyzerService Unit Tests', () {
    final sampleRecipes = <Map<String, dynamic>>[
      {
        'id': 1,
        'title': 'Ethiopia Guji Citrus V60',
        'method': 'Hario V60',
        'category': 'V60',
        'beanName': 'Ethiopia Guji (Washed)',
        'tastingNotes': 'Lemon, Bergamot, Jasmine, Bright Acidity',
        'waterTempCelsius': 93,
        'coffeeWeightGrams': 15,
        'totalWaterWeightGrams': 240,
        'totalTimeSeconds': 155,
      },
      {
        'id': 2,
        'title': 'Aceh Gayo Wine Sweet Pour',
        'method': 'Origami Dripper',
        'category': 'Origami',
        'beanName': 'Aceh Gayo Wine (Wine Process)',
        'tastingNotes': 'Strawberry, Winey, Brown Sugar',
        'waterTempCelsius': 90,
        'coffeeWeightGrams': 15,
        'totalWaterWeightGrams': 225,
        'totalTimeSeconds': 150,
      },
      {
        'id': 3,
        'title': 'Sumatra Mandailing Espresso 9-Bar',
        'method': 'Espresso',
        'category': 'Espresso',
        'beanName': 'Sumatra Mandailing (Wet Hulled)',
        'tastingNotes': 'Dark Chocolate, Bold Body, Creamy Caramel',
        'waterTempCelsius': 93,
        'coffeeWeightGrams': 18,
        'totalWaterWeightGrams': 36,
        'totalTimeSeconds': 28,
      },
    ];

    test('Matches acidic recipes on "dominan asam" & summarizes full catalog', () {
      final summary = RecipeCatalogAnalyzerService.analyzeAndMatch(
        rawRecipes: sampleRecipes,
        transcript: 'cari resep yang dominan asam segar',
      );
      expect(summary.totalAnalyzed, 3);
      expect(summary.highAcidityCount, greaterThanOrEqualTo(1));
      expect(summary.matches, isNotEmpty);
      expect(summary.matches.first.recipe['id'], 1);
      expect(summary.matches.first.profile.acidityScore, greaterThanOrEqualTo(75));
    });

    test('Matches Gayo Wine bean recipes and heavy Espresso body queries', () {
      final gayo = RecipeCatalogAnalyzerService.analyzeAndMatch(
        rawRecipes: sampleRecipes,
        transcript: 'resep yang pakai kopi gayo wine manis',
      );
      expect(gayo.matches.first.recipe['id'], 2);

      final esp = RecipeCatalogAnalyzerService.analyzeAndMatch(
        rawRecipes: sampleRecipes,
        transcript: 'cari espresso body tebal coklat',
      );
      expect(esp.matches.first.recipe['id'], 3);
    });
  });

  group('VoiceRecipeDraft Quick-Edit Math', () {
    test('recalculateSteps updates cumulative ml, ratio, and duration cleanly', () {
      const draft = VoiceRecipeDraft(
        cleanedTranscript: 'V60 15g',
        title: 'V60 Test',
        methodId: 'hario_v60',
        methodDisplayName: 'Hario V60',
        archetype: 'POUR_OVER',
        beanName: 'Aceh Gayo Wine',
        beanOrigin: 'Aceh',
        beanProcess: 'Wine Process',
        tastingNotes: ['Berry'],
        coffeeDoseG: 15,
        waterTotalMl: 225,
        brewRatio: 15.0,
        primaryTempC: 90,
        targetGrindMicrons: 650,
        grindLabel: 'Medium-Fine',
        targetDurationSec: 150,
        pourSteps: [
          VoicePourStepDraft(
            stepNum: 1,
            title: 'Blooming',
            startSec: 0,
            endSec: 40,
            durationSec: 40,
            pourMl: 45,
            cumulativeMl: 45,
            technique: 'Spiral',
            instructionId: 'Bloom 45 ml',
          ),
          VoicePourStepDraft(
            stepNum: 2,
            title: 'Pour 2',
            startSec: 40,
            endSec: 150,
            durationSec: 110,
            pourMl: 180,
            cumulativeMl: 225,
            technique: 'Circular',
            instructionId: 'Pour 180 ml',
          ),
        ],
        notes: 'Test',
      );

      final updated = draft.recalculateSteps([
        draft.pourSteps[0].copyWith(pourMl: 50, durationSec: 45),
        draft.pourSteps[1].copyWith(pourMl: 190, durationSec: 105),
      ]);
      expect(updated.waterTotalMl, 240);
      expect(updated.brewRatio, 16.0);
      expect(updated.pourSteps[1].startSec, 45);
      expect(updated.pourSteps[1].endSec, 150);
      expect(updated.toLegacyRecipeMap()['totalWaterWeightGrams'], 240);
    });
  });

  group('Voice UI & Screen Entry Points (360x780 Zero-Overflow)', () {
    testWidgets(
        'VoiceRecipeCreatorSheet creates recipe + switches to Search/Analyze cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: VoiceRecipeCreatorSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('voice_text_command_input')),
        'V60 Gayo Wine 15 gram rasio 1 banding 15 blooming 45g',
      );
      await tester.tap(find.byKey(const Key('voice_text_submit_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('✨ Diisi AI'), findsWidgets);
      expect(find.textContaining('Hario V60'), findsWidgets);

      await tester.tap(find.byKey(const Key('voice_mode_search_tab')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('voice_text_command_input')),
        'cari resep yang dominan asam',
      );
      await tester.tap(find.byKey(const Key('voice_text_submit_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Resep Katalog'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'AddRecipeScreen & BrewSelectionScreen render Voice buttons without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: AddRecipeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('editor_voice_ai_appbar_btn')), findsOneWidget);
      expect(find.byKey(const Key('editor_voice_ai_banner_btn')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: BrewSelectionScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('brew_selection_voice_ai_btn')), findsOneWidget);
      expect(find.byKey(const Key('brew_selection_add_btn')), findsOneWidget);
      expect(find.byKey(const Key('brew_selection_tools_menu_btn')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
