import 'dart:convert';

import 'package:coffee_hub_mobile/features/plan_hub/presentation/screens/business_plan_hub_screen.dart';
import 'package:coffee_hub_mobile/features/plan_hub/presentation/screens/pro_plan_hub_screen.dart';
import 'package:coffee_hub_mobile/features/review_studio/data/services/review_card_pdf_exporter.dart';
import 'package:coffee_hub_mobile/features/review_studio/data/services/review_nfc_writer_service.dart';
import 'package:coffee_hub_mobile/features/review_studio/domain/print_imposition_math.dart';
import 'package:coffee_hub_mobile/features/review_studio/domain/review_studio_models.dart';
import 'package:coffee_hub_mobile/features/review_studio/presentation/screens/google_review_qr_studio_screen.dart';
import 'package:coffee_hub_mobile/screens/toolkit_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Print & Auto-Imposition Math + Exporters Tests', () {
    test('A6 (105 x 148 mm) computes exact 300 DPI pixels & Vector PDF points',
        () {
      expect(PrintImpositionMath.mmToPixels300Dpi(105.0), 1241);
      expect(PrintImpositionMath.mmToPixels300Dpi(148.0), 1749);

      expect(PrintImpositionMath.mmToPdfPoints(105.0), closeTo(297.64, 0.02));
      expect(PrintImpositionMath.mmToPdfPoints(148.0), closeTo(419.53, 0.02));
    });

    test('CR80 (54 x 85.6 mm) auto-imposes cleanly onto A4 as 9 cards (3x3)',
        () {
      final plan = PrintImpositionMath.computeAutoImposition(
        itemWidthMm: 54.0,
        itemHeightMm: 85.6,
        sheetWidthMm: SheetPaperFormat.a4.widthMm,
        sheetHeightMm: SheetPaperFormat.a4.heightMm,
      );

      expect(plan.columns, 3);
      expect(plan.rows, 3);
      expect(plan.totalCount, 9);
      expect(plan.rotated, isFalse);

      final rightEdge = plan.startXMm +
          (plan.columns * plan.cellWidthMm) +
          ((plan.columns - 1) * plan.gutterMm);
      final bottomEdge = plan.startYMm +
          (plan.rows * plan.cellHeightMm) +
          ((plan.rows - 1) * plan.gutterMm);
      expect(rightEdge, lessThanOrEqualTo(SheetPaperFormat.a4.widthMm));
      expect(bottomEdge, lessThanOrEqualTo(SheetPaperFormat.a4.heightMm));
    });

    test('Vector PDF exporter generates valid PDF bytes for Single & Auto A4',
        () async {
      final cfg = ReviewStudioCardConfig.defaults().copyWith(
        cafeDisplayName: 'Kopi Nusantara Bandung',
        templateKind: ReviewCardTemplateKind.minimalistNfcCard,
        sizePreset: ReviewSizePreset.cardCr80,
        widthMm: 54.0,
        heightMm: 85.6,
      );

      final singlePdf = await ReviewCardPdfExporter.buildSingleExactSizePdf(
        cfg,
        includeBleedAndCropMarks: true,
        includeBackSideIfNfc: true,
      );
      expect(utf8.decode(singlePdf.take(5).toList()), '%PDF-');

      final sheetPdf = await ReviewCardPdfExporter.buildAutoImpositionSheetPdf(
        cfg,
        paper: SheetPaperFormat.a4,
        side: ReviewCardSide.back,
      );
      expect(utf8.decode(sheetPdf.take(5).toList()), '%PDF-');
    });

    test('NFC NDEF URI encoder emits valid RTD URI record bytes for https URL',
        () {
      final bytes = ReviewNfcWriterService.encodeNdefUriRecord(
        Uri.parse(
            'https://search.google.com/local/writereview?placeid=ChIJTest123456'),
      );
      expect(bytes[0], 0xD1); // MB=1, ME=1, SR=1, TNF=0x01
      expect(bytes[1], 0x01); // TYPE_LEN=1
      expect(bytes[3], 0x55); // 'U'
      expect(bytes[4], 0x04); // https:// prefix code
    });

    test('Client fast-path extracts ChIJ placeid and g.page review links', () {
      final res = ReviewStudioCardConfig.tryExtractDirectLocally(
        'https://search.google.com/local/writereview?placeid=ChIJN1t_tDeuEmsRUsoyG83frY4',
      );
      expect(res, isNotNull);
      expect(res!.placeId, 'ChIJN1t_tDeuEmsRUsoyG83frY4');
      expect(res.confidence, 'exact_place_id');
    });
  });

  group('Pro & Business Plan Hubs & Google Review Studio UI Tests (360x780)',
      () {
    testWidgets('ToolkitScreen shows Pro & Business cards with zero overflow',
        (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (d) {
        errors.add(d);
        oldHandler?.call(d);
      };

      try {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        await tester.pumpWidget(
          const ProviderScope(child: MaterialApp(home: ToolkitScreen())),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pro & Business'), findsOneWidget);
        expect(find.text('Pro Plan'), findsOneWidget);
        expect(find.text('Business Plan'), findsOneWidget);
        expect(errors, isEmpty);
      } finally {
        await tester.binding.setSurfaceSize(null);
        FlutterError.onError = oldHandler;
      }
    });

    testWidgets(
        'BusinessPlanHubScreen & ProPlanHubScreen render all setting cards cleanly at 360x780',
        (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (d) {
        errors.add(d);
        oldHandler?.call(d);
      };

      try {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: BusinessPlanHubScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('QR Google Review'), findsOneWidget);
        expect(find.text('Live Brew & QR Meja'), findsOneWidget);
        expect(find.text('Pengaturan Marketplace'), findsOneWidget);
        expect(find.text('Pengaturan Beans Radar'), findsNothing);
        expect(find.text('Pengaturan Cafe Radar'), findsNothing);
        expect(find.text('Pengaturan Radar'), findsOneWidget);
        expect(find.text('POS Kasir & AOD Display'), findsOneWidget);

        await tester.pumpWidget(
          const ProviderScope(child: MaterialApp(home: ProPlanHubScreen())),
        );
        await tester.pumpAndSettle();
        expect(find.text('Pengaturan Pro Plan'), findsOneWidget);
        expect(find.text('Studio Identitas & Profil Sosial'), findsOneWidget);
        expect(find.text('Smart Brew AI'), findsNothing);
        expect(errors, isEmpty);
      } finally {
        await tester.binding.setSurfaceSize(null);
        FlutterError.onError = oldHandler;
      }
    });

    testWidgets(
        'GoogleReviewQrStudioScreen renders 4 templates, NFC flip, 4 tabs & PDF sheet with zero overflow at 360x780',
        (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (d) {
        errors.add(d);
        oldHandler?.call(d);
      };

      try {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: GoogleReviewQrStudioScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('QR Google Review'), findsOneWidget);
        expect(find.byKey(const Key('review_maps_url_field')), findsOneWidget);

        // Enter direct review URL and resolve
        await tester.enterText(
          find.byKey(const Key('review_maps_url_field')),
          'https://search.google.com/local/writereview?placeid=ChIJTestCoffeeCafe88',
        );
        await tester.tap(find.byKey(const Key('review_resolve_btn')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Target: Coffee Labs Slow Bar (ChIJTestCoffeeCafe88)'),
          findsOneWidget,
        );

        // Switch to Design Card navbar tab, select NFC template & flip side
        await tester.tap(find.byKey(const Key('review_nav_design')));
        await tester.pumpAndSettle();

        final listScrollable = find.byType(Scrollable).first;
        final nfcTpl = find.byKey(const Key('tpl_MINIMALIST_NFC_CARD'));
        await tester.scrollUntilVisible(nfcTpl, 250, scrollable: listScrollable);
        await tester.pumpAndSettle();
        await tester.tap(nfcTpl);
        await tester.pumpAndSettle();

        final flipBtn = find.byKey(const Key('review_flip_side_btn'));
        await tester.scrollUntilVisible(flipBtn, -250,
            scrollable: listScrollable);
        await tester.pumpAndSettle();
        expect(flipBtn, findsOneWidget);
        await tester.tap(flipBtn);
        await tester.pumpAndSettle();

        // Switch to Pengaturan navbar tab & open PDF Export Options modal
        await tester.tap(find.byKey(const Key('review_nav_settings')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('export_pdf_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('pdf_mode_multi_sheet_card')),
            findsOneWidget);
        await tester.tap(find.byKey(const Key('pdf_mode_multi_sheet_card')));
        await tester.pumpAndSettle();
        expect(errors, isEmpty);
      } finally {
        await tester.binding.setSurfaceSize(null);
        FlutterError.onError = oldHandler;
      }
    });

    testWidgets(
        'GoogleReviewQrStudioScreen renders split layout (QR preview left, settings right) at 1024x768',
        (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (d) {
        errors.add(d);
        oldHandler?.call(d);
      };

      try {
        await tester.binding.setSurfaceSize(const Size(1024, 768));
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: GoogleReviewQrStudioScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('review_split_layout')), findsOneWidget);
        expect(find.byKey(const Key('review_left_preview_pane')), findsOneWidget);
        expect(
            find.byKey(const Key('review_right_settings_pane')), findsOneWidget);

        final leftRect =
            tester.getRect(find.byKey(const Key('review_left_preview_pane')));
        final rightRect =
            tester.getRect(find.byKey(const Key('review_right_settings_pane')));
        expect(leftRect.right, lessThanOrEqualTo(rightRect.left));
        expect(find.byKey(const Key('review_maps_url_field')), findsOneWidget);
        expect(find.byKey(const Key('export_pdf_btn')), findsOneWidget);
        expect(errors, isEmpty);
      } finally {
        await tester.binding.setSurfaceSize(null);
        FlutterError.onError = oldHandler;
      }
    });
  });
}
