import 'package:coffee_hub_mobile/data/brew_visual_catalog.dart';
import 'package:coffee_hub_mobile/features/recipe_editor/data/recipe_editor_templates.dart';
import 'package:coffee_hub_mobile/features/recipe_editor/models/recipe_step_draft.dart';
import 'package:coffee_hub_mobile/features/recipe_editor/widgets/editor_bean_notes_section.dart';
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
      expect(find.text('23 Klik'), findsNothing);

      await scrollToAndTap(find.byKey(const Key('editor_grinder_expand_toggle')));
      expect(find.text('23 Klik'), findsOneWidget);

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
}
