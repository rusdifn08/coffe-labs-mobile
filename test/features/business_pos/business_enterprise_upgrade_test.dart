import 'dart:convert';
import 'package:coffee_hub_mobile/core/network/rust_api_client.dart';
import 'package:coffee_hub_mobile/core/storage/user_scoped_storage.dart';
import 'package:coffee_hub_mobile/features/business_pos/models/business_enterprise_models.dart';
import 'package:coffee_hub_mobile/features/business_pos/providers/business_enterprise_provider.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_dashboard_home_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_finance_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_main_layout.dart';
import 'package:coffee_hub_mobile/features/business_pos/services/business_stock_service.dart';
import 'package:coffee_hub_mobile/features/waiter_call/presentation/screens/waiter_call_studio_screen.dart';
import 'package:coffee_hub_mobile/repositories/auth_repository.dart';
import 'package:coffee_hub_mobile/services/auth_service.dart';
import 'package:coffee_hub_mobile/theme/business_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRustApiClient extends Fake implements RustApiClient {
  @override
  Future<dynamic> post(
    String endpoint, {
    dynamic body,
    Map<String, String>? headers,
    Duration? receiveTimeout,
    Duration? sendTimeout,
  }) async {
    return {
      'data': {
        'token': 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJ1X2Jpel8xIn0.sig',
        'refresh_token': 'refresh_tok_real_123',
        'user': {
          'id': 'u_biz_1',
          'username': 'cafe_real',
          'full_name': 'Kopi Real',
          'role': 'user',
          'status': 'approved',
          'tier': 'business',
          'avatar_url': '',
        },
      },
    };
  }
}

