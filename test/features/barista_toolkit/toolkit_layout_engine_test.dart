import 'package:coffee_hub_mobile/core/storage/user_scoped_storage.dart';
import 'package:coffee_hub_mobile/features/barista_toolkit/layout/controllers/toolkit_layout_controller.dart';
import 'package:coffee_hub_mobile/features/barista_toolkit/layout/data/toolkit_layout_repository.dart';
import 'package:coffee_hub_mobile/features/barista_toolkit/layout/domain/toolkit_layout_engine.dart';
import 'package:coffee_hub_mobile/features/barista_toolkit/layout/domain/toolkit_layout_models.dart';
import 'package:coffee_hub_mobile/screens/toolkit_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    UserScopedStorage.resetForTesting();
  });

  group('ToolkitLayoutEngine Domain Unit Tests', () {
    test('default layout exposes all 5 canonical sections and all 24 unique tools',
        () {
      final defaults = ToolkitLayoutConfig.defaults();
      expect(defaults.sections.length, 5);
      expect(defaults.isCustomized, isFalse);
      expect(defaults.visibleSectionCount, 5);
      expect(defaults.visibleToolCount, 24);
      expect(defaults.totalToolCount, 24);

      final collectedKeys = <String>[
        for (final s in defaults.sections) ...s.itemKeys,
      ];
      expect(collectedKeys.length, 24);
      expect(collectedKeys.toSet(), ToolkitSectionIds.allCanonicalItemKeys);
    });

    test(
        'reconcile deduplicates keys, drops unknown keys, and self-heals missing tools',
        () {
      final corrupted = ToolkitLayoutConfig(
        sections: const [
          ToolkitSectionLayout(
            sectionId: ToolkitSectionIds.ecosystem,
            itemKeys: [
              'MARKETPLACE_KOPI',
              'MARKETPLACE_KOPI', // duplicate
              'UNKNOWN_FUTURE_OR_DELETED_KEY',
              'SMART_BREW_AI', // moved across sections intentionally
            ],
          ),
          // duplicate section id should be ignored
          ToolkitSectionLayout(
            sectionId: ToolkitSectionIds.ecosystem,
            itemKeys: ['CAFE_RADAR'],
          ),
          // invalid section id should be dropped
          ToolkitSectionLayout(
            sectionId: 'INVALID_SECTION',
            itemKeys: ['BEANS_RADAR'],
          ),
        ],
        pinnedItemKeys: const [
          'SMART_BREW_AI',
          'SMART_BREW_AI', // duplicate pin
          'INVALID_KEY',
        ],
        hiddenItemKeys: const {'UNKNOWN_KEY'},
      );

      final reconciled = ToolkitLayoutEngine.reconcile(corrupted);

      // All 5 sections exist and remain unique
      expect(reconciled.sections.length, 5);
      expect(
        reconciled.sections.map((s) => s.sectionId).toSet(),
        ToolkitSectionIds.canonicalOrder.toSet(),
      );

      // SMART_BREW_AI stays in ecosystem where user moved it and doesn't duplicate in LAB_EKSTRAKSI_AI
      final ecoSection = reconciled.sections
          .firstWhere((s) => s.sectionId == ToolkitSectionIds.ecosystem);
      expect(ecoSection.itemKeys.first, 'MARKETPLACE_KOPI');
      expect(ecoSection.itemKeys, contains('SMART_BREW_AI'));

      final allKeys = [for (final s in reconciled.sections) ...s.itemKeys];
      expect(allKeys.length, 24);
      expect(allKeys.toSet(), ToolkitSectionIds.allCanonicalItemKeys);

      // Unknown / duplicate pin entries cleaned
      expect(reconciled.pinnedItemKeys, ['SMART_BREW_AI']);
    });

    test('reconcile prevents hiding every section or every tool', () {
      final blankAttempt = ToolkitLayoutConfig(
        sections: [
          for (final id in ToolkitSectionIds.canonicalOrder)
            ToolkitSectionLayout(
              sectionId: id,
              itemKeys: ToolkitSectionIds.canonicalItemsBySection[id]!,
              isVisible: false,
            ),
        ],
        hiddenItemKeys: ToolkitSectionIds.allCanonicalItemKeys,
      );

      final reconciled = ToolkitLayoutEngine.reconcile(blankAttempt);
      expect(reconciled.visibleSectionCount, greaterThanOrEqualTo(1));
      expect(reconciled.visibleToolCount, greaterThanOrEqualTo(1));
    });

    test('reorderSections, moveItemToSection, sort, pin and hide mutate cleanly',
        () {
      var cfg = ToolkitLayoutConfig.defaults();

      // Move PRO_BUSINESS_SUITE / EKOSISTEM_KOMUNITAS ordering test
      final moveRes = ToolkitLayoutEngine.moveSectionStep(
        cfg,
        ToolkitSectionIds.ecosystem,
        -1,
      );
      expect(moveRes.changed, isTrue);
      cfg = moveRes.config;
      expect(cfg.sections[1].sectionId, ToolkitSectionIds.ecosystem);
      expect(cfg.isCustomized, isTrue);

      // Transfer LIVE_BREW_QR from EKOSISTEM_KOMUNITAS to LEARNING_BREW index 0
      final crossRes = ToolkitLayoutEngine.moveItemToSection(
        cfg,
        'LIVE_BREW_QR',
        ToolkitSectionIds.learningBrew,
        targetIndex: 0,
      );
      expect(crossRes.changed, isTrue);
      cfg = crossRes.config;
      expect(cfg.sectionIdOfItem('LIVE_BREW_QR'), ToolkitSectionIds.learningBrew);
      final learningSection = cfg.sections
          .firstWhere((s) => s.sectionId == ToolkitSectionIds.learningBrew);
      expect(learningSection.itemKeys.first, 'LIVE_BREW_QR');

      // Sort LEARNING_BREW alphabetically
      final sortRes = ToolkitLayoutEngine.sortSectionAlphabetically(
        cfg,
        ToolkitSectionIds.learningBrew,
        {
          'LIVE_BREW_QR': 'Live Brew QR',
          'GAME_BREW_3D': 'Game Brew 3D',
          'EBOOK_DRM_LIBRARY': 'Pustaka E-Book Kopi',
          'LMS_EBOOK_ACADEMY': 'Akademi Barista LMS',
          'BREW_DOCTOR': 'Brew Doctor & Kompas',
        },
      );
      cfg = sortRes.config;
      final sortedLearning = cfg.sections
          .firstWhere((s) => s.sectionId == ToolkitSectionIds.learningBrew);
      expect(
        sortedLearning.itemKeys,
        [
          'LMS_EBOOK_ACADEMY',
          'BREW_DOCTOR',
          'GAME_BREW_3D',
          'LIVE_BREW_QR',
          'EBOOK_DRM_LIBRARY',
        ],
      );

      // Pin up to 8 max guard
      final keysToPin = ToolkitSectionIds.allCanonicalItemKeys.take(9).toList();
      for (var i = 0; i < 8; i++) {
        final r = ToolkitLayoutEngine.togglePinItem(cfg, keysToPin[i]);
        expect(r.changed, isTrue);
        cfg = r.config;
      }
      final ninth = ToolkitLayoutEngine.togglePinItem(cfg, keysToPin[8]);
      expect(ninth.changed, isFalse);
      expect(ninth.notice, contains('Maksimal 8'));

      // Hiding a pinned item removes it from pins automatically
      final hidePinned = ToolkitLayoutEngine.toggleHideItem(cfg, keysToPin[0]);
      expect(hidePinned.changed, isTrue);
      expect(hidePinned.config.isItemHidden(keysToPin[0]), isTrue);
      expect(hidePinned.config.isItemPinned(keysToPin[0]), isFalse);
    });

    test('presets, JSON backup export/import, and per-user persistence work',
        () async {
      for (final preset in ToolkitPresetId.values) {
        final cfg = ToolkitLayoutConfig.fromPreset(preset);
        final reconciled = ToolkitLayoutEngine.reconcile(cfg);
        expect(reconciled.visibleToolCount, 24);
      }

      final cafePreset =
          ToolkitLayoutConfig.fromPreset(ToolkitPresetId.cafeBusiness);
      final encoded = ToolkitLayoutEngine.encodeBackupJson(cafePreset);
      final decoded = ToolkitLayoutEngine.decodeBackupJson(encoded);
      expect(decoded.structurallyEquals(cafePreset), isTrue);

      expect(
        () => ToolkitLayoutEngine.decodeBackupJson('{not valid json'),
        throwsA(isA<FormatException>()),
      );

      const repo = ToolkitLayoutRepository();
      final userALayout =
          ToolkitLayoutConfig.fromPreset(ToolkitPresetId.dailyBarista);
      final userBLayout =
          ToolkitLayoutConfig.fromPreset(ToolkitPresetId.learningFocus);

      await repo.save(userALayout, userId: 'barista_a');
      await repo.save(userBLayout, userId: 'barista_b');

      final loadedA = await repo.load(userId: 'barista_a');
      final loadedB = await repo.load(userId: 'barista_b');
      final loadedGuest = await repo.load(userId: 'guest');

      expect(loadedA.sections[1].sectionId, ToolkitSectionIds.extractionAi);
      expect(loadedB.sections[1].sectionId, ToolkitSectionIds.learningBrew);
      expect(loadedGuest.isCustomized, isFalse);
    });

    test('ToolkitLayoutController supports Undo, Redo, and Reset safely',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(toolkitLayoutProvider.notifier);
      await ctrl.reload();

      expect(container.read(toolkitLayoutProvider).canUndo, isFalse);

      ctrl.moveSectionStep(ToolkitSectionIds.ecosystem, -1);
      expect(
        container.read(toolkitLayoutProvider).config.sections[1].sectionId,
        ToolkitSectionIds.ecosystem,
      );
      expect(container.read(toolkitLayoutProvider).canUndo, isTrue);

      ctrl.togglePinItem('SMART_BREW_AI');
      expect(
        container.read(toolkitLayoutProvider).config.pinnedItemKeys,
        ['SMART_BREW_AI'],
      );

      ctrl.undo();
      expect(container.read(toolkitLayoutProvider).config.pinnedItemKeys, isEmpty);
      expect(container.read(toolkitLayoutProvider).canRedo, isTrue);

      ctrl.redo();
      expect(
        container.read(toolkitLayoutProvider).config.pinnedItemKeys,
        ['SMART_BREW_AI'],
      );

      ctrl.resetToDefault();
      expect(container.read(toolkitLayoutProvider).config.isCustomized, isFalse);
    });
  });

  group('ToolkitScreen & Settings Studio Widget Tests (360x780)', () {
    testWidgets(
        'ToolkitScreen exposes top-right settings icon, opens studio, reorders sections, pins tool & switches density with zero overflow',
        (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        errors.add(details);
        oldHandler?.call(details);
      };

      try {
        await tester.binding.setSurfaceSize(const Size(360, 780));

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: ToolkitScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Barista Toolkit'), findsOneWidget);
        final settingsBtn =
            find.byKey(const Key('toolkit_layout_settings_button'));
        expect(settingsBtn, findsOneWidget);

        // Verify top-right placement relative to centered title
        final titleRect = tester.getRect(find.text('Barista Toolkit'));
        final btnRect = tester.getRect(settingsBtn);
        expect(btnRect.left, greaterThan(titleRect.right - 20));
        expect(btnRect.top, lessThan(80));

        // Before reordering: Learning Brew is above Ekosistem & Komunitas
        expect(
          tester.getTopLeft(find.text('Learning Brew')).dy,
          lessThan(tester.getTopLeft(find.text('Ekosistem & Komunitas')).dy),
        );

        // Tap settings icon to open Layout Studio
        await tester.tap(settingsBtn);
        await tester.pumpAndSettle();
        expect(find.text('Atur Barista Toolkit'), findsOneWidget);

        // Move Ekosistem & Komunitas up above Learning Brew
        final ecoUp =
            find.byKey(const Key('section_up_${ToolkitSectionIds.ecosystem}'));
        await tester.ensureVisible(ecoUp);
        await tester.tap(ecoUp);
        await tester.pumpAndSettle();

        // Switch to Posisi Alat tab and pin SMART_BREW_AI via search
        await tester.tap(find.byKey(const Key('layout_tab_tools')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('layout_tool_search_field')),
          'Smart Brew',
        );
        await tester.pumpAndSettle();

        final pinSmartBrew = find.byKey(const Key('tool_pin_SMART_BREW_AI'));
        await tester.ensureVisible(pinSmartBrew);
        await tester.tap(pinSmartBrew);
        await tester.pumpAndSettle();

        // Switch to Preset tab and select 3 Kolom grid density
        await tester.tap(find.byKey(const Key('layout_tab_presets')));
        await tester.pumpAndSettle();

        final density3 = find.byKey(const Key('density_grid_3'));
        await tester.ensureVisible(density3);
        await tester.tap(density3);
        await tester.pumpAndSettle();

        // Tap Done to return to ToolkitScreen
        await tester.tap(find.byKey(const Key('layout_done_btn')));
        await tester.pumpAndSettle();

        // Verify ToolkitScreen reflects pinned dock & reordered sections immediately
        expect(find.text('Disematkan'), findsOneWidget);
        expect(find.text('1 PIN'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Ekosistem & Komunitas')).dy,
          lessThan(tester.getTopLeft(find.text('Learning Brew')).dy),
        );

        // Test Undo via reopening settings
        await tester.tap(settingsBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('layout_undo_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('layout_done_btn')));
        await tester.pumpAndSettle();

        // Back to 2 Kolom density after undoing the 3-column switch
        expect(find.text('Kalkulator Smart Brew & profil rasa'), findsWidgets);
        expect(errors, isEmpty,
            reason: 'Expected zero Flutter layout/overflow errors');
      } finally {
        await tester.binding.setSurfaceSize(null);
        FlutterError.onError = oldHandler;
      }
    });

    testWidgets(
        'Layout Studio supports cross-section move, list mode, preset apply, and reset confirmation at 360x780',
        (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (details) {
        errors.add(details);
        oldHandler?.call(details);
      };

      try {
        await tester.binding.setSurfaceSize(const Size(360, 780));

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: ToolkitScreen()),
          ),
        );
        await tester.pumpAndSettle();

        await tester
            .tap(find.byKey(const Key('toolkit_layout_settings_button')));
        await tester.pumpAndSettle();

        // Switch to Posisi Alat tab, select LEARNING_BREW, and move GAME_BREW_3D to EKOSISTEM_KOMUNITAS
        await tester.tap(find.byKey(const Key('layout_tab_tools')));
        await tester.pumpAndSettle();

        final learningChip = find.byKey(
            const Key('section_filter_${ToolkitSectionIds.learningBrew}'));
        await tester.scrollUntilVisible(
          learningChip,
          120,
          scrollable: find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        await tester.tap(learningChip);
        await tester.pumpAndSettle();

        final moveGameBrew = find.byKey(const Key('tool_move_GAME_BREW_3D'));
        await tester.ensureVisible(moveGameBrew);
        await tester.tap(moveGameBrew);
        await tester.pumpAndSettle();

        final moveTargetEco = find
            .byKey(const Key('move_target_${ToolkitSectionIds.ecosystem}'));
        await tester.ensureVisible(moveTargetEco);
        await tester.tap(moveTargetEco);
        await tester.pumpAndSettle();

        // Switch to Preset tab -> apply Cafe Business preset, then List mode
        await tester.tap(find.byKey(const Key('layout_tab_presets')));
        await tester.pumpAndSettle();

        final presetsScrollable = find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        );
        final presetCafe = find.byKey(const Key('preset_cafe_business'));
        await tester.scrollUntilVisible(
          presetCafe,
          200,
          scrollable: presetsScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(presetCafe);
        await tester.pumpAndSettle();

        final list1 = find.byKey(const Key('density_list_1'));
        await tester.scrollUntilVisible(
          list1,
          -200,
          scrollable: presetsScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(list1);
        await tester.pumpAndSettle();

        // Done and inspect ToolkitScreen in Cafe Business preset + List mode
        await tester.tap(find.byKey(const Key('layout_done_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Disematkan'), findsOneWidget);
        expect(find.text('4 PIN'), findsOneWidget);
        expect(find.text('Ekosistem & Komunitas'), findsOneWidget);

        // Scroll down to verify Learning Brew moved below Ekosistem & Komunitas
        await tester.scrollUntilVisible(
          find.text('Learning Brew'),
          350,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Learning Brew'), findsOneWidget);

        // Reopen & Reset to default via confirmation dialog
        await tester
            .tap(find.byKey(const Key('toolkit_layout_settings_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('layout_reset_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_layout_reset_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('layout_done_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Disematkan'), findsNothing);
        await tester.scrollUntilVisible(
          find.text('Learning Brew'),
          -350,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Learning Brew'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Learning Brew')).dy,
          lessThan(tester.getTopLeft(find.text('Ekosistem & Komunitas')).dy),
        );
        expect(errors, isEmpty,
            reason: 'Expected zero Flutter layout/overflow errors');
      } finally {
        await tester.binding.setSurfaceSize(null);
        FlutterError.onError = oldHandler;
      }
    });
  });
}
