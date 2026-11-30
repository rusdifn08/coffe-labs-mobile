import 'package:coffee_hub_mobile/features/auth/controllers/auth_controller.dart';
import 'package:coffee_hub_mobile/features/plan_hub/presentation/screens/business_plan_hub_screen.dart';
import 'package:coffee_hub_mobile/features/waiter_call/data/waiter_call_qr_exporter.dart';
import 'package:coffee_hub_mobile/features/waiter_call/domain/waiter_call_models.dart';
import 'package:coffee_hub_mobile/features/waiter_call/presentation/controllers/waiter_call_controller.dart';
import 'package:coffee_hub_mobile/features/waiter_call/presentation/screens/waiter_call_studio_screen.dart';
import 'package:coffee_hub_mobile/features/waiter_call/presentation/widgets/global_waiter_call_overlay_host.dart';
import 'package:coffee_hub_mobile/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBizAuthController extends AuthController {
  @override
  Future<AuthUser?> build() async => const AuthUser(
        id: 'biz-1',
        username: 'bisnis123',
        email: 'biz@coffeelabs.id',
        fullName: 'Bisnis Demo',
        role: 'user',
        status: 'active',
        tier: 'Business',
        avatarUrl: '',
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('QR Waiter Call Domain & PDF Generator', () {
    test('buildPublicWaiterCallUrl normalizes cafe & seat slug', () {
      expect(
        buildPublicWaiterCallUrl(' Kopi-Senja ', ' Meja-04 '),
        'https://brewingcoffee.vercel.app/call/kopi-senja/meja-04',
      );
    });

    test('WaiterCallItem and WaiterCallSettings JSON round-trip', () {
      final item = WaiterCallItem.fromJson({
        'id': 'call-1',
        'store_id': 'store-1',
        'seat_id': 'seat-1',
        'seat_label': 'Meja 04',
        'zone_area': 'Outdoor',
        'reason_kind': 'REQUEST_BILL',
        'guest_note': 'Pakai QRIS',
        'status': 'ESCALATED_URGENT',
        'ring_count': 2,
      });
      expect(item.reason, WaiterCallReason.requestBill);
      expect(item.status, WaiterCallStatus.escalatedUrgent);
      expect(item.isRinging, isTrue);

      final settings = WaiterCallSettings.fromJson({
        'store_id': 'store-1',
        'default_quick_reply_message': 'Baik, Ditunggu!',
        'escalation_timeout_sec': 45,
        'cooldown_after_resolve_sec': 90,
        'require_geofence_check': true,
        'max_geofence_meters': 150,
      });
      expect(settings.defaultQuickReplyMessage, 'Baik, Ditunggu!');
      expect(settings.requireGeofenceCheck, isTrue);
      expect(settings.maxGeofenceMeters, 150);
    });

    test('buildWaiterStickerPdfBytes produces valid A6 & bulk A4 PDF', () async {
      final specs = [
        const WaiterStickerPrintSpec(
          seatLabel: 'Meja 01',
          zoneArea: 'Indoor',
          callUrl: 'https://brewingcoffee.vercel.app/call/kopi-senja/meja-01',
        ),
        const WaiterStickerPrintSpec(
          seatLabel: 'Meja 02',
          zoneArea: 'Outdoor',
          callUrl: 'https://brewingcoffee.vercel.app/call/kopi-senja/meja-02',
        ),
      ];
      final a6 = await WaiterCallQrExporter.buildWaiterStickerPdfBytes(
        cafeName: 'Kopi Senja',
        seats: specs,
        template: WaiterStickerTemplate.darkAcrylic,
        bulkGridA4: false,
      );
      expect(String.fromCharCodes(a6.take(5)), '%PDF-');

      final a4 = await WaiterCallQrExporter.buildWaiterStickerPdfBytes(
        cafeName: 'Kopi Senja',
        seats: specs,
        template: WaiterStickerTemplate.warmCream,
        bulkGridA4: true,
      );
      expect(String.fromCharCodes(a4.take(5)), '%PDF-');
    });
  });

  group('QR Waiter Call UI (360x780 Zero-Overflow)', () {
    testWidgets('BusinessPlanHubScreen displays QR Panggil Waiters & opens Studio',
        (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (d) {
        errors.add(d);
        oldHandler?.call(d);
      };

      try {
        SharedPreferences.setMockInitialValues({
          'coffeehub_auth_user_json':
              '{"id":"biz-1","username":"bisnis123","email":"biz@coffeelabs.id","tier":"Business","role":"user"}',
        });
        await tester.binding.setSurfaceSize(const Size(360, 780));
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(_FakeBizAuthController.new),
            ],
            child: const MaterialApp(home: BusinessPlanHubScreen()),
          ),
        );
        await tester.pumpAndSettle();

        final card = find.byKey(const Key('biz_card_waiter_call'));
        expect(card, findsOneWidget);
        await tester.tap(card);
        await tester.pumpAndSettle();

        expect(find.byType(WaiterCallStudioScreen), findsOneWidget);
        expect(errors, isEmpty);
      } finally {
        await tester.binding.setSurfaceSize(null);
        FlutterError.onError = oldHandler;
      }
    });

    testWidgets(
        'WaiterCallStudioScreen renders all 3 tabs and processes Test Bell -> Baik, Ditunggu!',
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
            child: MaterialApp(home: WaiterCallStudioScreen(previewOnly: true)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('waiter_empty_test_bell_btn')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Baik, Ditunggu!'), findsWidgets);

        await tester.tap(find.text('Baik, Ditunggu!').first);
        await tester.pumpAndSettle();
        expect(find.textContaining('Selesai Dilayani'), findsOneWidget);

        await tester.tap(find.text('Stiker QR Meja'));
        await tester.pumpAndSettle();
        expect(find.text('BUTUH WAITERS?'), findsOneWidget);

        await tester.tap(find.text('Pengaturan'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Anti-Iseng Geofence'), findsOneWidget);
        expect(errors, isEmpty);
      } finally {
        await tester.binding.setSurfaceSize(null);
        FlutterError.onError = oldHandler;
      }
    });

    testWidgets(
        'GlobalWaiterCallOverlayHost shows floating banner & 1-tap ack dismisses bell',
        (tester) async {
      final errors = <FlutterErrorDetails>[];
      final oldHandler = FlutterError.onError;
      FlutterError.onError = (d) {
        errors.add(d);
        oldHandler?.call(d);
      };

      try {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: GlobalWaiterCallOverlayHost(
                child: Scaffold(body: Center(child: Text('Home Screen'))),
              ),
            ),
          ),
        );
        await tester.pump();

        container.read(waiterCallControllerProvider.notifier).simulateDemoCall(
              seatLabel: 'Meja 09',
              zoneArea: 'Rooftop',
            );
        await tester.pump();

        expect(find.byKey(const Key('global_waiter_call_banner')), findsOneWidget);
        expect(find.textContaining('MEJA 09'), findsOneWidget);

        await tester.tap(find.byKey(const Key('waiter_overlay_ack_btn')));
        await tester.pump();

        expect(find.byKey(const Key('global_waiter_call_banner')), findsNothing);
        expect(errors, isEmpty);
      } finally {
        await tester.binding.setSurfaceSize(null);
        FlutterError.onError = oldHandler;
      }
    });
  });
}
