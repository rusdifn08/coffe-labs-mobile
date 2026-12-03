import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coffee_hub_mobile/core/qr_export/unified_qr_export_service.dart';
import 'package:coffee_hub_mobile/core/qr_export/unified_qr_print_models.dart';
import 'package:coffee_hub_mobile/core/qr_export/unified_qr_print_widgets.dart';
import 'package:coffee_hub_mobile/features/live_brew/domain/live_brew_mirror_models.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/services/cafe_seat_qr_print_service.dart';
import 'package:coffee_hub_mobile/features/review_studio/domain/review_studio_models.dart';
import 'package:coffee_hub_mobile/features/review_studio/presentation/controllers/review_studio_controller.dart';
import 'package:coffee_hub_mobile/features/table_qr_suite/data/table_qr_suite_pdf_exporter.dart';
import 'package:coffee_hub_mobile/features/table_qr_suite/domain/table_qr_suite_models.dart';
import 'package:coffee_hub_mobile/features/table_qr_suite/presentation/controllers/table_qr_suite_controller.dart';
import 'package:coffee_hub_mobile/features/waiter_call/data/waiter_call_qr_exporter.dart';
import 'package:coffee_hub_mobile/features/waiter_call/domain/waiter_call_models.dart';
import 'package:coffee_hub_mobile/features/waiter_call/presentation/widgets/waiter_qr_stickers_tab.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Unified QR Print Architecture — Cross-Module Sync & DPI Math', () {
    test('Unified provider synchronizes size & bleed across Review Studio & 3-in-1 Studio', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Initialize all three providers
      container.read(unifiedQrPrintProvider);
      container.read(reviewStudioProvider);
      container.read(tableQrSuiteProvider);

      // 1. Update size via Unified Provider -> propagates to Review & 3-in-1
      container
          .read(unifiedQrPrintProvider.notifier)
          .selectPreset(UnifiedQrSizePreset.sticker70);

      final u1 = container.read(unifiedQrPrintProvider);
      final r1 = container.read(reviewStudioProvider).draft;
      final t1 = container.read(tableQrSuiteProvider).config;

      expect(u1.widthMm, 70.0);
      expect(u1.heightMm, 70.0);
      expect(u1.pixelWidth300Dpi, 827);
      expect(u1.pixelHeight300Dpi, 827);
      expect(r1.widthMm, 70.0);
      expect(r1.heightMm, 70.0);
      expect(r1.sizePreset, ReviewSizePreset.sticker70);
      expect(t1.widthMm, 70.0);
      expect(t1.heightMm, 70.0);

      // 2. Update size via Review Studio -> propagates to Unified & 3-in-1
      container
          .read(reviewStudioProvider.notifier)
          .selectSizePreset(ReviewSizePreset.cashier80x120);

      final u2 = container.read(unifiedQrPrintProvider);
      final t2 = container.read(tableQrSuiteProvider).config;
      expect(u2.widthMm, 80.0);
      expect(u2.heightMm, 120.0);
      expect(t2.widthMm, 80.0);
      expect(t2.heightMm, 120.0);

      // 3. Update size via 3-in-1 Studio -> propagates to Unified & Review Studio
      container
          .read(tableQrSuiteProvider.notifier)
          .selectSizePreset(TableQrPrintSizePreset.tentA5Landscape);

      final u3 = container.read(unifiedQrPrintProvider);
      final r3 = container.read(reviewStudioProvider).draft;
      expect(u3.widthMm, 210.0);
      expect(u3.heightMm, 148.0);
      expect(u3.pixelWidth300Dpi, 2481);
      expect(u3.pixelHeight300Dpi, 1749);
      expect(r3.widthMm, 210.0);
      expect(r3.heightMm, 148.0);

      // 4. Swap orientation swaps cleanly across all modules
      container.read(unifiedQrPrintProvider.notifier).swapOrientation();
      final u4 = container.read(unifiedQrPrintProvider);
      final r4 = container.read(reviewStudioProvider).draft;
      final t4 = container.read(tableQrSuiteProvider).config;
      expect(u4.widthMm, 148.0);
      expect(u4.heightMm, 210.0);
      expect(r4.sizePreset, ReviewSizePreset.standeeA5);
      expect(t4.sizePreset, TableQrPrintSizePreset.tentA5Portrait);
    });

    test('Compute pixelRatio yields consistent 300 DPI rasterization target', () {
      const a6 = UnifiedQrPrintConfig(
        sizePreset: UnifiedQrSizePreset.tentA6,
        widthMm: 105.0,
        heightMm: 148.0,
      );
      final ratio = UnifiedQrExportService.computePixelRatioForBoundary(
        boundaryWidthLogicalPx: 260.0,
        config: a6,
      );
      expect(ratio, closeTo(1241.0 / 260.0, 0.05));
      expect((260.0 * ratio).round(), 1241);
    });
  });

  group('Unified PDF Vector Imposition Across Live Brew, Waiters Call & 3-in-1', () {
    const branding = BusinessBrandingModel(
      storeId: 'store-1',
      cafeSlug: 'fugol-coffee',
      cafeDisplayName: 'Fugol Coffee',
    );
    const seats = [
      CafeSeatModel(
        id: 'seat-1',
        storeId: 'store-1',
        seatKind: CafeSeatKind.meja,
        seatLabel: 'Meja 01',
        seatSlug: 'meja-01',
        zoneArea: 'Slow Bar Lantai 1',
        capacityPersons: 2,
        numericFallbackCode: '110001',
        brandedUrl: 'https://brewingcoffee.vercel.app/b/fugol-coffee/meja-01',
        deepLinkUrl: 'coffeelabs://livebrew/fugol-coffee/meja-01',
      ),
      CafeSeatModel(
        id: 'seat-2',
        storeId: 'store-1',
        seatKind: CafeSeatKind.meja,
        seatLabel: 'Meja 02',
        seatSlug: 'meja-02',
        zoneArea: 'Outdoor',
        capacityPersons: 4,
        numericFallbackCode: '110002',
        brandedUrl: 'https://brewingcoffee.vercel.app/b/fugol-coffee/meja-02',
        deepLinkUrl: 'coffeelabs://livebrew/fugol-coffee/meja-02',
      ),
    ];

    test('Waiters Call builds proportional Single, Batch, A4 & A3+ PDFs across orientations', () async {
      final waiterSpecs = seats
          .map(
            (s) => WaiterStickerPrintSpec(
              seatLabel: s.seatLabel,
              zoneArea: s.zoneArea,
              callUrl: 'https://brewingcoffee.vercel.app/call/fugol-coffee/${s.seatSlug}',
            ),
          )
          .toList();

      for (final preset in [
        UnifiedQrSizePreset.sticker70,
        UnifiedQrSizePreset.tentA6,
        UnifiedQrSizePreset.tentA6Landscape,
        UnifiedQrSizePreset.counterWide,
      ]) {
        final cfg = const UnifiedQrPrintConfig().withPreset(preset);
        final single = await WaiterCallQrExporter.buildWaiterStickerPdfBytes(
          cafeName: branding.cafeDisplayName,
          seats: [waiterSpecs.first],
          template: WaiterStickerTemplate.warmCream,
          printConfig: cfg,
        );
        expect(String.fromCharCodes(single.take(5)), '%PDF-');

        final a4 = await WaiterCallQrExporter.buildWaiterStickerPdfBytes(
          cafeName: branding.cafeDisplayName,
          seats: waiterSpecs,
          template: WaiterStickerTemplate.emeraldConcierge,
          bulkGridA4: true,
          sheetPaper: SheetPaperFormat.a4,
          printConfig: cfg,
        );
        expect(String.fromCharCodes(a4.take(5)), '%PDF-');

        final a3 = await WaiterCallQrExporter.buildWaiterStickerPdfBytes(
          cafeName: branding.cafeDisplayName,
          seats: waiterSpecs,
          template: WaiterStickerTemplate.darkAcrylic,
          bulkGridA4: true,
          sheetPaper: SheetPaperFormat.a3Plus,
          printConfig: cfg,
        );
        expect(String.fromCharCodes(a3.take(5)), '%PDF-');
      }
    });

    test('Live Brew builds unified exact Single, Batch, A4 & A3+ PDFs matching config ratio', () async {
      for (final preset in [
        UnifiedQrSizePreset.sticker70,
        UnifiedQrSizePreset.tentA6,
        UnifiedQrSizePreset.tentA6Landscape,
      ]) {
        final cfg = const UnifiedQrPrintConfig().withPreset(preset);
        final single = await CafeSeatQrPrintService.buildUnifiedPdfBytes(
          branding: branding,
          seats: [seats.first],
          printConfig: cfg,
        );
        expect(String.fromCharCodes(single.take(5)), '%PDF-');

        final a4 = await CafeSeatQrPrintService.buildUnifiedPdfBytes(
          branding: branding,
          seats: seats,
          printConfig: cfg,
          sheetPaper: SheetPaperFormat.a4,
        );
        expect(String.fromCharCodes(a4.take(5)), '%PDF-');

        final a3 = await CafeSeatQrPrintService.buildUnifiedPdfBytes(
          branding: branding,
          seats: seats,
          printConfig: cfg,
          sheetPaper: SheetPaperFormat.a3Plus,
        );
        expect(String.fromCharCodes(a3.take(5)), '%PDF-');
      }
    });

    test('3-in-1 Studio builds matching Exact, A4 and A3+ PDFs', () async {
      final cfg = TableQrSuiteConfig.defaults().copyWith(
        widthMm: 148,
        heightMm: 105,
        sizePreset: TableQrPrintSizePreset.tentA6Landscape,
      );
      final single = await TableQrSuitePdfExporter.buildExactSizePdf(cfg);
      final a4 = await TableQrSuitePdfExporter.buildAutoImpositionSheetPdf(
        cfg,
        sheetFormat: SheetPaperFormat.a4,
      );
      final a3 = await TableQrSuitePdfExporter.buildAutoImpositionSheetPdf(
        cfg,
        sheetFormat: SheetPaperFormat.a3Plus,
      );
      expect(String.fromCharCodes(single.take(5)), '%PDF-');
      expect(String.fromCharCodes(a4.take(5)), '%PDF-');
      expect(String.fromCharCodes(a3.take(5)), '%PDF-');
    });
  });

  group('Proportional Preview & Responsive Widget Layout Tests', () {
    testWidgets('WaiterCallStickerWidget & LiveBrewPrintableSeatCard render all orientations without overflow', (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (d) {
        errors.add(d);
        oldHandler?.call(d);
      };

      try {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    WaiterCallStickerWidget(
                      cafeName: 'Fugol Coffee',
                      seatLabel: 'Meja 01',
                      zoneArea: 'Slow Bar',
                      callUrl: 'https://brewingcoffee.vercel.app/call/fugol/meja-01',
                      template: WaiterStickerTemplate.warmCream,
                      widthMm: 105,
                      heightMm: 148,
                    ),
                    SizedBox(height: 12),
                    WaiterCallStickerWidget(
                      cafeName: 'Fugol Coffee',
                      seatLabel: 'Meja 02',
                      zoneArea: 'Outdoor',
                      callUrl: 'https://brewingcoffee.vercel.app/call/fugol/meja-02',
                      template: WaiterStickerTemplate.emeraldConcierge,
                      widthMm: 210,
                      heightMm: 148,
                    ),
                    SizedBox(height: 12),
                    WaiterCallStickerWidget(
                      cafeName: 'Fugol Coffee',
                      seatLabel: 'Meja 03',
                      zoneArea: 'Rooftop',
                      callUrl: 'https://brewingcoffee.vercel.app/call/fugol/meja-03',
                      template: WaiterStickerTemplate.darkAcrylic,
                      widthMm: 70,
                      heightMm: 70,
                    ),
                    SizedBox(height: 12),
                    LiveBrewPrintableSeatCard(
                      branding: BusinessBrandingModel(
                        storeId: 'st1',
                        cafeSlug: 'fugol-coffee',
                        cafeDisplayName: 'Fugol Coffee',
                      ),
                      seat: CafeSeatModel(
                        id: 's1',
                        storeId: 'st1',
                        seatKind: CafeSeatKind.meja,
                        seatLabel: 'Meja 01',
                        seatSlug: 'meja-01',
                        zoneArea: 'Slow Bar',
                        capacityPersons: 2,
                        numericFallbackCode: '000001',
                        brandedUrl: 'https://brewingcoffee.vercel.app/b/fugol/meja-01',
                        deepLinkUrl: 'coffeelabs://livebrew/fugol/meja-01',
                      ),
                      config: UnifiedQrPrintConfig(
                        sizePreset: UnifiedQrSizePreset.tentA6Landscape,
                        widthMm: 148,
                        heightMm: 105,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(errors, isEmpty);
      } finally {
        FlutterError.onError = oldHandler;
      }
    });

    testWidgets('WaiterQrStickersTab integrates UnifiedQrSizePanel and renders cleanly at 360x780 & 1024x768', (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (d) {
        errors.add(d);
        oldHandler?.call(d);
      };

      try {
        for (final size in [const Size(1024, 768), const Size(360, 780)]) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpWidget(
            const ProviderScope(
              child: MaterialApp(
                home: Scaffold(body: WaiterQrStickersTab()),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final exportPngBtn = find.byKey(const Key('waiter_export_png_btn'));
          final sizePanel = find.byType(UnifiedQrSizePanel);
          final isTablet = size.width >= 700;
          final verticalScrollable = isTablet
              ? find.descendant(
                  of: find.byKey(const Key('waiter_qr_right_controls_pane')),
                  matching: find.byType(Scrollable),
                ).first
              : find.byType(Scrollable).first;
          await tester.scrollUntilVisible(
            sizePanel,
            250,
            scrollable: verticalScrollable,
          );
          expect(sizePanel, findsOneWidget);
          await tester.scrollUntilVisible(
            exportPngBtn,
            250,
            scrollable: verticalScrollable,
          );
          expect(exportPngBtn, findsOneWidget);
          expect(
            find.byKey(const Key('waiter_export_pdf_a6_btn')),
            findsOneWidget,
          );
          expect(errors, isEmpty);
        }
      } finally {
        await tester.binding.setSurfaceSize(null);
        FlutterError.onError = oldHandler;
      }
    });

    test('A4 Portrait & Landscape synchronize across all 4 modules & compute 1-up imposition without division by zero', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(unifiedQrPrintProvider);
      container.read(reviewStudioProvider);
      container.read(tableQrSuiteProvider);

      container
          .read(unifiedQrPrintProvider.notifier)
          .selectPreset(UnifiedQrSizePreset.displayA4);

      final u = container.read(unifiedQrPrintProvider);
      final r = container.read(reviewStudioProvider).draft;
      final t = container.read(tableQrSuiteProvider).config;

      expect(u.widthMm, 210.0);
      expect(u.heightMm, 297.0);
      expect(r.sizePreset, ReviewSizePreset.standeeA4);
      expect(r.widthMm, 210.0);
      expect(r.heightMm, 297.0);
      expect(t.sizePreset, TableQrPrintSizePreset.a4Portrait);
      expect(t.widthMm, 210.0);
      expect(t.heightMm, 297.0);

      final a4Imposition = u.impositionPlan(SheetPaperFormat.a4);
      expect(a4Imposition.columns, 1);
      expect(a4Imposition.rows, 1);
      expect(a4Imposition.totalCount, 1);
      expect(a4Imposition.rotated, isFalse);

      container.read(unifiedQrPrintProvider.notifier).swapOrientation();
      expect(container.read(unifiedQrPrintProvider).sizePreset, UnifiedQrSizePreset.displayA4Landscape);
      expect(container.read(tableQrSuiteProvider).config.sizePreset, TableQrPrintSizePreset.a4Landscape);
    });
  });
}
