import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coffee_hub_mobile/features/business_pos/models/business_enterprise_models.dart';
import 'package:coffee_hub_mobile/features/business_pos/models/business_stock_models.dart';
import 'package:coffee_hub_mobile/features/business_pos/providers/business_enterprise_provider.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_cashier_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_display_hub_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_finance_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/services/brand_logo_palette_service.dart';
import 'package:coffee_hub_mobile/features/business_pos/services/business_stock_service.dart';
import 'package:coffee_hub_mobile/features/live_brew/domain/live_brew_mirror_models.dart';
import 'package:coffee_hub_mobile/features/review_studio/domain/review_studio_models.dart';
import 'package:coffee_hub_mobile/features/review_studio/presentation/screens/google_review_qr_studio_screen.dart';
import 'package:coffee_hub_mobile/features/table_qr_suite/domain/table_qr_suite_models.dart';
import 'package:coffee_hub_mobile/features/table_qr_suite/presentation/screens/all_in_one_table_qr_studio_screen.dart';
import 'package:coffee_hub_mobile/features/waiter_call/domain/waiter_call_models.dart';
import 'package:coffee_hub_mobile/features/waiter_call/presentation/screens/waiter_call_studio_screen.dart';
import 'package:coffee_hub_mobile/utils/barista_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Daily Scoping, Custom Categories & Stock Upgrades', () {
    test('summaryForPeriod isolates Hari Ini vs Kemarin & zero dummy for non-demo', () {
      final now = DateTime(2026, 12, 3, 14, 0);
      final yesterday = DateTime(2026, 12, 2, 16, 30);
      final older = DateTime(2026, 11, 20, 11, 0);

      final state = BusinessEnterpriseState(
        cardPrefs: const [],
        baselineActive: true,
        isDemoUser: false,
        loaded: true,
        entries: [
          BusinessFinanceEntry(
            id: 'e-today',
            title: 'V60 Gesha Today',
            category: 'Penjualan POS',
            amountRp: 45000,
            cogsRp: 12000,
            isIncome: true,
            paymentMethod: 'QRIS',
            cupsCount: 1,
            timestamp: now,
          ),
          BusinessFinanceEntry(
            id: 'e-yest',
            title: 'Latte Yesterday',
            category: 'Penjualan POS',
            amountRp: 32000,
            cogsRp: 9000,
            isIncome: true,
            paymentMethod: 'Cash',
            cupsCount: 1,
            timestamp: yesterday,
          ),
          BusinessFinanceEntry(
            id: 'e-old-opex',
            title: 'Filter Paper Restock',
            category: 'Operasional',
            amountRp: 25000,
            isIncome: false,
            timestamp: older,
          ),
        ],
      );

      final todaySum = state.summaryForPeriod('Hari Ini', referenceNow: now);
      expect(todaySum.salesRp, 45000);
      expect(todaySum.cupsCount, 1);

      final yestSum = state.summaryForPeriod('Kemarin', referenceNow: now);
      expect(yestSum.salesRp, 32000);
      expect(yestSum.cupsCount, 1);

      final allSum = state.summaryForPeriod('Semua', referenceNow: now);
      expect(allSum.salesRp, 77000);
      expect(allSum.opexRp, 25000);
    });

    test('POS layout, owner categories, and Stock custom categories persist cleanly', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(businessEnterpriseProvider.notifier);
      await ctrl.setPosLayout(menuColumns: 5, cartWidthPercent: 0.42);
      await ctrl.addCustomMenuCategory('Signature Mocktail');
      await ctrl.toggleMenuCategory('Food');

      final settings = container.read(businessEnterpriseProvider).settings;
      expect(settings.posMenuColumns, 5);
      expect(settings.posCartWidthPercent, closeTo(0.42, 0.001));
      expect(settings.availableMenuCategories, contains('Signature Mocktail'));
      expect(settings.availableMenuCategories, isNot(contains('Food')));

      await BusinessStockService.addCustomCategory('Topping Pastry');
      final stockCats = await BusinessStockService.loadCustomCategories();
      expect(stockCats, contains('Topping Pastry'));

      await BusinessStockService.saveGridColumns(4);
      expect(await BusinessStockService.loadGridColumns(), 4);

      final stock = StockItem(
        id: 'st-1',
        name: 'Cream Cheese',
        category: StockCategory.dairy,
        customCategoryName: 'Topping Pastry',
        currentQty: 500,
        minQty: 100,
        unit: 'g',
        costPerUnit: 80,
        lastUpdated: DateTime(2026, 12, 3),
      );
      expect(stock.displayCategoryLabel, 'Topping Pastry');
      expect(stock.totalAssetValueRp, 40000);
    });
  });

  group('Live Brew Seat Parsing, Occupancy, Brand Palette & Canonical Grind', () {
    test('CafeSeatModel parses seat number & computes effective occupancy cleanly', () {
      const seat = CafeSeatModel(
        id: 's-08',
        storeId: 'store-1',
        seatKind: CafeSeatKind.meja,
        seatLabel: 'Meja 08',
        seatSlug: 'meja-08',
        zoneArea: 'Slow Bar',
        capacityPersons: 2,
        numericFallbackCode: '000008',
        brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/fugol/meja-08',
        deepLinkUrl: 'coffeelabs://livebrew/fugol/meja-08',
      );
      expect(seat.parsedDisplayLabel.prefix, 'MEJA');
      expect(seat.parsedDisplayLabel.number, '08');
      expect(seat.effectiveOccupancy, CafeSeatOccupancy.tersedia);

      final reserved = seat.copyWith(manualOccupancy: CafeSeatOccupancy.dipesan);
      expect(reserved.effectiveOccupancy, CafeSeatOccupancy.dipesan);

      final active = seat.copyWith(activeLiveSessionId: 'sess-123');
      expect(active.effectiveOccupancy, CafeSeatOccupancy.terisi);

      final cleared = active.copyWith(
        clearActiveLiveSession: true,
        clearManualOccupancy: true,
      );
      expect(cleared.isLiveBrewingActive, isFalse);
      expect(cleared.effectiveOccupancy, CafeSeatOccupancy.tersedia);
    });

    test('BrandLogoPaletteService extracts vibrant palette from synthetic PNG logo', () {
      final image = img.Image(width: 24, height: 24);
      img.fill(image, color: img.ColorRgb8(28, 124, 84)); // Vibrant forest green
      final bytes = Uint8List.fromList(img.encodePng(image));

      final palette = BrandLogoPaletteService.extractFromImageBytes(bytes);
      expect(palette.accentColor.toARGB32(), isNonZero);
      expect(palette.surfaceColor.computeLuminance(), greaterThan(0.8));
      expect(palette.accentHex.startsWith('#'), isTrue);
    });

    test('BaristaUtils.shortGrindLabel hides Comandante/Click jargon on feed cards', () {
      expect(BaristaUtils.shortGrindLabel('Comandante 24 Klik'), 'Medium');
      expect(BaristaUtils.shortGrindLabel('Comandante 30 Klik'), 'Medium-Coarse');
      expect(BaristaUtils.shortGrindLabel('Medium-Fine (21 Klik C40)'), 'Medium-Fine');
      expect(BaristaUtils.shortGrindLabel('Fine'), 'Fine');
    });

    test('All 3 QR studios expose expanded theme counts', () {
      expect(WaiterStickerTemplate.values.length, greaterThanOrEqualTo(8));
      expect(ReviewCardTemplateKind.values.length, greaterThanOrEqualTo(7));
      expect(TableQrSuiteTheme.values.length, greaterThanOrEqualTo(10));
    });
  });

  group('Responsive Smoke Tests Across Upgraded Screens (360x780 & 1024x768)', () {
    testWidgets('BusinessDisplayHubScreen removes old simulation copy & renders cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: BusinessDisplayHubScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('SIMULASI TAMPILAN PELANGGAN'), findsNothing);
      expect(find.text('Luncurkan Layar Penuh Kiosk AOD'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BusinessFinanceScreen renders responsive cards without overflow on 360x780', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: BusinessFinanceScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kemarin'), findsOneWidget);
      expect(find.text('Tanggal'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BusinessCashierScreen renders icons and single-row POS controls cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: BusinessCashierScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dine-In'), findsOneWidget);
      expect(find.text('Takeaway'), findsOneWidget);
      expect(find.text('Delivery'), findsOneWidget);
      expect(find.text('PIN Kiosk: 1234'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QR Studios expose brand palette buttons & 3-in-1 Maps/Radar integration', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: WaiterCallStudioScreen(previewOnly: true)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('waiter_auto_brand_palette_btn')), findsOneWidget);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: GoogleReviewQrStudioScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('review_nav_design')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('review_auto_brand_palette_btn')), findsOneWidget);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: AllInOneTableQrStudioScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('table_qr_nav_design')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('table_qr_auto_brand_palette_btn')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(const Key('table_qr_auto_brand_palette_btn')), findsOneWidget);

      await tester.tap(find.byKey(const Key('table_qr_nav_settings')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('table_qr_maps_url_field')), findsOneWidget);
      expect(find.byKey(const Key('table_qr_radar_picker_btn')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
