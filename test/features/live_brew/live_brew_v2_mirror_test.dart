import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coffee_hub_mobile/features/live_brew/data/live_brew_v2_api_service.dart';
import 'package:coffee_hub_mobile/features/live_brew/domain/live_brew_mirror_models.dart';
import 'package:coffee_hub_mobile/features/live_brew/domain/services/ntp_synced_timer_engine.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/controllers/live_brew_mirror_controller.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/screens/customer_live_brew_tracker_screen.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/screens/live_brew_viewer_mirror_screen.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/services/cafe_seat_qr_print_service.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/services/live_brew_qr_card_exporter.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/widgets/live_brew_reaction_overlay.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/widgets/live_brew_seat_grid_picker.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/widgets/table_qr_manager_modal.dart';
import 'package:coffee_hub_mobile/theme/app_theme.dart';
import 'package:dio/dio.dart';
import 'package:qr_flutter/qr_flutter.dart';

LiveSessionMirrorSnapshot _sampleSnapshot({
  int stateVersion = 4,
  LiveBrewMirrorPhase phase = LiveBrewMirrorPhase.brewingActive,
  LiveTimerStatus timerStatus = LiveTimerStatus.running,
  int timerAccumulatedMs = 15000,
  int? timerAnchorServerMs = 1000000,
}) {
  return LiveSessionMirrorSnapshot(
    sessionId: 'sess-real-001',
    shareCode: '8492019384726',
    shareUrl: 'https://caffeelabs.com/livebrew/kopi-senja/meja-04',
    deepLinkUrl: 'caffeelabs://livebrew/kopi-senja/meja-04',
    isBusinessSession: true,
    storeId: 'store-001',
    seatId: 'seat-004',
    posOrderNumber: '#POS-204',
    posOrderStatus: 'BREWING',
    brewerDisplayName: 'Barista Raka',
    customerName: 'Ayu Lestari',
    phase: phase,
    phaseLabelId: phase.labelId,
    stateVersion: stateVersion,
    selectedMethodId: 'v60',
    selectedMethodName: 'V60 Pour Over',
    selectedRecipeTitle: 'V60 Kasuya 4:6 Sweet',
    recipeSnapshot: const {
      'coffeeWeightGrams': 15,
      'totalWaterWeightGrams': 225,
      'totalTimeSeconds': 180,
      'steps': [
        {'title': 'Blooming 45ml', 'durationSeconds': 45},
        {'title': 'Tuangan Manis 90ml', 'durationSeconds': 45},
        {'title': 'Ekstraksi Akhir 90ml', 'durationSeconds': 90},
      ],
    },
    beanSnapshot: const {
      'name': 'Flores Manggarai Washed',
      'roastery': 'Kopi Senja Roastery',
      'origin': 'NTT, Indonesia',
      'process': 'Full Washed',
      'roast_level': 'Light-Medium',
      'tasting_notes': ['Jasmine', 'Honey', 'Orange Blossom'],
    },
    timerStatus: timerStatus,
    timerAccumulatedMs: timerAccumulatedMs,
    timerAnchorServerMs: timerAnchorServerMs,
    currentStepIndex: 1,
    currentWeightG: 112.4,
    currentFlowRateMlS: 4.8,
    currentTempC: 92.0,
    cheersCount: 7,
    activeViewersCount: 3,
    serverEpochMs: 1005000,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Live Brewing 2.0 — Cristian NTP Timer & URL Parser', () {
    test('NtpSyncedTimerEngine calibrates clock offset and enforces monotonic stateVersion', () {
      final engine = NtpSyncedTimerEngine();
      addTearDown(engine.dispose);

      // High-RTT noisy sample (+500ms offset)
      engine.recordNtpPong(
        clientSendMs: 1000,
        serverRecvMs: 1600,
        serverSendMs: 1602,
        clientRecvMs: 1202,
      );
      expect(engine.clockOffsetMs, 500);

      // Lower-RTT clean sample (+200ms offset, RTT = 20ms) should win
      engine.recordNtpPong(
        clientSendMs: 2000,
        serverRecvMs: 2210,
        serverSendMs: 2212,
        clientRecvMs: 2022,
      );
      expect(engine.clockOffsetMs, 200);

      // Apply RUNNING snapshot at version 5
      final applied = engine.applyAuthoritativeSnapshot(
        _sampleSnapshot(
          stateVersion: 5,
          timerStatus: LiveTimerStatus.running,
          timerAccumulatedMs: 10000,
          timerAnchorServerMs: 50000,
        ),
      );
      expect(applied, isTrue);

      // localNow = 53000 -> serverNow = 53200 -> delta = 3200 -> total = 13200ms
      expect(engine.computeDisplayMsAt(53000), 13200);

      // Stale out-of-order snapshot (version 4 <= 5) MUST be rejected
      final rejected = engine.applyAuthoritativeSnapshot(
        _sampleSnapshot(
          stateVersion: 4,
          timerStatus: LiveTimerStatus.paused,
          timerAccumulatedMs: 2000,
        ),
      );
      expect(rejected, isFalse);
      expect(engine.lastStateVersion, 5);

      // Newer PAUSED snapshot (version 6) freezes cleanly at accumulated_ms
      final paused = engine.applyAuthoritativeSnapshot(
        _sampleSnapshot(
          stateVersion: 6,
          timerStatus: LiveTimerStatus.paused,
          timerAccumulatedMs: 24500,
          timerAnchorServerMs: null,
        ),
      );
      expect(paused, isTrue);
      expect(engine.computeDisplayMsAt(99999), 24500);
    });

    test('LiveBrewV2ApiService.parseUserInputOrUrl handles 13-digit codes, HTTPS URLs, deep links, and short slugs', () {
      final t1 = LiveBrewV2ApiService.parseUserInputOrUrl('7123456789012');
      expect(t1.isValid, isTrue);
      expect(t1.isBrandedSeat, isFalse);
      expect(t1.shareCode, '7123456789012');

      final t2 = LiveBrewV2ApiService.parseUserInputOrUrl(
        'https://caffeelabs.com/livebrew/kopi-senja/meja-04',
      );
      expect(t2.isBrandedSeat, isTrue);
      expect(t2.cafeSlug, 'kopi-senja');
      expect(t2.seatSlug, 'meja-04');
      expect(t2.streamTargetKey, 'kopi-senja__meja-04');

      final t3 = LiveBrewV2ApiService.parseUserInputOrUrl('kopi-senja/kursi-bar-02');
      expect(t3.isBrandedSeat, isTrue);
      expect(t3.cafeSlug, 'kopi-senja');
      expect(t3.seatSlug, 'kursi-bar-02');

      final t4 = LiveBrewV2ApiService.parseUserInputOrUrl(
        'caffeelabs://livebrew/kopi-senja/meja-01',
      );
      expect(t4.isBrandedSeat, isTrue);
      expect(t4.cafeSlug, 'kopi-senja');
      expect(t4.seatSlug, 'meja-01');

      final t4Legacy = LiveBrewV2ApiService.parseUserInputOrUrl(
        'coffeelabs://livebrew/kopi-senja/meja-01',
      );
      expect(t4Legacy.isBrandedSeat, isTrue);
      expect(t4Legacy.cafeSlug, 'kopi-senja');
      expect(t4Legacy.seatSlug, 'meja-01');

      final t5 = LiveBrewV2ApiService.parseUserInputOrUrl(
        'https://brewingcoffee.vercel.app/livebrew/3456789012345',
      );
      expect(t5.isValid, isTrue);
      expect(t5.isBrandedSeat, isFalse);
      expect(t5.shareCode, '3456789012345');

      expect(
        LiveBrewV2ApiService.normalizePublicShareUrl(
          'https://caffeelabs.com/livebrew/kopi-senja/meja-01',
        ),
        'https://brewingcoffee.vercel.app/livebrew/kopi-senja/meja-01',
      );
      expect(
        LiveBrewV2ApiService.normalizePublicShareUrl(
          'https://coffeelabs.com/livebrew/kopi-senja/meja-01',
        ),
        'https://brewingcoffee.vercel.app/livebrew/kopi-senja/meja-01',
      );
    });

    test('LiveBrewMirrorController.mapFriendlyError never exposes raw DioException text on 401/403', () {
      final err401 = DioException(
        requestOptions: RequestOptions(path: '/api/v1/livebrew/business/seats/batch'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/livebrew/business/seats/batch'),
          statusCode: 401,
        ),
        type: DioExceptionType.badResponse,
      );
      final mapped401 = LiveBrewMirrorController.mapFriendlyError(
        err401,
        fallback: 'Fallback',
      );
      expect(mapped401.isAuthExpired, isTrue);
      expect(mapped401.message, isNot(contains('DioException')));
      expect(mapped401.message, contains('login'));
    });

    test('CafeSeatQrPrintService generates valid %PDF- bytes for all 3 vector layouts', () async {
      const branding = BusinessBrandingModel(
        storeId: 'store-001',
        cafeSlug: 'kopi-senja',
        cafeDisplayName: 'Kopi Senja Slow Bar',
        wifiSsid: 'KopiSenja_5G',
        wifiPassword: 'manualbrew',
      );
      const seats = [
        CafeSeatModel(
          id: 's1',
          storeId: 'store-001',
          seatKind: CafeSeatKind.meja,
          seatLabel: 'Meja 01',
          seatSlug: 'meja-01',
          zoneArea: 'Lantai 1',
          capacityPersons: 2,
          numericFallbackCode: '7000000000001',
          brandedUrl: 'https://caffeelabs.com/livebrew/kopi-senja/meja-01',
          deepLinkUrl: 'caffeelabs://livebrew/kopi-senja/meja-01',
        ),
        CafeSeatModel(
          id: 's2',
          storeId: 'store-001',
          seatKind: CafeSeatKind.kursiBar,
          seatLabel: 'Kursi Bar 02',
          seatSlug: 'kursi-bar-02',
          zoneArea: 'Slow Bar',
          capacityPersons: 1,
          numericFallbackCode: '7000000000002',
          brandedUrl: 'https://caffeelabs.com/livebrew/kopi-senja/kursi-bar-02',
          deepLinkUrl: 'caffeelabs://livebrew/kopi-senja/kursi-bar-02',
        ),
      ];

      for (final layout in SeatQrPrintLayout.values) {
        final pdfBytes = await CafeSeatQrPrintService.buildSeatQrPdfBytes(
          branding: branding,
          seats: seats,
          layout: layout,
        );
        expect(pdfBytes.length, greaterThan(500));
        expect(ascii.decode(pdfBytes.sublist(0, 5)), '%PDF-');
      }
    });
  });

  group('Live Brewing 2.0 — UI Contrast, Zero Simulation & 360px No-Overflow Gate', () {
    testWidgets('LiveBrewWorkspaceShellScreen renders bright AppBar, 4-tab bottom navbar, ZERO 2.0/NTP+/simulation at 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: CustomerLiveBrewTrackerScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      // Verify Bright Caffee Labs AppBar
      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, AppTheme.bgCream);
      expect(appBar.foregroundColor, AppTheme.textDark);

      // Verify ZERO simulation UI and ZERO debug/version strings
      expect(find.textContaining('Jalankan Simulasi'), findsNothing);
      expect(find.textContaining('Demo Seduh'), findsNothing);
      expect(find.textContaining('Live Brewing 2.0'), findsNothing);
      expect(find.textContaining('NTP +'), findsNothing);

      // Verify all 4 bottom navigation tabs are visible without clipping
      expect(find.text('Live Brew'), findsWidgets);
      expect(find.text('Meja & Pesanan'), findsOneWidget);
      expect(find.text('QR Meja'), findsOneWidget);
      expect(find.text('Pindai'), findsOneWidget);

      // Switch across tabs and assert zero overflow / exception
      await tester.tap(find.text('Meja & Pesanan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('QR Meja'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pindai'));
      await tester.pumpAndSettle();
      expect(find.text('Pindai QR dengan Kamera'), findsOneWidget);
      expect(find.textContaining('Jalankan Simulasi'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LiveBrewViewerMirrorScreen renders branded seat + POS stepper + 1:1 mirror cleanly at 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final resolution = BrandedSeatResolution(
        resolutionKind: 'ACTIVE_BREW_MIRROR',
        branding: const BusinessBrandingModel(
          storeId: 'store-001',
          cafeSlug: 'kopi-senja',
          cafeDisplayName: 'Kopi Senja Slow Bar',
          accentColorHex: '#D4A373',
          welcomeMessage: 'Selamat datang di Slow Bar Kopi Senja!',
          wifiSsid: 'KopiSenja_Guest',
          wifiPassword: 'kopienak',
        ),
        seat: const CafeSeatModel(
          id: 'seat-004',
          storeId: 'store-001',
          seatKind: CafeSeatKind.meja,
          seatLabel: 'Meja 04',
          seatSlug: 'meja-04',
          zoneArea: 'Slow Bar',
          capacityPersons: 2,
          numericFallbackCode: '7000000000004',
          brandedUrl: 'https://caffeelabs.com/livebrew/kopi-senja/meja-04',
          deepLinkUrl: 'caffeelabs://livebrew/kopi-senja/meja-04',
        ),
        posOrderProgress: const PosOrderProgressModel(
          posOrderNumber: '#POS-204',
          posOrderStatus: 'BREWING',
          queuePositionAhead: 1,
          itemsSummary: '1x V60 Flores Manggarai',
          customerName: 'Ayu Lestari',
        ),
        activeBrewSession: _sampleSnapshot(),
        serverEpochMs: 1005000,
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              backgroundColor: const Color(0xFF12100E),
              body: LiveBrewViewerMirrorScreen(
                target: const ParsedLiveBrewTarget(
                  cafeSlug: 'kopi-senja',
                  seatSlug: 'meja-04',
                ),
                initialResolution: resolution,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('Kopi Senja Slow Bar'), findsOneWidget);
      expect(find.textContaining('Meja 04'), findsOneWidget);
      expect(find.textContaining('#POS-204'), findsOneWidget);
      expect(find.textContaining('Jalankan Simulasi'), findsNothing);
      expect(tester.takeException(), isNull);

      // Scroll down to verify Live Recipe & Live Bean Passport cards below the fold
      await tester.drag(find.byType(ListView), const Offset(0, -520));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('V60 Kasuya 4:6 Sweet'), findsOneWidget);
      expect(find.text('Flores Manggarai Washed'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('TableQrManagerModal renders 2-column seat grid & compact on-demand QR code cleanly at 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Seed 2 café seats directly so TableQrManagerModal displays 2-column grid immediately
      final ctrl = container.read(liveBrewMirrorProvider.notifier);
      ctrl.state = ctrl.state.copyWith(
        isBusinessUser: true,
        isAdminUser: true,
        seats: const [
          CafeSeatModel(
            id: 'seat-01',
            storeId: 'st-1',
            seatKind: CafeSeatKind.meja,
            seatLabel: 'Meja 01',
            seatSlug: 'meja-01',
            zoneArea: 'Indoor',
            capacityPersons: 2,
            numericFallbackCode: '7000000000001',
            brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/kopi-senja/meja-01',
            deepLinkUrl: 'caffeelabs://livebrew/kopi-senja/meja-01',
            activeItemsCount: 1,
          ),
          CafeSeatModel(
            id: 'seat-02',
            storeId: 'st-1',
            seatKind: CafeSeatKind.kursiBar,
            seatLabel: 'Kursi Bar 02',
            seatSlug: 'kursi-bar-02',
            zoneArea: 'Slow Bar',
            capacityPersons: 1,
            numericFallbackCode: '7000000000002',
            brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/kopi-senja/kursi-bar-02',
            deepLinkUrl: 'caffeelabs://livebrew/kopi-senja/kursi-bar-02',
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: TableQrManagerModal(
                activeRecipe: {
                  'title': 'V60 Gesha Sweet',
                  'method': 'V60',
                  'beanName': 'Gesha Anaerobic',
                },
                isTimerRunning: true,
                elapsedSeconds: 42,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Re-inject seats in case async initState loadBusinessStudio ran in test env
      ctrl.state = ctrl.state.copyWith(
        isBusinessUser: true,
        isAdminUser: true,
        seats: const [
          CafeSeatModel(
            id: 'seat-01',
            storeId: 'st-1',
            seatKind: CafeSeatKind.meja,
            seatLabel: 'Meja 01',
            seatSlug: 'meja-01',
            zoneArea: 'Indoor',
            capacityPersons: 2,
            numericFallbackCode: '7000000000001',
            brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/kopi-senja/meja-01',
            deepLinkUrl: 'caffeelabs://livebrew/kopi-senja/meja-01',
            activeItemsCount: 1,
          ),
          CafeSeatModel(
            id: 'seat-02',
            storeId: 'st-1',
            seatKind: CafeSeatKind.kursiBar,
            seatLabel: 'Kursi Bar 02',
            seatSlug: 'kursi-bar-02',
            zoneArea: 'Slow Bar',
            capacityPersons: 1,
            numericFallbackCode: '7000000000002',
            brandedUrl: 'https://brewingcoffee.vercel.app/livebrew/kopi-senja/kursi-bar-02',
            deepLinkUrl: 'caffeelabs://livebrew/kopi-senja/kursi-bar-02',
          ),
        ],
      );
      await tester.pumpAndSettle();

      expect(find.text('Live Brew & Pilih Meja'), findsOneWidget);
      expect(find.byType(LiveBrewSeatGridPicker), findsOneWidget);
      expect(find.byType(GridView), findsOneWidget);
      expect(find.text('Personal / Tamu'), findsOneWidget);
      expect(find.text('Meja 01'), findsOneWidget);
      expect(find.text('Kursi Bar 02'), findsOneWidget);
      expect(find.textContaining('V60 Gesha Sweet'), findsOneWidget);
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Mulai Siaran Live'), findsOneWidget);

      // Select Meja 01 -> CTA updates, QR link strip appears, QrImageView stays hidden until tapped
      await tester.tap(find.text('Meja 01'));
      await tester.pumpAndSettle();
      expect(find.text('Mulai Live • Meja 01'), findsOneWidget);
      expect(find.text('Munculkan QR Code'), findsOneWidget);
      expect(find.byType(QrImageView), findsNothing);

      // Tap "Munculkan QR Code" -> QrImageView renders on demand
      await tester.tap(find.text('Munculkan QR Code'));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Tutup QR'), findsOneWidget);

      // Tap "Tutup QR" -> QrImageView collapses again
      await tester.tap(find.text('Tutup QR'));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LiveBrewQrCardExporter renders valid PNG bytes and LiveBrewReactionOverlay animates incoming reactions', (tester) async {
      final pngBytes = await tester.runAsync(
        () => LiveBrewQrCardExporter.buildQrCardPngBytes(
          liveUrl: 'https://brewingcoffee.vercel.app/livebrew/3456789012345',
          title: 'V60 Gesha Sweet',
          subtitle: 'V60',
          baristaName: 'risaha15',
          specLine: '20g : 300ml · 92°C',
        ),
      );
      expect(pngBytes, isNotNull);
      expect(pngBytes!.length, greaterThan(1000));
      // Verify PNG magic signature (89 50 4E 47)
      expect(pngBytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  Center(child: Text('Brew Canvas')),
                  Positioned.fill(child: LiveBrewReactionOverlay()),
                ],
              ),
            ),
          ),
        ),
      );

      container.read(liveBrewMirrorProvider.notifier).debugInjectReaction('coffee');
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('☕'), findsOneWidget);
      // Let animation complete cleanly so no pending timers remain
      await tester.pump(const Duration(milliseconds: 2000));
      expect(tester.takeException(), isNull);
    });
  });
}
