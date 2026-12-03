import 'dart:convert';

import 'package:coffee_hub_mobile/features/auth/controllers/auth_controller.dart';
import 'package:coffee_hub_mobile/features/plan_hub/presentation/screens/business_plan_hub_screen.dart';
import 'package:coffee_hub_mobile/features/notifications/domain/models/notification_models.dart';
import 'package:coffee_hub_mobile/features/waiter_call/data/waiter_call_api_service.dart';
import 'package:coffee_hub_mobile/features/waiter_call/data/waiter_call_push_handler.dart';
import 'package:coffee_hub_mobile/features/waiter_call/data/waiter_call_qr_exporter.dart';
import 'package:coffee_hub_mobile/features/waiter_call/domain/waiter_call_models.dart';
import 'package:coffee_hub_mobile/features/waiter_call/presentation/controllers/waiter_call_controller.dart';
import 'package:coffee_hub_mobile/features/waiter_call/presentation/screens/waiter_call_studio_screen.dart';
import 'package:coffee_hub_mobile/features/waiter_call/presentation/widgets/global_waiter_call_overlay_host.dart';
import 'package:coffee_hub_mobile/features/waiter_call/presentation/widgets/waiter_settings_tab.dart';
import 'package:coffee_hub_mobile/services/auth_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingAckWaiterCallApiService extends WaiterCallApiService {
  _FailingAckWaiterCallApiService() : super(Dio());

  @override
  Future<WaiterCallItem> acknowledgeCall(
    String callId, {
    String? quickReplyMessage,
    String? staffName,
  }) async {
    throw DioException(
      requestOptions: RequestOptions(path: '/api/v1/waiter-call/$callId/ack'),
      response: Response(
        requestOptions: RequestOptions(path: '/api/v1/waiter-call/$callId/ack'),
        statusCode: 401,
      ),
      type: DioExceptionType.badResponse,
    );
  }
}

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

        // Tab 0 defaults to Sticker QR first; switch to Panggilan tab to trigger empty-state Test Bell
        expect(find.text('BUTUH WAITERS?'), findsOneWidget);

        await tester.tap(find.byKey(const Key('waiter_nav_calls')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('waiter_empty_test_bell_btn')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Baik, Ditunggu!'), findsWidgets);

        await tester.tap(find.text('Baik, Ditunggu!').first);
        await tester.pumpAndSettle();
        expect(find.textContaining('Selesai Dilayani'), findsOneWidget);

        await tester.tap(find.byKey(const Key('waiter_nav_qr')));
        await tester.pumpAndSettle();
        expect(find.text('BUTUH WAITERS?'), findsOneWidget);

        await tester.tap(find.byKey(const Key('waiter_nav_settings')));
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

  group('Waiter Call Real-Time ACK & Re-Ring Recovery', () {
    test('acknowledgeCall rolls back & reports error when REST fails and WS offline',
        () async {
      final container = ProviderContainer(
        overrides: [
          waiterCallApiServiceProvider
              .overrideWithValue(_FailingAckWaiterCallApiService()),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(waiterCallControllerProvider.notifier);
      ctrl.handleWsMessageForTest(
        jsonEncode({
          'type': 'INCOMING_TABLE_CALL',
          'call': {
            'id': 'real-call-401',
            'store_id': 'store-1',
            'seat_id': 'seat-1',
            'seat_label': 'Meja 01',
            'zone_area': 'Indoor',
            'reason_kind': 'GENERAL_ASSISTANCE',
            'status': 'RINGING',
            'ring_count': 1,
          },
        }),
      );
      expect(
        container.read(waiterCallControllerProvider).urgentRingingCall?.id,
        'real-call-401',
      );

      await ctrl.acknowledgeCall('real-call-401');

      final after = container.read(waiterCallControllerProvider);
      expect(after.urgentRingingCall?.id, 'real-call-401');
      expect(after.errorMessage, isNotNull);
    });

    test('CALL_CANCELLED_BY_GUEST followed by new INCOMING_TABLE_CALL re-triggers popup',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(waiterCallControllerProvider.notifier);
      ctrl.handleWsMessageForTest(
        jsonEncode({
          'type': 'INCOMING_TABLE_CALL',
          'call': {
            'id': 'call-a',
            'store_id': 'store-1',
            'seat_id': 'seat-1',
            'seat_label': 'Meja 01',
            'zone_area': 'Indoor',
            'reason_kind': 'GENERAL_ASSISTANCE',
            'status': 'RINGING',
            'ring_count': 1,
          },
        }),
      );
      expect(
        container.read(waiterCallControllerProvider).urgentRingingCall?.id,
        'call-a',
      );

      ctrl.handleWsMessageForTest(
        jsonEncode({
          'type': 'CALL_CANCELLED_BY_GUEST',
          'call_id': 'call-a',
        }),
      );
      expect(
        container.read(waiterCallControllerProvider).urgentRingingCall,
        isNull,
      );

      ctrl.handleWsMessageForTest(
        jsonEncode({
          'type': 'INCOMING_TABLE_CALL',
          'call': {
            'id': 'call-b',
            'store_id': 'store-1',
            'seat_id': 'seat-1',
            'seat_label': 'Meja 01',
            'zone_area': 'Indoor',
            'reason_kind': 'GENERAL_ASSISTANCE',
            'status': 'RINGING',
            'ring_count': 1,
          },
        }),
      );
      expect(
        container.read(waiterCallControllerProvider).urgentRingingCall?.id,
        'call-b',
      );
    });

    testWidgets(
        'WaiterCallStudioScreen Sticker QR tab renders left QR preview and right customization panel on tablet (1024x768)',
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
            child: MaterialApp(home: WaiterCallStudioScreen(previewOnly: true)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('waiter_qr_split_layout')), findsOneWidget);
        expect(find.byKey(const Key('waiter_qr_left_preview_pane')),
            findsOneWidget);
        expect(find.byKey(const Key('waiter_qr_right_controls_pane')),
            findsOneWidget);

        final leftRect = tester
            .getRect(find.byKey(const Key('waiter_qr_left_preview_pane')));
        final rightRect = tester
            .getRect(find.byKey(const Key('waiter_qr_right_controls_pane')));
        expect(leftRect.right, lessThanOrEqualTo(rightRect.left));
        // Full height fit check: left preview pane uses the available body height without vertical scroll
        expect(leftRect.height, greaterThan(450));
        expect(find.text('BUTUH WAITERS?'), findsWidgets);
        expect(find.text('Warna Aksen Stiker'), findsOneWidget);
        expect(errors, isEmpty);
      } finally {
        await tester.binding.setSurfaceSize(null);
        FlutterError.onError = oldHandler;
      }
    });

    testWidgets(
        'WaiterCallPushHandler configures waiter_bell_chime alarm channel v2 & WaiterSettingsTab renders push diagnostics',
        (tester) async {
      expect(WaiterCallPushHandler.channelId, 'waiter_call_urgent_bell_v2');
      expect(
        WaiterCallPushHandler.androidChannel.sound,
        const RawResourceAndroidNotificationSound('waiter_bell_chime'),
      );
      expect(
        WaiterCallPushHandler.androidChannel.audioAttributesUsage,
        AudioAttributesUsage.alarm,
      );
      expect(WaiterCallPushHandler.urgentVibrationPattern, isNotEmpty);
      expect(WaiterCallPushHandler.insistentAudioFlag, [4]);
      expect(
        WaiterCallPushHandler.isWaiterCallData({'type': 'WAITER_CALL_RING'}),
        isTrue,
      );
      expect(
        WaiterCallPushHandler.isWaiterCallData({'type': 'STOP_WAITER_RING'}),
        isTrue,
      );
      expect(
        PushDeepLinkPayload.normalizeDeepLinkPath('/waiter-call'),
        '/waiter-call',
      );

      var syncCalled = false;
      var testCalled = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WaiterSettingsTab(
              initialSettings: const WaiterCallSettings(),
              isSaving: false,
              onSave: (_) async {},
              onTestBell: () {},
              pushDiagnostics: const WaiterPushDiagnosticsSnapshot(
                osPermissionEnabled: true,
                firebaseReady: true,
                deviceTokenSynced: true,
                serverFcmConfigured: true,
                serverActiveTokenCount: 2,
                serverProjectId: 'coffe-labs',
              ),
              onSyncPush: () async {
                syncCalled = true;
              },
              onTestAlarmPush: () async {
                testCalled = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Status Alarm Push (Aplikasi Tertutup)'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('Status Alarm Push (Aplikasi Tertutup)'),
        findsOneWidget,
      );
      expect(find.textContaining('FCM Server (coffe-labs · 2 HP)'), findsOneWidget);

      final syncBtn = find.byKey(const Key('waiter_sync_push_btn'));
      final alarmTestBtn = find.byKey(const Key('waiter_test_alarm_notif_btn'));
      await tester.scrollUntilVisible(
        syncBtn,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(syncBtn);
      await tester.pumpAndSettle();
      await tester.tap(syncBtn);
      await tester.ensureVisible(alarmTestBtn);
      await tester.pumpAndSettle();
      await tester.tap(alarmTestBtn);
      await tester.pump();
      expect(syncCalled, isTrue);
      expect(testCalled, isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
