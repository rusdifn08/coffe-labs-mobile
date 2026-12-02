import 'package:coffee_hub_mobile/data/brew_visual_catalog.dart';
import 'package:coffee_hub_mobile/features/brew_methods/models/brew_method_item.dart';
import 'package:coffee_hub_mobile/features/multi_method_brewing/domain/brew_archetype.dart';
import 'package:coffee_hub_mobile/features/recipe_editor/data/method_brew_blueprint.dart';
import 'package:coffee_hub_mobile/features/recipe_editor/data/recipe_editor_templates.dart';
import 'package:coffee_hub_mobile/features/recipe_editor/models/recipe_step_draft.dart';
import 'package:coffee_hub_mobile/features/recipe_editor/widgets/editor_bean_notes_section.dart';
import 'package:coffee_hub_mobile/features/recipe_editor/widgets/editor_bean_selector_modal.dart';
import 'package:coffee_hub_mobile/screens/add_recipe_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RecipeStepDraft Smart Instruction & Grind Presets Unit Tests', () {
    test('Supports 6 Grind Size presets including Coarse+ micron clicks', () {
      final labels =
          RecipeEditorTemplates.grindPresets.map((e) => e['label']).toList();
      expect(labels, [
        'Fine',
        'Medium-Fine',
        'Medium',
        'Medium-Coarse',
        'Coarse',
        'Coarse+',
      ]);

      final grinder = BrewVisualCatalog.grinderModels.first;
      expect(
        grinder.getClicksForPreset('Coarse+'),
        greaterThanOrEqualTo(grinder.coarseClick),
      );
    });

    test('Smart description reacts to water ml & time sec updates unless customized', () {
      final step = RecipeStepDraft(
        title: 'Bloom',
        duration: '40',
        water: '50',
      );
      step.syncSmartInstruction(
        cumulativeWaterMl: 50,
        stepIndex: 0,
        isLastStep: false,
      );
      expect(step.instructionCtrl.text, contains('50 ml'));
      expect(step.instructionCtrl.text, contains('40 detik'));

      step.waterCtrl.text = '65';
      step.durationCtrl.text = '45';
      step.syncSmartInstruction(
        cumulativeWaterMl: 65,
        stepIndex: 0,
        isLastStep: false,
      );
      expect(step.instructionCtrl.text, contains('65 ml'));
      expect(step.instructionCtrl.text, contains('45 detik'));

      step.isInstructionCustomized = true;
      step.instructionCtrl.text = 'Custom barista swirl instruction';
      step.waterCtrl.text = '70';
      step.syncSmartInstruction(
        cumulativeWaterMl: 70,
        stepIndex: 0,
        isLastStep: false,
      );
      expect(step.instructionCtrl.text, 'Custom barista swirl instruction');
      step.dispose();
    });
  });

  group('AddRecipeScreen Redesigned UX Tests (360x780)', () {
    testWidgets(
        'Removes quick templates, shows 3D method slots + More modal, selected bean card, icon-only selected notes, 6 grind cards & +5/-5 steppers cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(home: AddRecipeScreen()),
      );
      await tester.pumpAndSettle();

      Future<void> scrollTo(Finder finder) async {
        await tester.scrollUntilVisible(
          finder,
          260,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
      }

      Future<void> scrollToAndTap(Finder finder) async {
        await scrollTo(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      // 1. Quick Templates completely removed & sections renumbered 1..5
      expect(find.textContaining('Gunakan Template Cepat'), findsNothing);
      expect(find.text('1. Pilih Alat Dripper & Metode Seduh'), findsOneWidget);

      // 2. Compact 3D image slots + More button (NO text category ChoiceChips like Immersion/Hybrid)
      expect(find.byKey(const Key('editor_method_slot_hario_v60')), findsOneWidget);
      expect(find.byKey(const Key('editor_method_more_btn')), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Immersion'), findsNothing);
      expect(find.widgetWithText(ChoiceChip, 'Hybrid'), findsNothing);

      // Open More modal, scroll GridView to Origami Dripper & select -> Slot 1 switches to Origami Dripper
      await scrollToAndTap(find.byKey(const Key('editor_method_more_btn')));
      expect(find.text('Semua Metode Seduh & Dripper'), findsOneWidget);
      final origamiFinder = find.byKey(const Key('editor_modal_method_origami_dripper'));
      await tester.scrollUntilVisible(
        origamiFinder,
        220,
        scrollable: find.descendant(
          of: find.byType(GridView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(origamiFinder);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('editor_method_slot_origami_dripper')), findsOneWidget);
      expect(find.textContaining('Terpilih: Origami Dripper'), findsOneWidget);

      // 3. Selected bean card displays active bean & tasting notes render ONLY selected icons (no unselected White Peach / Caramel chips on main screen)
      await scrollTo(find.byKey(const Key('editor_selected_bean_card')));
      expect(find.byKey(const Key('editor_selected_bean_card')), findsOneWidget);
      expect(find.textContaining('Aceh Gayo Wine'), findsWidgets);

      await scrollTo(find.byKey(const Key('editor_selected_note_icon_Jasmine')));
      expect(find.byKey(const Key('editor_selected_note_icon_Jasmine')), findsOneWidget);
      expect(find.byKey(const Key('editor_selected_note_icon_Sweet Orange')), findsOneWidget);
      expect(find.byKey(const Key('editor_selected_note_icon_Dark Chocolate')), findsOneWidget);
      // Unselected notes must not clutter main screen & text must not appear inside badges
      expect(find.text('White Peach'), findsNothing);
      expect(find.text('Caramel & Brown Sugar'), findsNothing);
      expect(find.text('Jasmine'), findsNothing);
      expect(find.textContaining('Ringkasan Notes: Jasmine'), findsOneWidget);

      // 4. Grind Size Coffee shows 6 cards & hides grinder by default behind arrow button
      await scrollTo(find.byKey(const Key('editor_grind_card_Coarse+')));
      for (final label in [
        'Fine',
        'Medium-Fine',
        'Medium',
        'Medium-Coarse',
        'Coarse',
        'Coarse+',
      ]) {
        expect(find.byKey(Key('editor_grind_card_$label')), findsOneWidget);
      }
      expect(find.textContaining('Klik (Opsional)'), findsOneWidget);
      expect(find.byType(Slider), findsNothing);

      await scrollToAndTap(find.byKey(const Key('editor_grinder_expand_toggle')));
      expect(find.byType(Slider), findsOneWidget);

      await scrollToAndTap(find.byKey(const Key('editor_grind_card_Coarse+')));

      // 5. Brewing steps: +/- 5 ml & +/- 5 sec steppers auto-update smart description & total water
      await scrollToAndTap(find.byKey(const Key('step_0_water_plus5')));
      await scrollToAndTap(find.byKey(const Key('step_0_time_plus5')));

      final firstInstr = tester.widget<TextFormField>(
        find.byKey(const Key('step_0_instruction_field')),
      );
      expect(firstInstr.controller?.text, contains('55 ml'));
      expect(firstInstr.controller?.text, contains('45 detik'));

      await scrollToAndTap(find.byKey(const Key('step_0_water_minus5')));
      expect(firstInstr.controller?.text, contains('50 ml'));

      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Selected Bean card displays updated bean (e.g. Panama Boquete Gesha) directly',
        (tester) async {
      final titleCtrl = TextEditingController();
      final authorCtrl = TextEditingController();
      final beanCtrl = TextEditingController();
      final tastingCtrl = TextEditingController(text: 'Jasmine');
      addTearDown(() {
        titleCtrl.dispose();
        authorCtrl.dispose();
        beanCtrl.dispose();
        tastingCtrl.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: EditorBeanNotesSection(
                titleController: titleCtrl,
                authorController: authorCtrl,
                beanController: beanCtrl,
                tastingController: tastingCtrl,
                customBeanManual: false,
                selectedBeanName: 'Panama Boquete Geisha',
                selectedVariety: 'Geisha',
                selectedProcess: 'Washed',
                selectedRoast: 'Light',
                selectedNoteLabels: const {'Jasmine'},
                onShowBeanModal: () {},
                onShowNotesModal: () {},
                onToggleCustomBeanManual: () {},
                onToggleNote: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('editor_selected_bean_card')), findsOneWidget);
      expect(find.text('Panama Boquete Geisha'), findsOneWidget);
      expect(find.textContaining('Geisha • Washed • Light'), findsOneWidget);
      // Misleading default Aceh Gayo cards are no longer shown when Panama is selected
      expect(find.text('Aceh Gayo Wine'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Method-Adaptive Blueprints & Non-Pour-Over Flows (Espresso, Cold Brew, Syphon)', () {
    test('All 18 methods produce authentic steps matching MethodArchetypeMapper without Blooming leakage', () {
      for (final m in BrewMethodItem.allMethods) {
        final bp = MethodBrewBlueprint.forMethodId(m.id);
        final steps = bp.buildDefaultSteps();
        expect(steps, isNotEmpty, reason: '${m.id} must have default steps');

        final isPourOverOrIced = bp.style == EditorBrewStyle.pourOver ||
            bp.style == EditorBrewStyle.japaneseIced ||
            bp.style == EditorBrewStyle.vietnamPhin;
        if (!isPourOverOrIced) {
          for (final st in steps) {
            expect(
              st.instructionCtrl.text.toLowerCase(),
              isNot(contains('bloom')),
              reason: '${m.id} must not inject blooming text',
            );
          }
        }
        for (final st in steps) {
          st.dispose();
        }
      }

      final coldBp = MethodBrewBlueprint.forMethodId('cold_brew');
      final coldSteps = coldBp.buildDefaultSteps(coldBrewHours: 16);
      final steepStep = coldSteps.firstWhere((s) => s.durationInHours);
      expect(steepStep.effectiveDurationSeconds, 16 * 3600);
      final fakeColdRecipe = {
        'title': 'Cold Brew Test',
        'method': 'Cold Brew & Drip',
        'category': 'Cold Brew',
        'waterTempCelsius': coldBp.defaultTempC,
        'iceWeightGrams': 0,
        'totalTimeSeconds': steepStep.effectiveDurationSeconds,
      };
      expect(
        MethodArchetypeMapper.classify(fakeColdRecipe).archetype,
        BrewExecutionArchetype.longHorizonPersistentAlarm,
      );
      for (final st in coldSteps) {
        st.dispose();
      }

      final espBp = MethodBrewBlueprint.forMethodId(
        'espresso',
        espressoSubPresetId: 'kopi_susu_aren',
      );
      expect(espBp.recommendedGrindPreset, 'Fine');
      expect(espBp.defaultExtraIngredients.length, 3);
    });

    testWidgets(
        'Selecting Espresso -> Es Kopi Susu Aren switches to 9-Bar workflow & ingredients at 360x780',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MaterialApp(home: AddRecipeScreen()));
      await tester.pumpAndSettle();

      Future<void> scrollTo(Finder finder) async {
        await tester.scrollUntilVisible(
          finder,
          260,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
      }

      await scrollTo(find.byKey(const Key('editor_method_more_btn')));
      await tester.tap(find.byKey(const Key('editor_method_more_btn')));
      await tester.pumpAndSettle();

      final espFinder = find.byKey(const Key('editor_modal_method_espresso'));
      await tester.scrollUntilVisible(
        espFinder,
        220,
        scrollable: find.descendant(
          of: find.byType(GridView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(espFinder);
      await tester.pumpAndSettle();

      expect(find.text('Espresso Barista (9-Bar)'), findsOneWidget);
      await scrollTo(find.byKey(const Key('espresso_preset_kopi_susu_aren')));
      await tester.tap(find.byKey(const Key('espresso_preset_kopi_susu_aren')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Fresh Milk Dingin'), findsOneWidget);
      expect(find.textContaining('Sirup Gula Aren Organik'), findsOneWidget);
      expect(find.textContaining('Es Batu Kristal'), findsOneWidget);

      await scrollTo(find.text('5. Tahapan Barista Espresso'));
      expect(find.text('5. Tahapan Barista Espresso'), findsOneWidget);
      expect(find.textContaining('Dosing, WDT & Tamping'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Selecting Cold Brew switches to Coarse+, 16 Jam Alarm step & -1/+1 Jam stepper at 360x780',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MaterialApp(home: AddRecipeScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('editor_method_more_btn')));
      await tester.pumpAndSettle();

      final coldFinder = find.byKey(const Key('editor_modal_method_cold_brew'));
      await tester.scrollUntilVisible(
        coldFinder,
        220,
        scrollable: find.descendant(
          of: find.byType(GridView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(coldFinder);
      await tester.pumpAndSettle();

      expect(find.text('16j 3m'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Cold Brew & Alarm OS'),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cold Brew & Alarm OS'), findsOneWidget);
      expect(find.text('16 Jam'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('5. Tahapan Cold Brew'),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('5. Tahapan Cold Brew'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('16 Jam (Alarm)'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('16 Jam (Alarm)'), findsOneWidget);

      // Step hour up (+1) on Cold Brew steep step (index 1)
      final coldPlusBtn = find.byKey(const Key('step_1_time_plus5'));
      await tester.scrollUntilVisible(
        coldPlusBtn,
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(coldPlusBtn);
      await tester.pumpAndSettle();
      await tester.tap(coldPlusBtn);
      await tester.pumpAndSettle();

      final coldInstr = tester.widget<TextFormField>(
        find.byKey(const Key('step_1_instruction_field')),
      );
      expect(coldInstr.controller?.text, contains('17 jam'));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Selecting Syphon switches to Syphon Vacuum steps without Bloom text at 360x780',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MaterialApp(home: AddRecipeScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('editor_method_more_btn')));
      await tester.pumpAndSettle();

      final syphonFinder = find.byKey(const Key('editor_modal_method_syphon'));
      await tester.scrollUntilVisible(
        syphonFinder,
        220,
        scrollable: find.descendant(
          of: find.byType(GridView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(syphonFinder);
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Syphon Vacuum Pot'),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Syphon Vacuum Pot'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('5. Tahapan Syphon Vakum'),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('5. Tahapan Syphon Vakum'), findsOneWidget);
      expect(find.textContaining('Cross-Paddle Stir'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'EditorBeanSelectorModal header renders with zero overflow at 360x780',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    EditorBeanSelectorModal.show(
                      context: ctx,
                      initialBeanName: 'Aceh Gayo Wine',
                      initialVariety: 'Abyssinia / Timtim',
                      initialRoast: 'Light-Medium',
                      initialProcess: 'Wine Process',
                      onSelected: (_, _, _, _) {},
                    );
                  },
                  child: const Text('Open Beans'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Beans'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Biji Kopi / Single Origin'), findsOneWidget);
      final err = tester.takeException();
      expect(err, isNull, reason: err?.toString());
    });
  });
}
