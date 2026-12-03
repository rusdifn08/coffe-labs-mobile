import 'dart:convert';
import 'dart:typed_data';

import 'package:coffee_hub_mobile/core/qr_export/unified_qr_print_models.dart';
import 'package:coffee_hub_mobile/features/plan_hub/presentation/screens/business_plan_hub_screen.dart';
import 'package:coffee_hub_mobile/features/table_qr_suite/data/table_qr_suite_pdf_exporter.dart';
import 'package:coffee_hub_mobile/features/table_qr_suite/domain/table_qr_suite_models.dart';
import 'package:coffee_hub_mobile/features/table_qr_suite/presentation/controllers/table_qr_suite_controller.dart';
import 'package:coffee_hub_mobile/features/table_qr_suite/presentation/screens/all_in_one_table_qr_studio_screen.dart';
import 'package:coffee_hub_mobile/features/table_qr_suite/presentation/widgets/all_in_one_table_qr_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('3-in-1 Table QR Domain & PDF Exporter', () {
    test('Resolves Live Brew, Waiter Call, and Google Review URLs consistently per seat', () {
      const seat5 = TableQrSeatItem(
        seatLabel: 'VIP 05',
        seatSlug: 'vip-05',
        zoneArea: 'Outdoor',
      );
      const cfg = TableQrSuiteConfig(
        cafeDisplayName: 'Kopi Senja Roastery',
        cafeSlug: 'kopi-senja',
        googleReviewUrl:
            'https://search.google.com/local/writereview?placeid=ChIJTest1234567890',
        seats: [seat5],
      );

      expect(
        cfg.urlFor(TableQrKind.liveBrew),
        'https://brewingcoffee.vercel.app/livebrew/kopi-senja/vip-05',
      );
      expect(
        cfg.urlFor(TableQrKind.waiterCall),
        'https://brewingcoffee.vercel.app/call/kopi-senja/vip-05',
      );
      expect(
        cfg.urlFor(TableQrKind.googleReview),
        'https://search.google.com/local/writereview?placeid=ChIJTest1234567890',
      );
    });

    test('Flags safe-scan warning when card size shrinks below 22mm QR threshold', () {
      const a5Landscape = TableQrSuiteConfig(
        sizePreset: TableQrPrintSizePreset.tentA5Landscape,
        widthMm: 210,
        heightMm: 148,
        arrangement: TableQrLayoutArrangement.threeColumnsHorizontal,
      );
      expect(a5Landscape.estimatedMinQrWidthMm(), greaterThanOrEqualTo(22.0));
      expect(a5Landscape.isBelowSafeScanThreshold, isFalse);

      const tinyThreeCol = TableQrSuiteConfig(
        sizePreset: TableQrPrintSizePreset.custom,
        widthMm: 70,
        heightMm: 70,
        arrangement: TableQrLayoutArrangement.threeColumnsHorizontal,
      );
      expect(tinyThreeCol.estimatedMinQrWidthMm(), lessThan(22.0));
      expect(tinyThreeCol.isBelowSafeScanThreshold, isTrue);
    });

    test('JSON roundtrip preserves theme, arrangement, batch seats & custom accent', () {
      const original = TableQrSuiteConfig(
        cafeDisplayName: 'Studio Slow Bar',
        cafeSlug: 'studio-slow-bar',
        theme: TableQrSuiteTheme.emeraldBotanical,
        arrangement: TableQrLayoutArrangement.oneFeaturedTwoSecondary,
        featuredQr: TableQrKind.googleReview,
        customAccentHex: '#C2410C',
        wifiSsid: 'StudioGuest',
        wifiPassword: 'espresso123',
        seats: [
          TableQrSeatItem(seatLabel: 'Meja 01', seatSlug: 'meja-01'),
          TableQrSeatItem(seatLabel: 'Meja 02', seatSlug: 'meja-02', zoneArea: 'Bar'),
        ],
        selectedSeatIndex: 1,
        sizePreset: TableQrPrintSizePreset.tentA5Portrait,
        widthMm: 148,
        heightMm: 210,
      );

      final restored = TableQrSuiteConfig.fromJson(
        Map<String, dynamic>.from(jsonDecode(original.toJsonString()) as Map),
      );
      expect(restored.cafeDisplayName, 'Studio Slow Bar');
      expect(restored.theme, TableQrSuiteTheme.emeraldBotanical);
      expect(
        restored.arrangement,
        TableQrLayoutArrangement.oneFeaturedTwoSecondary,
      );
      expect(restored.featuredQr, TableQrKind.googleReview);
      expect(restored.customAccentHex, '#C2410C');
      expect(restored.seats.length, 2);
      expect(restored.activeSeat.seatSlug, 'meja-02');
    });

    test('Generates valid vector PDFs across all 6 themes, 3 arrangements & A4 batch sheets', () async {
      final sampleImg = img.Image(width: 80, height: 80);
      img.fill(sampleImg, color: img.ColorRgb8(212, 163, 115));
      final jpgLogo = Uint8List.fromList(img.encodeJpg(sampleImg));

      for (final theme in TableQrSuiteTheme.values) {
        final cfg = TableQrSuiteConfig(
          theme: theme,
          arrangement: TableQrLayoutArrangement.values[theme.index % 3],
          logoBase64: base64Encode(jpgLogo),
          wifiSsid: 'CoffeeLabs-5G',
          wifiPassword: 'v60',
          seats: List.generate(
            4,
            (i) => TableQrSeatItem.fromNumber(i + 1),
          ),
        );

        final singlePdf = await TableQrSuitePdfExporter.buildExactSizePdf(cfg);
        expect(singlePdf.length, greaterThan(1500));
        expect(utf8.decode(singlePdf.sublist(0, 5)), '%PDF-');

        final batchPdf = await TableQrSuitePdfExporter.buildExactSizePdf(
          cfg,
          seatsToExport: cfg.seats,
        );
        expect(batchPdf.length, greaterThan(singlePdf.length));
        expect(utf8.decode(batchPdf.sublist(0, 5)), '%PDF-');

        final sheetA4 = await TableQrSuitePdfExporter.buildAutoImpositionSheetPdf(
          cfg,
          sheetFormat: SheetPaperFormat.a4,
          seatsToPack: cfg.seats,
        );
        expect(sheetA4.length, greaterThan(1500));
        expect(utf8.decode(sheetA4.sublist(0, 5)), '%PDF-');
      }
    });

    test('Controller batch generation, Google link parsing & minimum-1-QR guard', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(tableQrSuiteProvider.notifier);
      ctrl.generateBatchSeats(prefix: 'Meja', startNumber: 1, count: 6, zoneArea: 'Indoor');
      expect(container.read(tableQrSuiteProvider).config.seats.length, 6);
      expect(
        container.read(tableQrSuiteProvider).config.seats.last.seatSlug,
        'meja-06',
      );

      ctrl.applyGoogleReviewLinkInput(
        'https://search.google.com/local/writereview?placeid=ChIJN1t_tDeuEmsRUsoyG83frY4',
      );
      expect(
        container.read(tableQrSuiteProvider).config.googleReviewUrl,
        contains('ChIJN1t_tDeuEmsRUsoyG83frY4'),
      );

      ctrl.toggleQr(TableQrKind.liveBrew);
      ctrl.toggleQr(TableQrKind.googleReview);
      expect(
        container.read(tableQrSuiteProvider).config.activeQrs,
        equals([TableQrKind.waiterCall]),
      );

      // Attempting to turn off the last active QR should be blocked gracefully.
      ctrl.toggleQr(TableQrKind.waiterCall);
      expect(
        container.read(tableQrSuiteProvider).config.activeQrs,
        equals([TableQrKind.waiterCall]),
      );
      expect(
        container.read(tableQrSuiteProvider).errorMessage,
        isNotNull,
      );
    });
  });

  group('3-in-1 Table QR Studio & Business Hub UI (360x780)', () {
    testWidgets('BusinessPlanHubScreen displays Studio QR Meja 3-in-1 without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: BusinessPlanHubScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('biz_card_all_in_one_qr')), findsOneWidget);
      expect(find.text('Studio QR Meja 3-in-1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'AllInOneTableQrStudioScreen renders 3 QR codes in 1 card and switches all themes/layouts/tabs cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: AllInOneTableQrStudioScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Studio QR Meja 3-in-1'), findsOneWidget);
      expect(find.byType(AllInOneTableQrCard), findsOneWidget);
      // All 3 QR codes are rendered simultaneously in one card.
      expect(find.byType(QrImageView), findsNWidgets(3));

      Future<void> scrollAndTap(String keyName) async {
        final finder = find.byKey(Key(keyName));
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      // 1. Default tab QR Code: displays ONLY the QR Code card + seat switcher (no editor form clutter)
      await scrollAndTap('table_qr_nav_qrcode');
      expect(find.byKey(const Key('table_qr_only_stage')), findsOneWidget);
      expect(find.byType(AllInOneTableQrCard), findsOneWidget);
      expect(find.text('Aktifkan & Kustomisasi 3 QR Sekaligus'), findsNothing);

      // 2. Design Card tab: switch themes, arrangements & view size presets
      await tester.tap(find.byKey(const Key('table_qr_nav_design')));
      await tester.pumpAndSettle();

      await scrollAndTap('table_qr_theme_walnut_wood');
      await scrollAndTap('table_qr_theme_clean_white_mono');

      await scrollAndTap('table_qr_arr_featured_plus_two');
      expect(find.byType(QrImageView), findsNWidgets(3));

      await scrollAndTap('table_qr_arr_vertical_stack');
      expect(find.byType(QrImageView), findsNWidgets(3));

      await tester.ensureVisible(
        find.text('1. Preset Ukuran Fisik Kartu / Tent'),
      );
      expect(
        find.text('1. Preset Ukuran Fisik Kartu / Tent'),
        findsOneWidget,
      );

      // 3. Pengaturan tab: QR links integration, Branding, Wi-Fi & Seats
      await tester.tap(find.byKey(const Key('table_qr_nav_settings')));
      await tester.pumpAndSettle();
      expect(find.text('Aktifkan & Kustomisasi 3 QR Sekaligus'), findsOneWidget);
      await tester.ensureVisible(find.text('Logo & Identitas Kafe'));
      expect(find.text('Logo & Identitas Kafe'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'AllInOneTableQrStudioScreen integrates Google Review URL + Live Brew seats & renders full-height QR fit on tablet (1024x768)',
        (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: AllInOneTableQrStudioScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('table_qr_only_stage')), findsOneWidget);
      final stageRect =
          tester.getRect(find.byKey(const Key('table_qr_only_stage')));
      expect(stageRect.height, greaterThan(480));

      await tester.tap(find.byKey(const Key('table_qr_nav_design')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('table_qr_split_layout')), findsOneWidget);
      expect(
        tester.getRect(find.byKey(const Key('table_qr_left_preview_pane'))).height,
        greaterThan(450),
      );
      expect(tester.takeException(), isNull);
    });

    test('Supports 1-QR, 2-QR & A4 preset PDF exports plus legacy bisnis123 name sanitization', () async {
      final restored = TableQrSuiteConfig.fromJson(const {
        'cafe_display_name': 'bisnis123 Coffee Bar',
        'cafe_slug': 'cafe-bisnis123',
        'enabled_qrs': ['waiter_call', 'google_review'],
        'size_preset': 'a4_portrait',
        'width_mm': 210,
        'height_mm': 297,
      });
      expect(restored.cafeDisplayName, 'Coffee Labs Slow Bar');
      expect(restored.cafeSlug, 'coffee-labs');
      expect(restored.sizePreset, TableQrPrintSizePreset.a4Portrait);
      expect(restored.activeQrs, equals([TableQrKind.waiterCall, TableQrKind.googleReview]));

      final a4Plan = restored.a4ImpositionPlan();
      expect(a4Plan.columns, 1);
      expect(a4Plan.rows, 1);
      expect(a4Plan.totalCount, 1);

      for (final enabled in [
        [TableQrKind.googleReview],
        [TableQrKind.waiterCall, TableQrKind.googleReview],
      ]) {
        final cfg = TableQrSuiteConfig(
          cafeDisplayName: 'Fugol Coffee',
          cafeSlug: 'fugol-coffee',
          enabledQrs: enabled,
          sizePreset: TableQrPrintSizePreset.a4Portrait,
          widthMm: 210,
          heightMm: 297,
        );
        final exactPdf = await TableQrSuitePdfExporter.buildExactSizePdf(cfg);
        expect(utf8.decode(exactPdf.sublist(0, 5)), '%PDF-');

        final sheetA4 = await TableQrSuitePdfExporter.buildAutoImpositionSheetPdf(
          cfg,
          sheetFormat: SheetPaperFormat.a4,
          seatsToPack: cfg.seats,
        );
        expect(utf8.decode(sheetA4.sublist(0, 5)), '%PDF-');
      }
    });

    testWidgets(
        'Quick QR toggles (1/2/3 QR) & A4/A5/A6 buttons work directly on QR Code tab across 360x780 & 1024x768',
        (tester) async {
      for (final size in [const Size(1024, 768), const Size(360, 780)]) {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: AllInOneTableQrStudioScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('table_qr_quick_customize_bar')), findsOneWidget);
        expect(find.byType(QrImageView), findsNWidgets(3));

        // Turn off Live Brew -> 2 QRs (Waiters Call + Google Review)
        await tester.tap(find.byKey(const Key('table_qr_quick_toggle_live_brew')));
        await tester.pumpAndSettle();
        expect(find.byType(QrImageView), findsNWidgets(2));
        expect(find.text('2 QR Aktif'), findsOneWidget);

        // Turn off Waiters Call -> 1 QR only (Google Review)
        await tester.tap(find.byKey(const Key('table_qr_quick_toggle_waiter_call')));
        await tester.pumpAndSettle();
        expect(find.byType(QrImageView), findsNWidgets(1));
        expect(find.text('1 QR Aktif'), findsOneWidget);

        // Switch size quickly to A4 & rotate
        await tester.tap(find.byKey(const Key('table_qr_quick_a4')));
        await tester.pumpAndSettle();
        final a4W = container.read(tableQrSuiteProvider).config.widthMm;
        expect(a4W, anyOf(210.0, 297.0));
        expect(container.read(unifiedQrPrintProvider).widthMm, a4W);

        await tester.tap(find.byKey(const Key('table_qr_quick_rotate')));
        await tester.pumpAndSettle();
        final rotatedW = container.read(tableQrSuiteProvider).config.widthMm;
        expect(rotatedW, a4W == 297.0 ? 210.0 : 297.0);
        expect(
          find.textContaining(a4W == 297.0 ? '210×297 mm' : '297×210 mm'),
          findsOneWidget,
        );

        // Switch quickly to A6
        await tester.tap(find.byKey(const Key('table_qr_quick_a6')));
        await tester.pumpAndSettle();
        expect(container.read(unifiedQrPrintProvider).heightMm, anyOf(105.0, 148.0));

        expect(tester.takeException(), isNull);
      }
    });
  });
}