Future<void> _seedAuthUser(String username, {String id = 'u_test'}) async {
  SharedPreferences.setMockInitialValues({
    'coffeehub_auth_user_json': jsonEncode({
      'id': id,
      'username': username,
      'full_name': username == 'rusdifn08' ? 'Admin Rusdi' : 'Cafe Real Owner',
      'role': username == 'rusdifn08' ? 'admin' : 'user',
      'status': 'approved',
      'tier': 'business',
      'avatar_url': '',
    }),
  });
  await UserScopedStorage.resolveActiveUserId();
  BusinessStockService.clearCache();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    UserScopedStorage.resetForTesting();
    BusinessStockService.clearCache();
    SharedPreferences.setMockInitialValues({});
  });

  group('Mode Business Enterprise Bright Upgrade & 5x2 Grid Tests', () {
    test(
      'AuthRepositoryImpl unwraps nested backend data.token & AuthService rejects fake placeholder tokens',
      () async {
        expect(AuthService.isPlaceholderToken('demo_business_jwt_token_2026'), true);
        expect(AuthService.isPlaceholderToken('session_token_u_123'), true);
        expect(AuthService.isPlaceholderToken('eyJhbGciOiJIUzI1NiJ9.abc.def'), false);

        final repo = AuthRepositoryImpl(apiClient: _FakeAuthRustApiClient());
        final res = await repo.login(username: 'cafe_real', password: 'secret');

        expect(res.success, true);
        expect(
          res.token,
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJ1X2Jpel8xIn0.sig',
        );
        expect(
          await AuthService.getToken(),
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJ1X2Jpel8xIn0.sig',
        );
      },
    );

    testWidgets(
      'Landscape BusinessMainLayout fits ALL 10 compact 5x2 cards + custom icons cleanly without Peak Hours clutter on Home',
      (tester) async {
        await _seedAuthUser('cafe_real', id: 'biz_owner_1');
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: BusinessMainLayout(initialTabIndex: 0)),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(BusinessTheme.bgDark.computeLuminance(), greaterThan(0.75));
        expect(find.byKey(const Key('biz_sidebar_collapse_btn')), findsOneWidget);

        // Clean non-rusdifn08 account shows Rp 0 and 0 Order
        expect(find.text('Rp 0'), findsOneWidget);
        expect(find.text('0 Order'), findsOneWidget);
        expect(find.text('0 Cup'), findsOneWidget);

        // All 10 compact cards + bespoke custom icons visible in 5x2 on 1 page
        for (final id in BusinessHomeCardPref.defaultModuleOrder) {
          expect(find.byKey(Key('biz_feature_card_$id')), findsOneWidget);
          expect(
            find.byKey(Key('biz_custom_icon_${id}_duotoneWarm')),
            findsOneWidget,
          );
        }

        // Peak Hours analytics is NOT cluttering Home by default
        expect(find.byKey(const Key('biz_home_cards_grid_5col')), findsOneWidget);
        expect(find.text('ANALISIS JAM SIBUK (PEAK HOURS)'), findsNothing);
        expect(tester.takeException(), isNull);

        // Verify sidebar Layanan Meja & Tamu exact order + Google Review entry
        final liveDy = tester.getTopLeft(find.byKey(const Key('biz_sidebar_item_5'))).dy;
        final waiterDy = tester.getTopLeft(find.byKey(const Key('biz_sidebar_item_6'))).dy;
        final reviewDy = tester.getTopLeft(find.byKey(const Key('biz_sidebar_item_13'))).dy;
        final qr3Dy = tester.getTopLeft(find.byKey(const Key('biz_sidebar_item_9'))).dy;
        final recipesDy = tester.getTopLeft(find.byKey(const Key('biz_sidebar_item_12'))).dy;
        expect(liveDy, lessThan(waiterDy));
        expect(waiterDy, lessThan(reviewDy));
        expect(reviewDy, lessThan(qr3Dy));
        expect(qr3Dy, lessThan(recipesDy));

        // Tapping Google Review opens studio with radiant bottom navbar
        await tester.tap(find.byKey(const Key('biz_sidebar_item_13')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byKey(const Key('review_nav_qr')), findsOneWidget);
        expect(find.byKey(const Key('review_nav_design')), findsOneWidget);
        expect(find.byKey(const Key('review_nav_settings')), findsOneWidget);

        // Return Home cleanly
        await tester.tap(find.byKey(const Key('biz_sidebar_item_0')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Switch to Keuangan and open Analitik & Jam Sibuk tab
        await tester.tap(find.byKey(const Key('biz_sidebar_item_7')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('Laporan Keuangan & P&L Kedai'), findsOneWidget);
        expect(find.byKey(const Key('finance_add_expense_btn')), findsOneWidget);

        await tester.tap(find.byKey(const Key('finance_tab_analytics')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('finance_peak_hours_card')), findsOneWidget);
        expect(find.byKey(const Key('finance_top_menu_card')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Upgraded BusinessHomeCardSettingsSheet customizes grid preset, card style, icon theme & card pin cleanly',
      (tester) async {
        await _seedAuthUser('rusdifn08', id: 'demo_rusdi');
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: BusinessDashboardHomeScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.scrollUntilVisible(
          find.byKey(const Key('biz_feature_card_pos_kasir')),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump();

        expect(find.byKey(const Key('biz_feature_card_pos_kasir')), findsOneWidget);
        expect(find.byKey(const Key('biz_card_cfg_pos_kasir')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('biz_card_cfg_pos_kasir')));
        await tester.pumpAndSettle();

        expect(find.text('Pengaturan Kartu & Dashboard Home'), findsOneWidget);
        expect(find.byKey(const Key('cfg_grid_balanced4x3')), findsOneWidget);
        expect(find.byKey(const Key('cfg_card_style_softTint')), findsOneWidget);
        expect(find.byKey(const Key('cfg_icon_style_vibrantPro')), findsOneWidget);
        expect(find.byKey(const Key('cfg_toggle_kpi_strip')), findsOneWidget);
        expect(find.byKey(const Key('cfg_pin_pos_kasir')), findsOneWidget);
        expect(find.byKey(const Key('cfg_save_cards_btn')), findsOneWidget);

        await tester.ensureVisible(find.byKey(const Key('cfg_card_style_softTint')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('cfg_card_style_softTint')));
        await tester.pump();
        await tester.ensureVisible(find.byKey(const Key('cfg_icon_style_vibrantPro')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('cfg_icon_style_vibrantPro')));
        await tester.pump();
        await tester.ensureVisible(find.byKey(const Key('cfg_pin_pos_kasir')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('cfg_pin_pos_kasir')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('cfg_save_cards_btn')));
        await tester.tap(find.byKey(const Key('cfg_save_cards_btn')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('biz_custom_icon_pos_kasir_vibrantPro')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BusinessFinanceScreen records new OpEx expense and updates Net Profit cleanly',
      (tester) async {
        await _seedAuthUser('rusdifn08', id: 'demo_rusdi');
        tester.view.physicalSize = const Size(420, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: BusinessFinanceScreen()),
          ),
        );
        await tester.pumpAndSettle();

        final initialProfitWidget = tester.widget<Text>(
          find.byKey(const Key('finance_net_profit_text')),
        );
        final initialText = initialProfitWidget.data;

        await tester.tap(find.byKey(const Key('finance_add_expense_btn')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('finance_exp_title_input')),
          'Beli 6L Fresh Milk',
        );
        await tester.enterText(
          find.byKey(const Key('finance_exp_amount_input')),
          '100000',
        );
        await tester.tap(find.byKey(const Key('finance_exp_submit_btn')));
        await tester.pumpAndSettle();

        final updatedProfitWidget = tester.widget<Text>(
          find.byKey(const Key('finance_net_profit_text')),
        );
        expect(updatedProfitWidget.data, isNot(equals(initialText)));

        await tester.scrollUntilVisible(
          find.text('Beli 6L Fresh Milk'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Beli 6L Fresh Milk'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'BusinessEnterpriseNotifier tracks live POS sales, parked orders & owner report cleanly for real vs demo user',
      () async {
        await _seedAuthUser('rusdifn08', id: 'demo_rusdi');
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await container.read(businessEnterpriseProvider.notifier).recordPosSale(
              orderNumber: '#8801',
              customerOrTable: 'Meja 02',
              paymentMethod: 'QRIS',
              totalRp: 75000,
              discountRp: 5000,
              cupsCount: 2,
              summaryTitle: '#8801 (2x Geisha)',
            );

        final afterSale = container.read(businessEnterpriseProvider);
        expect(afterSale.totalSalesRp, 1845000 + 75000);
        expect(afterSale.totalOrdersCount, 49);
        expect(afterSale.totalCupsSold, 64);

        await container.read(businessEnterpriseProvider.notifier).parkOrder(
              ParkedPosOrder(
                id: 'hold_1',
                tableLabel: 'Meja 04',
                orderType: 'Dine-In',
                customerName: 'Andi',
                itemsJson: const [],
                totalEstimateRp: 50000,
                createdAt: DateTime(2026, 12, 2),
              ),
            );
        expect(container.read(businessEnterpriseProvider).parkedOrders.length, 1);

        final report = container
            .read(businessEnterpriseProvider.notifier)
            .buildOwnerReportText('Coffee Labs Test');
        expect(report, contains('LAPORAN OPERASIONAL KEDAI'));
        expect(report, contains('Coffee Labs Test'));
      },
    );

    testWidgets(
      'Small tablet viewport (1024x768) adapts Home grid to 4x3 with zero overflow & WaiterCallStudioScreen uses 3-tab bottom navbar',
      (tester) async {
        await _seedAuthUser('cafe_real', id: 'biz_owner_1');
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: BusinessMainLayout(initialTabIndex: 0)),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byKey(const Key('biz_home_cards_grid_4col')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: WaiterCallStudioScreen(previewOnly: true),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('waiter_nav_calls')), findsOneWidget);
        expect(find.byKey(const Key('waiter_nav_qr')), findsOneWidget);
        expect(find.byKey(const Key('waiter_nav_settings')), findsOneWidget);

        await tester.tap(find.byKey(const Key('waiter_nav_qr')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('waiter_nav_settings')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
