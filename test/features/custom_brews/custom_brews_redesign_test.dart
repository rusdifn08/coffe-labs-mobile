import 'package:coffee_hub_mobile/screens/brew_selection_screen.dart';
import 'package:coffee_hub_mobile/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiService.clearMemoryCache();
  });

  group('Custom Brews Redesign & Theme Customization', () {
    testWidgets(
      'Empty BrewSelectionScreen hides inline calculators, uses 3-line header menu + floating dock without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: BrewSelectionScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belum Ada Resep Custom'), findsOneWidget);
        expect(find.text('Buka Kalkulator Metode 4:6'), findsNothing);
        expect(find.text('Asisten Dial-In Kopi'), findsNothing);
        expect(find.text('New Recipe'), findsNothing);

        expect(find.byKey(const Key('brew_selection_voice_ai_btn')), findsOneWidget);
        expect(find.byKey(const Key('brew_selection_add_btn')), findsOneWidget);
        expect(find.byKey(const Key('brew_selection_tools_menu_btn')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('brew_selection_tools_menu_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Kalkulator Metode 4:6'), findsOneWidget);
        expect(find.text('Asisten Dial-In Kopi'), findsOneWidget);
        expect(find.text('Voice AI & Analisis Resep'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Populated BrewSelectionScreen renders colorful pro card, actions menu & live theme customizer cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final created = await ApiService.createRecipe({
          'title': 'Panama Geisha Floral V60',
          'author': 'Barista Test',
          'beanName': 'Panama Boquete Geisha',
          'method': 'Hario V60',
          'category': 'V60',
          'grindSize': 'Medium-Fine',
          'tastingNotes': 'Jasmine, Bergamot, Strawberry',
          'coffeeWeightGrams': 15,
          'totalWaterWeightGrams': 225,
          'waterTempCelsius': 92,
          'totalTimeSeconds': 140,
          'steps': [
            {
              'stepOrder': 1,
              'title': 'Blooming',
              'durationSeconds': 40,
              'waterAddedGrams': 45,
            },
            {
              'stepOrder': 2,
              'title': 'Pour 2',
              'durationSeconds': 100,
              'waterAddedGrams': 180,
            },
          ],
        });
        final recipeId = created['id'] as int;

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: BrewSelectionScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(Key('custom_recipe_card_$recipeId')), findsOneWidget);
        expect(find.byKey(Key('custom_recipe_edit_$recipeId')), findsOneWidget);
        expect(find.text('Panama Geisha Floral V60'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(Key('custom_recipe_menu_$recipeId')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('recipe_action_edit')), findsOneWidget);
        expect(find.byKey(const Key('recipe_action_customize')), findsOneWidget);
        expect(find.byKey(const Key('recipe_action_duplicate')), findsOneWidget);
        expect(find.byKey(const Key('recipe_action_delete')), findsOneWidget);

        await tester.tap(find.byKey(const Key('recipe_action_customize')));
        await tester.pumpAndSettle();

        expect(find.text('Kustomisasi Tema Kartu Resep'), findsOneWidget);
        await tester.tap(find.byKey(const Key('theme_swatch_berry_velvet')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('save_card_theme_btn')));
        await tester.tap(find.byKey(const Key('save_card_theme_btn')));
        await tester.pumpAndSettle();

        final recipesAfter = await ApiService.getRecipes(forceRefresh: true);
        final updated = recipesAfter.firstWhere((r) => r['id'] == recipeId);
        expect(updated['cardThemeId'], 'berry_velvet');
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'ApiService.updateRecipe updates recipe in-place preserving ID and custom card styles',
      () async {
        final created = await ApiService.createRecipe({
          'title': 'Original V60',
          'method': 'Hario V60',
          'category': 'V60',
          'beanName': 'Aceh Gayo Wine',
          'tastingNotes': 'Berry, Winey',
          'coffeeWeightGrams': 15,
          'totalWaterWeightGrams': 225,
          'totalTimeSeconds': 150,
          'steps': [
            {
              'stepOrder': 1,
              'title': 'Bloom',
              'durationSeconds': 35,
              'waterAddedGrams': 45,
            },
          ],
        });
        final id = created['id'] as int;

        final updated = await ApiService.updateRecipe(id, {
          ...created,
          'title': 'Updated V60 Competition',
          'coffeeWeightGrams': 16,
          'cardThemeId': 'espresso_noir',
          'cardBadgeText': 'Signature',
          'cardPattern': 'rings',
        });

        expect(updated['id'], id);
        expect(updated['title'], 'Updated V60 Competition');
        expect(updated['coffeeWeightGrams'], 16);
        expect(updated['cardThemeId'], 'espresso_noir');
        expect(updated['cardBadgeText'], 'Signature');
        expect(updated['cardPattern'], 'rings');

        final allCustom = (await ApiService.getRecipes(forceRefresh: true))
            .where((r) => r['isCustom'] == true && r['id'] == id)
            .toList();
        expect(allCustom.length, 1);
      },
    );
  });
}
