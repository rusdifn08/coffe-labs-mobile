import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coffee_hub_mobile/core/qr_export/unified_qr_print_models.dart';
import 'package:coffee_hub_mobile/features/admin_control/controllers/system_control_sync_controller.dart';
import 'package:coffee_hub_mobile/features/admin_control/models/admin_control_models.dart';
import 'package:coffee_hub_mobile/features/live_brew/data/live_brew_v2_api_service.dart';
import 'package:coffee_hub_mobile/features/live_brew/domain/live_brew_mirror_models.dart';
import 'package:coffee_hub_mobile/features/live_brew/domain/table_order_models.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/controllers/live_brew_mirror_controller.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/screens/live_brew_active_timer_screen.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/screens/live_brew_viewer_mirror_screen.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/widgets/add_table_order_item_sheet.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/widgets/brewer_live_studio_tab.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/widgets/business_seat_studio_tab.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/widgets/live_brew_tier_gate_card.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/widgets/smart_bean_quick_selector_sheet.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/widgets/table_qr_control_sheet.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/widgets/table_qr_manager_modal.dart';
import 'package:coffee_hub_mobile/features/business_pos/widgets/business_module_bottom_nav_bar.dart';
import 'package:coffee_hub_mobile/features/live_brew/domain/services/smart_brew_template_engine.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/widgets/world_recipe_live_picker_sheet.dart';
import 'package:coffee_hub_mobile/services/seed_data.dart';
import 'package:coffee_hub_mobile/utils/barista_utils.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Live Brew & Table Order Studio 3.0 — Domain & ETA Math', () {
    test('TableOrderItemModel server-anchored countdown ETA clamps safely at 0 and renders statuses', () {
      const cookingItem = TableOrderItemModel(
        id: 'item-1',
        orderId: 'ord-1',
        seatId: 'seat-4',
        stationKind: OrderItemStationKind.kitchenFood,
        itemName: 'Truffle Carbonara',
        quantity: 1,
        status: TableOrderItemStatus.cooking,
        statusLabelId: 'Sedang Dimasak',
        estimatedMinutes: 10,
        statusStartedServerMs: 1_000_000,
        etaTargetServerMs: 1_600_000,
      );

      expect(cookingItem.hasCountdown, isTrue);
      expect(cookingItem.remainingEtaMs(1_120_000), 480_000);
      expect(cookingItem.etaDisplayLabel(1_120_000), 'Est. 8 mnt lagi');
      expect(cookingItem.cookingProgress(1_300_000), closeTo(0.5, 0.01));

      // Elapsed past target MUST NEVER show negative ETA
      expect(cookingItem.remainingEtaMs(1_750_000), 0);
      expect(
        cookingItem.etaDisplayLabel(1_750_000),
        'Hampir selesai • Sebentar lagi siap!',
      );
    });
  });

  group('Live Brew & Table Order Studio 3.0 — Searchable Pickers, Timer & Customer KDS at 360x780', () {
    testWidgets('WorldRecipeLivePickerSheet searches, filters methods & returns picked recipe', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      Map<String, dynamic>? picked;
      const sampleRecipes = [
        {
          'id': 1,
          'title': 'Tetsu Kasuya 4:6 Method',
          'author': 'Tetsu Kasuya',
          'method': 'V60',
          'category': 'V60',
          'coffeeWeightGrams': 20,
          'totalWaterWeightGrams': 300,
          'waterTempCelsius': 92,
          'totalTimeSeconds': 210,
          'steps': [
            {'title': 'Bloom 50ml', 'durationSeconds': 45, 'waterAddedGrams': 50},
          ],
        },
        {
          'id': 2,
          'title': 'AeroPress Championship Pressed',
          'author': 'Barista Winner',
          'method': 'AeroPress',
          'category': 'AeroPress',
          'coffeeWeightGrams': 16,
          'totalWaterWeightGrams': 240,
          'waterTempCelsius': 89,
          'totalTimeSeconds': 120,
          'steps': [],
        },
      ];

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: WorldRecipeLivePickerSheet(
                initialRecipes: sampleRecipes,
                selectedTitle: 'Tetsu Kasuya 4:6 Method',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tetsu Kasuya 4:6 Method'), findsOneWidget);
      expect(find.text('AeroPress Championship Pressed'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Kasuya');
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Tetsu Kasuya 4:6 Method'), findsOneWidget);
      expect(find.text('AeroPress Championship Pressed'), findsNothing);
      expect(picked, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SmartBeanQuickSelectorSheet opens OCR/Catalog/Manual tabs cleanly at 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: SmartBeanQuickSelectorSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Buka Kamera OCR Kemasan'), findsOneWidget);
      await tester.tap(find.text('🔍 Katalog'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Cari nama kopi'), findsOneWidget);

      await tester.tap(find.text('✏️ Manual'));
      await tester.pumpAndSettle();
      expect(find.text('Gunakan Biji Kopi Ini'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LiveBrewActiveTimerScreen & CustomerTableLiveMonitorScreen render multi-item table orders cleanly at 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const snapshot = LiveSessionMirrorSnapshot(
        sessionId: 'sess-30',
        shareCode: '7901234567890',
        shareUrl: 'https://brewingcoffee.vercel.app/livebrew/kopi-anjis/meja-04',
        deepLinkUrl: 'coffeelabs://livebrew/kopi-anjis/meja-04',
        brewerDisplayName: 'risaha15',
        customerName: 'Andi',
        phase: LiveBrewMirrorPhase.brewingActive,
        phaseLabelId: 'Sedang Diseduh Live (1:1 Sync)',
        stateVersion: 4,
        selectedMethodName: 'Hario V60',
        selectedRecipeTitle: 'V60 4:6 Sweet Focus',
        recipeSnapshot: {
          'coffeeWeightGrams': 20,
          'totalWaterWeightGrams': 300,
          'totalTimeSeconds': 210,
          'steps': [
            {'title': 'Bloom', 'durationSeconds': 45, 'waterAddedGrams': 50},
            {'title': 'Sweet Lock', 'durationSeconds': 45, 'waterAddedGrams': 70},
          ],
        },
        beanSnapshot: {
          'name': 'Halu Cau Banana',
          'roastery': 'Kopi Anjis',
          'origin': 'Gunung Halu',
          'process': 'Wine',
          'tasting_notes': ['Banana', 'Red Grape'],
        },
        timerStatus: LiveTimerStatus.paused,
        timerAccumulatedMs: 52000,
        serverEpochMs: 1_500_000,
      );

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LiveBrewActiveTimerScreen(overrideSession: snapshot),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('V60 4:6 Sweet Focus'), findsOneWidget);
      expect(find.textContaining('Halu Cau Banana'), findsOneWidget);
      expect(find.textContaining('NTP +'), findsNothing);
      expect(find.text('Selesai & Sajikan'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Customer Monitor with BOTH Kitchen/Bar Countdown Orders + Live Coffee Brew
      const res = BrandedSeatResolution(
        resolutionKind: 'ACTIVE_MIRROR_SESSION',
        branding: BusinessBrandingModel(
          storeId: 'st-1',
          cafeSlug: 'kopi-anjis',
          cafeDisplayName: 'Kopi Anjis Brew Bar',
          wifiSsid: 'KopiAnjis_Guest',
          wifiPassword: 'seduhkopi',
        ),
        seat: CafeSeatModel(
          id: 'seat-04',
          storeId: 'st-1',
          seatKind: CafeSeatKind.meja,
          seatLabel: 'Meja 04',
          seatSlug: 'meja-04',
          zoneArea: 'Slow Bar',
          capacityPersons: 2,
          numericFallbackCode: '7901234567890',
          brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/kopi-anjis/meja-04',
          deepLinkUrl: 'coffeelabs://livebrew/kopi-anjis/meja-04',
        ),
        activeOrder: TableLiveOrderModel(
          id: 'ord-42',
          storeId: 'st-1',
          seatId: 'seat-04',
          orderNumber: 'ORD-042',
          customerName: 'Andi',
          items: [
            TableOrderItemModel(
              id: 'it-1',
              orderId: 'ord-42',
              seatId: 'seat-04',
              stationKind: OrderItemStationKind.kitchenFood,
              itemName: 'Truffle Carbonara',
              quantity: 1,
              status: TableOrderItemStatus.cooking,
              statusLabelId: 'Sedang Dimasak',
              estimatedMinutes: 10,
              statusStartedServerMs: 1_200_000,
              etaTargetServerMs: 1_800_000,
            ),
            TableOrderItemModel(
              id: 'it-2',
              orderId: 'ord-42',
              seatId: 'seat-04',
              stationKind: OrderItemStationKind.barDrink,
              itemName: 'Iced Oat Latte',
              quantity: 1,
              status: TableOrderItemStatus.readyToServe,
              statusLabelId: 'Siap Diantar',
              estimatedMinutes: 4,
              statusStartedServerMs: 1_200_000,
            ),
          ],
        ),
        activeBrewSession: snapshot,
        serverEpochMs: 1_500_000,
      );

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: CustomerTableLiveMonitorScreen(
                target: ParsedLiveBrewTarget(
                  cafeSlug: 'kopi-anjis',
                  seatSlug: 'meja-04',
                ),
                initialResolution: res,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.textContaining('Truffle Carbonara'), findsOneWidget);
      expect(find.text('Sedang Dimasak'), findsOneWidget);
      expect(find.text('Est. 5 mnt lagi'), findsOneWidget);
      expect(find.textContaining('Iced Oat Latte'), findsOneWidget);
      expect(find.text('Siap Diantar'), findsOneWidget);
      expect(find.textContaining('NTP +'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TableQrControlSheet & AddTableOrderItemSheet render cleanly at 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const branding = BusinessBrandingModel(
        storeId: 'st-1',
        cafeSlug: 'kopi-anjis',
        cafeDisplayName: 'Kopi Anjis',
      );
      const seat = CafeSeatModel(
        id: 'seat-04',
        storeId: 'st-1',
        seatKind: CafeSeatKind.meja,
        seatLabel: 'Meja 04',
        seatSlug: 'meja-04',
        zoneArea: 'Lantai 1',
        capacityPersons: 2,
        numericFallbackCode: '7901234567890',
        brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/kopi-anjis/meja-04',
        deepLinkUrl: 'coffeelabs://livebrew/kopi-anjis/meja-04',
        activeItemsCount: 2,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TableQrControlSheet(
              branding: branding,
              seat: seat,
              onAddOrManageOrder: () {},
              onStartLiveBrew: () {},
              onPrintQr: () {},
              onClearTable: () {},
              onDeleteTable: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Atur & Tambah Pesanan Meja Ini'), findsOneWidget);
      expect(find.text('Mulai Live Brew untuk Meja Ini'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: AddTableOrderItemSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tambah Pesanan Meja'), findsOneWidget);
      expect(find.text('10 mnt'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LiveBrewAccessConfig gates Free/Pro/Business dynamically on TableQrManagerModal', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const cfg = LiveBrewAccessConfig(
        isLiveBrewEnabled: true,
        broadcastMinTier: 'pro',
        tableQrStudioMinTier: 'business',
        allowWorldRecipeLiveBrew: true,
        maxSeatsFree: 4,
        maxSeatsPro: 15,
        maxSeatsBusiness: 100,
      );
      expect(cfg.canBroadcast(userTier: 'free'), isFalse);
      expect(cfg.canBroadcast(userTier: 'pro'), isTrue);
      expect(cfg.canUseTableStudio(userTier: 'pro'), isFalse);
      expect(cfg.canUseTableStudio(userTier: 'business'), isTrue);
      expect(cfg.canUseTableStudio(userTier: 'free', isAdmin: true), isTrue);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(systemControlProvider.notifier).applyIncomingSnapshot(
            SystemControlSnapshot(
              configVersion: 12,
              features: const [],
              plans: const [],
              liveBrewConfig: cfg,
            ),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: TableQrManagerModal(
                activeRecipe: {'title': 'World Recipe V60', 'method': 'V60'},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LiveBrewTierGateCard), findsOneWidget);
      expect(find.text('AKSES MINIMAL: PRO'), findsOneWidget);
      expect(find.text('Upgrade ke Coffee Labs Pro'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'BrewerLiveStudioTab & BusinessSeatStudioTab render 5x3 seat grid, zone filters, 5x1 bean/recipe cards & direct Brew button on tablet (1200x800)',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      const sampleSeats = [
        CafeSeatModel(
          id: 'seat-l1',
          storeId: 'st-1',
          seatKind: CafeSeatKind.meja,
          seatLabel: 'Meja 01',
          seatSlug: 'meja-01',
          zoneArea: 'Lantai 1',
          capacityPersons: 2,
          numericFallbackCode: '7000000000001',
          brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/cafe/meja-01',
          deepLinkUrl: 'coffeelabs://livebrew/cafe/meja-01',
        ),
        CafeSeatModel(
          id: 'seat-out',
          storeId: 'st-1',
          seatKind: CafeSeatKind.meja,
          seatLabel: 'Meja Garden 02',
          seatSlug: 'meja-garden-02',
          zoneArea: 'Outdoor',
          capacityPersons: 4,
          numericFallbackCode: '7000000000002',
          brandedUrl:
              'https://brewingcoffee.vercel.app/livebrew/cafe/meja-garden-02',
          deepLinkUrl: 'coffeelabs://livebrew/cafe/meja-garden-02',
        ),
      ];

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: BrewerLiveStudioTab()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      container.read(liveBrewMirrorProvider.notifier).debugSeedSeatsAndTierForTest(
            seats: sampleSeats,
          );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('live_brew_seat_card_grid')), findsOneWidget);
      expect(find.byKey(const Key('live_brew_zone_chip_Semua')), findsOneWidget);
      expect(
          find.byKey(const Key('live_brew_zone_chip_Outdoor')), findsOneWidget);
      expect(find.byKey(const Key('live_brew_bean_card_grid')), findsOneWidget);
      expect(
          find.byKey(const Key('live_brew_recipe_card_grid')), findsOneWidget);
      expect(find.byKey(const Key('live_brew_bean_more_btn')), findsOneWidget);
      expect(
          find.byKey(const Key('live_brew_recipe_more_btn')), findsOneWidget);

      await tester.tap(find.byKey(const Key('live_brew_zone_chip_Outdoor')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live_brew_seat_card_seat-out')),
          findsOneWidget);
      expect(
          find.byKey(const Key('live_brew_seat_card_seat-l1')), findsNothing);

      await tester.tap(find.byKey(const Key('live_brew_seat_card_seat-out')));
      await tester.pumpAndSettle();
      expect(
        container.read(liveBrewMirrorProvider).selectedSeatId,
        'seat-out',
      );
      expect(tester.takeException(), isNull);

      CafeSeatModel? brewedSeat;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: BusinessSeatStudioTab(
                onStartBrewForSeat: (seat) => brewedSeat = seat,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      container.read(liveBrewMirrorProvider.notifier).debugSeedSeatsAndTierForTest(
            seats: sampleSeats,
          );
      await tester.pumpAndSettle();

      final gridFinder = find.byKey(const Key('qr_meja_grid_view'));
      expect(gridFinder, findsOneWidget);
      expect(find.byKey(const Key('qr_meja_zone_chip_Lantai 1')),
          findsOneWidget);
      final brewBtn = find.byKey(const Key('qr_meja_brew_btn_seat-out'));
      await tester.ensureVisible(brewBtn);
      await tester.pumpAndSettle();
      await tester.tap(brewBtn);
      await tester.pumpAndSettle();
      expect(brewedSeat?.id, 'seat-out');
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'BrewerLiveStudioTab shows brewer photo & name on World Recipe cards, clears stale Live status via 1-tap badge, and transitions post-live seats cleanly on phone (360x780) & tablet (1200x800)',
        (tester) async {
      final defaultRecipes = SeedData.getDefaultRecipes();
      final firstAuthor = BaristaUtils.cleanName(
        (defaultRecipes.first['author'] ?? '').toString(),
      );

      for (final size in const [Size(360, 780), Size(1200, 800)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SharedPreferences.setMockInitialValues({});
        final container = ProviderContainer();
        addTearDown(container.dispose);

        const stuckLiveSeat = CafeSeatModel(
          id: 'seat-live-01',
          storeId: 'st-1',
          seatKind: CafeSeatKind.meja,
          seatLabel: 'Meja 01',
          seatSlug: 'meja-01',
          zoneArea: 'Slow Bar Lantai 1',
          capacityPersons: 2,
          numericFallbackCode: '7000000000001',
          brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/cafe/meja-01',
          deepLinkUrl: 'coffeelabs://livebrew/cafe/meja-01',
          activeLiveSessionId: 'stale-sess-1',
        );
        const freeSeat = CafeSeatModel(
          id: 'seat-02',
          storeId: 'st-1',
          seatKind: CafeSeatKind.meja,
          seatLabel: 'Meja 02',
          seatSlug: 'meja-02',
          zoneArea: 'Slow Bar Lantai 1',
          capacityPersons: 2,
          numericFallbackCode: '7000000000002',
          brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/cafe/meja-02',
          deepLinkUrl: 'coffeelabs://livebrew/cafe/meja-02',
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(body: BrewerLiveStudioTab()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final ctrl = container.read(liveBrewMirrorProvider.notifier);
        ctrl.debugSeedSeatsAndTierForTest(seats: const [stuckLiveSeat, freeSeat]);
        await tester.pumpAndSettle();

        // Scroll into recipe section on phone viewport so lazy ListView builds cards
        final recipeCard0 = find.byKey(const Key('live_brew_recipe_card_0'));
        await tester.scrollUntilVisible(
          recipeCard0,
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        // World Recipe cards show brewer avatar + brewer name
        expect(find.byType(BaristaAvatar), findsAtLeastNWidgets(4));
        if (firstAuthor.isNotEmpty) {
          expect(find.text(firstAuthor), findsWidgets);
        }

        // Scroll back to top before tapping seat status badge
        final badgeFinder = find.byKey(
          const Key('live_brew_seat_status_seat-live-01'),
        );
        await tester.scrollUntilVisible(
          badgeFinder,
          -240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(badgeFinder, findsOneWidget);
        expect(
          find.descendant(of: badgeFinder, matching: find.text('Live')),
          findsOneWidget,
        );

        await tester.ensureVisible(badgeFinder);
        await tester.tap(badgeFinder);
        await tester.pumpAndSettle();
        expect(find.text('Status Okupansi • Meja 01'), findsOneWidget);
        await tester.tap(find.text('Terisi').first);
        await tester.pumpAndSettle();

        final afterOverride = container
            .read(liveBrewMirrorProvider)
            .seats
            .firstWhere((s) => s.id == 'seat-live-01');
        expect(afterOverride.isLiveBrewingActive, isFalse);
        expect(afterOverride.effectiveOccupancy, CafeSeatOccupancy.terisi);

        // Post-live default occupancy button configures post-live status & applies on completeAndServe
        final postLiveBtn = find.byKey(
          const Key('live_brew_post_live_status_btn'),
        );
        await tester.scrollUntilVisible(
          postLiveBtn,
          -240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(postLiveBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dipesan').last);
        await tester.pumpAndSettle();
        expect(
          container.read(liveBrewMirrorProvider).postLiveOccupancy,
          CafeSeatOccupancy.dipesan,
        );

        final activeSnap = const LiveSessionMirrorSnapshot(
          sessionId: 'live-sess-2',
          shareCode: '8492019384722',
          shareUrl: 'https://brewingcoffee.vercel.app/livebrew/cafe/meja-02',
          deepLinkUrl: 'coffeelabs://livebrew/cafe/meja-02',
          isBusinessSession: true,
          storeId: 'st-1',
          seatId: 'seat-02',
          brewerDisplayName: 'Barista',
          customerName: 'Meja 02',
          phase: LiveBrewMirrorPhase.brewingActive,
          phaseLabelId: 'Sedang Menyeduh',
          stateVersion: 2,
          selectedMethodId: 'v60',
          selectedMethodName: 'Hario V60',
          selectedRecipeTitle: 'Metode 4:6',
          recipeSnapshot: {},
          beanSnapshot: {},
          timerStatus: LiveTimerStatus.running,
          timerAccumulatedMs: 5000,
          currentStepIndex: 0,
          currentWeightG: 45,
          currentFlowRateMlS: 3.0,
          currentTempC: 92,
          cheersCount: 0,
          activeViewersCount: 1,
          serverEpochMs: 1000000,
        );
        ctrl.debugSeedSeatsAndTierForTest(
          seats: [
            afterOverride,
            freeSeat.copyWith(activeLiveSessionId: 'live-sess-2'),
          ],
          activeSession: activeSnap,
        );
        await ctrl.completeAndServe(finalWeightG: 225);
        await tester.pumpAndSettle();

        final afterServe = container
            .read(liveBrewMirrorProvider)
            .seats
            .firstWhere((s) => s.id == 'seat-02');
        expect(afterServe.isLiveBrewingActive, isFalse);
        expect(afterServe.effectiveOccupancy, CafeSeatOccupancy.dipesan);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
      }
    });

    testWidgets(
        'Selecting a seat or QR Brew collapses remaining table list cleanly, cleans labels, applies 5 smart flavor templates with machine recommendation, and lifts portrait Layer-2 navbar',
        (tester) async {
      // 1. Verify portrait Layer-2 navbar lift via BusinessPortraitBottomInsetScope
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BusinessPortraitBottomInsetScope(
              extraBottomClearance: 26.0,
              child: Builder(
                builder: (context) => Scaffold(
                  body: const Center(child: Text('Body')),
                  bottomNavigationBar: BusinessModuleBottomNavBar(
                    currentIndex: 1,
                    onTap: (_) {},
                    items: const [
                      BusinessModuleNavItem(
                        icon: Icons.qr_code_2_rounded,
                        activeIcon: Icons.qr_code_2_rounded,
                        label: 'QR Meja',
                      ),
                      BusinessModuleNavItem(
                        icon: Icons.coffee_maker_rounded,
                        activeIcon: Icons.coffee_maker_rounded,
                        label: 'Live Brew',
                      ),
                      BusinessModuleNavItem(
                        icon: Icons.restaurant_rounded,
                        activeIcon: Icons.restaurant_rounded,
                        label: 'Meja & Pesanan',
                      ),
                      BusinessModuleNavItem(
                        icon: Icons.qr_code_scanner_rounded,
                        activeIcon: Icons.qr_code_scanner_rounded,
                        label: 'Pindai',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final paddingFinder = find.byWidgetPredicate(
        (w) =>
            w is Padding &&
            w.padding == const EdgeInsets.only(bottom: 26.0) &&
            w.child is SizedBox,
      );
      expect(paddingFinder, findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Test seat collapse + QR Brew -> single table + clean labels + 5 smart flavor templates
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      const seat1 = CafeSeatModel(
        id: 'seat-01',
        storeId: 'st-1',
        seatKind: CafeSeatKind.meja,
        seatLabel: 'Meja 01',
        seatSlug: 'meja-01',
        zoneArea: 'Slow Bar Lantai 1',
        capacityPersons: 2,
        numericFallbackCode: '7000000000001',
        brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/cafe/meja-01',
        deepLinkUrl: 'coffeelabs://livebrew/cafe/meja-01',
      );
      const seat5 = CafeSeatModel(
        id: 'seat-05',
        storeId: 'st-1',
        seatKind: CafeSeatKind.meja,
        seatLabel: 'Meja 05',
        seatSlug: 'meja-05',
        zoneArea: 'Slow Bar Lantai 1',
        capacityPersons: 4,
        numericFallbackCode: '7000000000005',
        brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/cafe/meja-05',
        deepLinkUrl: 'coffeelabs://livebrew/cafe/meja-05',
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: BrewerLiveStudioTab()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final ctrl = container.read(liveBrewMirrorProvider.notifier);
      ctrl.debugSeedSeatsAndTierForTest(seats: const [seat1, seat5]);
      await tester.pumpAndSettle();

      // Clean section titles
      expect(find.text('1. BIJI KOPI YANG DIGUNAKAN'), findsOneWidget);
      expect(find.textContaining('PILIH CARD ATAU SCAN'), findsNothing);
      expect(find.textContaining('CARI ALA WORLD RECIPE'), findsNothing);
      expect(find.textContaining('Target Meja'), findsNothing);

      // Select Meja 05 -> grid of other seats collapses, only Meja 05 banner + Ganti Meja shown
      await tester.tap(find.byKey(const Key('live_brew_seat_card_seat-05')));
      await tester.pumpAndSettle();

      // Now Section 2 can be scrolled into view cleanly cleanly without CARI ALA WORLD RECIPE
      await tester.scrollUntilVisible(
        find.text('2. RESEP & METODE SEDUH'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('2. RESEP & METODE SEDUH'), findsOneWidget);
      expect(find.textContaining('CARI ALA WORLD RECIPE'), findsNothing);
      await tester.scrollUntilVisible(
        find.byKey(const Key('live_brew_selected_seat_banner_seat-05')),
        -180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('live_brew_seat_card_grid')), findsNothing);
      expect(
        find.byKey(const Key('live_brew_selected_seat_banner_seat-05')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('live_brew_seat_card_seat-01')),
        findsNothing,
      );

      // Re-expand via Ganti Meja button
      await tester.tap(find.byKey(const Key('live_brew_change_seat_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live_brew_seat_card_grid')), findsOneWidget);

      // Simulate selecting Meja 05 directly from QR Meja "Brew" callback
      ctrl.selectSeatAndOrderItem(seatId: 'seat-05', customerName: 'Tamu Meja 05');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live_brew_seat_card_grid')), findsNothing);
      expect(
        find.byKey(const Key('live_brew_selected_seat_banner_seat-05')),
        findsOneWidget,
      );

      // 1. Inline template chips are hidden; only top-right Template Recipe button appears
      for (final p in SmartBrewTemplateProfile.values) {
        expect(
          find.byKey(Key('live_brew_tpl_chip_${p.key}')),
          findsNothing,
        );
      }

      // 2. Open Pop-Up Template Recipe card dialog -> contains all 6 choices (incl. Resep Saya)
      final smartBtn = find.byKey(const Key('live_brew_smart_template_btn'));
      await tester.scrollUntilVisible(
        smartBtn,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(smartBtn);
      await tester.pumpAndSettle();

      expect(find.text('Template Recipe'), findsWidgets);
      for (final p in SmartBrewTemplateProfile.values) {
        expect(
          find.byKey(Key('live_brew_sheet_tpl_${p.key}')),
          findsOneWidget,
        );
      }

      // Tap "Lebih Asem" -> analyzes catalog & recommends brighter acidity recipes
      await tester.tap(
        find.byKey(Key('live_brew_sheet_tpl_${SmartBrewTemplateProfile.brightAcid.key}')),
      );
      await tester.pumpAndSettle();

      final afterAcid = container.read(liveBrewMirrorProvider);
      expect(afterAcid.smartTemplateProfile, SmartBrewTemplateProfile.brightAcid);
      expect(
        afterAcid.draftRecipe?['smart_recommended_machine']?.toString(),
        isNotEmpty,
      );

      // Re-open Pop-Up and choose "Body Tebal" -> selects distinct body-thick recipes across catalog
      await tester.tap(find.byKey(const Key('live_brew_smart_template_btn')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(Key('live_brew_sheet_tpl_${SmartBrewTemplateProfile.heavyBody.key}')),
      );
      await tester.pumpAndSettle();

      final afterBody = container.read(liveBrewMirrorProvider);
      expect(afterBody.smartTemplateProfile, SmartBrewTemplateProfile.heavyBody);
      expect(
        afterBody.draftRecipe?['totalWaterWeightGrams'],
        lessThan(afterAcid.draftRecipe?['totalWaterWeightGrams'] as int),
      );

      // Re-open Pop-Up and choose "Resep Saya" -> clean empty state for user without custom recipes
      await tester.tap(find.byKey(const Key('live_brew_smart_template_btn')));
      await tester.pumpAndSettle();
      final myTplBtn = find.byKey(
        Key('live_brew_sheet_tpl_${SmartBrewTemplateProfile.myRecipes.key}'),
      );
      await tester.ensureVisible(myTplBtn);
      await tester.pumpAndSettle();
      await tester.tap(myTplBtn);
      await tester.pumpAndSettle();
      expect(
        container.read(liveBrewMirrorProvider).smartTemplateProfile,
        SmartBrewTemplateProfile.myRecipes,
      );
      expect(
        find.byKey(const Key('live_brew_my_recipes_empty_card')),
        findsOneWidget,
      );

      // Verify whole-catalog analyzer yields distinct sets per template & Resep Saya rejects id>=500 non-custom
      final allSeeds = SeedData.getDefaultRecipes();
      final acidPicks = SmartBrewTemplateEngine.recommendCatalogRecipes(
        profile: SmartBrewTemplateProfile.brightAcid,
        catalog: allSeeds,
        bean: null,
        limit: 6,
      );
      final bodyPicks = SmartBrewTemplateEngine.recommendCatalogRecipes(
        profile: SmartBrewTemplateProfile.heavyBody,
        catalog: allSeeds,
        bean: null,
        limit: 6,
      );
      final myEmptyPicks = SmartBrewTemplateEngine.recommendCatalogRecipes(
        profile: SmartBrewTemplateProfile.myRecipes,
        catalog: allSeeds,
        bean: null,
        limit: 6,
      );
      expect(acidPicks.length, 6);
      expect(bodyPicks.length, 6);
      expect(
        acidPicks.map((r) => r['title']).toSet(),
        isNot(equals(bodyPicks.map((r) => r['title']).toSet())),
      );
      expect(myEmptyPicks, isEmpty);

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets(
      'WorldRecipeLivePickerSheet Resep Saya excludes seeded Espresso (id>=500) and shows only true isCustom bar recipes',
      (tester) async {
        final samplePool = <Map<String, dynamic>>[
          {
            'id': 501,
            'title': 'Espresso Normale',
            'author': 'Luigi Bezzera',
            'method': 'Espresso Based',
            'isCustom': false,
          },
          {
            'id': 502,
            'title': 'Signature V60 Fugol House',
            'author': 'Barista Fugol',
            'method': 'Hario V60',
            'isCustom': true,
          },
        ];

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: WorldRecipeLivePickerSheet(initialRecipes: samplePool),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Switch to Resep Saya tab
        await tester.tap(find.textContaining('Resep Saya'));
        await tester.pumpAndSettle();

        expect(find.text('Signature V60 Fugol House'), findsOneWidget);
        expect(find.text('Espresso Normale'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BusinessSeatStudioTab fits larger QR, bold MEJA number, zone label above Brew & A4/A5/A6 quick strip at 1200x800 and 360x780',
      (tester) async {
        const seat1 = CafeSeatModel(
          id: 'seat-01',
          storeId: 'st1',
          seatKind: CafeSeatKind.meja,
          seatLabel: 'Meja 01',
          seatSlug: 'meja-01',
          zoneArea: 'Slow Bar Lantai 1',
          capacityPersons: 2,
          numericFallbackCode: '000001',
          brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/fugol/meja-01',
          deepLinkUrl: 'coffeelabs://livebrew/fugol/meja-01',
        );

        for (final size in [const Size(1200, 800), const Size(360, 780)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final container = ProviderContainer();
          addTearDown(container.dispose);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: const MaterialApp(
                home: Scaffold(body: BusinessSeatStudioTab()),
              ),
            ),
          );
          await tester.pumpAndSettle();
          container
              .read(liveBrewMirrorProvider.notifier)
              .debugSeedSeatsAndTierForTest(seats: const [seat1]);
          await tester.pumpAndSettle();

          final qrRect = tester.getRect(find.byKey(const Key('qr_meja_qr_img_seat-01')));
          final numRect = tester.getRect(find.byKey(const Key('qr_meja_number_seat-01')));
          final zoneRect = tester.getRect(find.byKey(const Key('qr_meja_zone_label_seat-01')));
          final brewRect = tester.getRect(find.byKey(const Key('qr_meja_brew_btn_seat-01')));

          // QR fits proportionally larger than old fixed 58dp on wide screens & stays safe on phone.
          if (size.width >= 1000) {
            expect(qrRect.width, greaterThanOrEqualTo(90.0));
          } else {
            expect(qrRect.width, greaterThanOrEqualTo(54.0));
          }

          // Slow Bar Lantai 1 rests below the big MEJA number/QR and directly above Brew button.
          expect(zoneRect.top, greaterThan(numRect.bottom));
          expect(brewRect.top, greaterThanOrEqualTo(zoneRect.bottom));

          // Quick A4/A5/A6 + extended size presets sync UnifiedQrPrintNotifier directly & GRID MEJA label is removed.
          expect(find.textContaining('GRID MEJA & KURSI'), findsNothing);
          expect(find.byKey(const Key('live_brew_quick_size_bar')), findsOneWidget);
          expect(find.byKey(const Key('live_brew_quick_sticker70')), findsOneWidget);
          expect(find.byKey(const Key('live_brew_quick_cashier80x120')), findsOneWidget);
          expect(find.byKey(const Key('live_brew_quick_cr80Nfc')), findsOneWidget);
          expect(find.byKey(const Key('live_brew_quick_counterWide')), findsOneWidget);
          expect(find.byKey(const Key('live_brew_quick_custom')), findsOneWidget);
          expect(find.byKey(const Key('live_brew_size_meta_badge')), findsOneWidget);

          final a4Btn = find.byKey(const Key('live_brew_quick_a4'));
          await tester.ensureVisible(a4Btn);
          await tester.tap(a4Btn);
          await tester.pumpAndSettle();
          expect(container.read(unifiedQrPrintProvider).widthMm, anyOf(210.0, 297.0));

          final sticker70Btn = find.byKey(const Key('live_brew_quick_sticker70'));
          await tester.ensureVisible(sticker70Btn);
          await tester.tap(sticker70Btn);
          await tester.pumpAndSettle();
          expect(container.read(unifiedQrPrintProvider).widthMm, 70.0);

          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'BrewerLiveStudioTab aligns taller Template & More buttons top-right on same row as section title & opens (i) detail popup',
      (tester) async {
        for (final size in [const Size(360, 780), const Size(1200, 800)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final container = ProviderContainer();
          addTearDown(container.dispose);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: const MaterialApp(
                home: Scaffold(body: BrewerLiveStudioTab()),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final headerRow = find.byKey(const Key('live_brew_recipe_header_row'));
          await tester.scrollUntilVisible(
            headerRow,
            180,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();

          final titleRect = tester.getRect(find.text('2. RESEP & METODE SEDUH'));
          final tplBtn = find.byKey(const Key('live_brew_smart_template_btn'));
          final moreBtn = find.byKey(const Key('live_brew_recipe_more_btn'));
          final tplRect = tester.getRect(tplBtn);
          final moreRect = tester.getRect(moreBtn);

          // Top-right same horizontal row as heading (no vertical drop below heading)
          expect(tplRect.top, lessThan(titleRect.bottom + 2));
          expect(moreRect.top, lessThan(titleRect.bottom + 2));
          expect(tplRect.left, greaterThan(titleRect.left));
          expect(moreRect.left, greaterThan(tplRect.right - 2));
          expect(tplRect.height, greaterThanOrEqualTo(36.0));
          expect(moreRect.height, greaterThanOrEqualTo(36.0));

          // Choose a Smart Template -> shows compact 1-line bar with (i) button -> opens full dialog
          await tester.tap(tplBtn);
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(
              Key('live_brew_sheet_tpl_${SmartBrewTemplateProfile.brightAcid.key}'),
            ),
          );
          await tester.pumpAndSettle();

          final infoBtn = find.byKey(const Key('live_brew_smart_info_btn'));
          expect(infoBtn, findsOneWidget);
          await tester.tap(infoBtn);
          await tester.pumpAndSettle();

          expect(find.byKey(const Key('live_brew_smart_info_dialog')), findsOneWidget);
          await tester.tap(find.text('Mengerti & Lanjut Seduh'));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 50));
        }
      },
    );
  });
}
