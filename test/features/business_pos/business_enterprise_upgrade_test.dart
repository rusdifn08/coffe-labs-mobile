import 'dart:convert';
import 'dart:typed_data';
import 'package:coffee_hub_mobile/core/network/rust_api_client.dart';
import 'package:coffee_hub_mobile/core/storage/user_scoped_storage.dart';
import 'package:coffee_hub_mobile/features/business_pos/models/business_enterprise_models.dart';
import 'package:coffee_hub_mobile/features/business_pos/providers/business_enterprise_provider.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_dashboard_home_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_finance_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_main_layout.dart';
import 'package:coffee_hub_mobile/features/business_pos/services/business_stock_service.dart';
import 'package:coffee_hub_mobile/features/business_pos/services/store_logo_bg_remover_service.dart';
import 'package:coffee_hub_mobile/features/business_pos/widgets/business_navbar_customizer_sheet.dart';
import 'package:coffee_hub_mobile/features/business_pos/widgets/business_store_profile_dialog.dart';
import 'package:coffee_hub_mobile/features/live_brew/presentation/controllers/live_brew_mirror_controller.dart';
import 'package:coffee_hub_mobile/features/table_qr_suite/presentation/controllers/table_qr_suite_controller.dart';
import 'package:coffee_hub_mobile/features/waiter_call/presentation/screens/waiter_call_studio_screen.dart';
import 'package:coffee_hub_mobile/models/business_pos_models.dart';
import 'package:coffee_hub_mobile/repositories/auth_repository.dart';
import 'package:coffee_hub_mobile/services/auth_service.dart';
import 'package:coffee_hub_mobile/theme/business_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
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

        // Clean non-rusdifn08 account defaults to masked *** KPI on Home until password unlocked
        expect(find.text('OMSET HARI INI'), findsOneWidget);
        expect(find.text('Rp ***'), findsAtLeastNWidgets(2));
        expect(find.text('*** Order'), findsOneWidget);
        expect(find.text('*** Cup'), findsOneWidget);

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

    test(
      'StoreLogoBgRemoverService removes solid red, dark navy & white-framed colored card backgrounds cleanly',
      () async {
        // 1. White outer rounded margin + Red card + Yellow/White center logo (LEGO sticker scenario)
        final framed = img.Image(width: 80, height: 80);
        img.fill(framed, color: img.ColorRgb8(255, 255, 255));
        for (var y = 6; y < 74; y++) {
          for (var x = 6; x < 74; x++) {
            framed.setPixelRgb(x, y, 210, 16, 18); // Red card background
          }
        }
        for (var y = 26; y < 54; y++) {
          for (var x = 22; x < 58; x++) {
            framed.setPixelRgb(x, y, 255, 215, 0); // Gold/Yellow inner logo
          }
        }
        final resFramed = await StoreLogoBgRemoverService.processLogoBytes(
          Uint8List.fromList(img.encodePng(framed)),
          removeBackground: true,
          tolerance: 42,
        );
        expect(resFramed.backgroundRemoved, isTrue);
        final outFramed = img.decodePng(resFramed.pngBytes)!;
        expect(outFramed.getPixel(1, 1).a, 0);
        // Center logo stays fully opaque and tight-cropped cleanly
        expect(
          outFramed.getPixel(outFramed.width ~/ 2, outFramed.height ~/ 2).a,
          greaterThan(230),
        );
        // Trimmed result should be mostly yellow inner logo, not a huge 80px red square
        final centerPixel = outFramed.getPixel(
          outFramed.width ~/ 2,
          outFramed.height ~/ 2,
        );
        expect(centerPixel.g, greaterThan(180));

        // 2. Dark navy studio backdrop around bright white icon
        final darkBg = img.Image(width: 64, height: 64);
        img.fill(darkBg, color: img.ColorRgb8(18, 28, 54));
        for (var y = 20; y < 44; y++) {
          for (var x = 20; x < 44; x++) {
            darkBg.setPixelRgb(x, y, 250, 248, 240);
          }
        }
        final resDark = await StoreLogoBgRemoverService.processLogoBytes(
          Uint8List.fromList(img.encodePng(darkBg)),
          removeBackground: true,
          tolerance: 42,
        );
        expect(resDark.backgroundRemoved, isTrue);
        final outDark = img.decodePng(resDark.pngBytes)!;
        expect(outDark.getPixel(0, 0).a, 0);
        expect(outDark.getPixel(outDark.width ~/ 2, outDark.height ~/ 2).a, 255);
      },
    );

    testWidgets(
      'Mobile portrait Home hides Mode Personal text & toggles KPI cards cleanly without overflow',
      (tester) async {
        await _seedAuthUser('rusdifn08', id: 'demo_rusdi');
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(body: BusinessDashboardHomeScreen()),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Portrait phone shows only Mode Personal icon (no text cluttering store name)
        expect(find.byKey(const Key('biz_home_personal_mode_btn')), findsOneWidget);
        expect(find.text('Mode Personal'), findsNothing);

        // All 4 KPI cards initially visible
        expect(find.text('OMSET HARI INI'), findsOneWidget);
        expect(find.text('Transaksi'), findsOneWidget);
        expect(find.text('Cup Kopi'), findsOneWidget);
        expect(find.text('Rata-rata'), findsOneWidget);

        // Hide only Omset & Rata-rata individually via settings
        final cur = container.read(businessEnterpriseProvider).settings;
        await container.read(businessEnterpriseProvider.notifier).updateSettings(
              cur.copyWith(showKpiOmset: false, showKpiRataRata: false),
            );
        await tester.pumpAndSettle();
        expect(find.text('OMSET HARI INI'), findsNothing);
        expect(find.text('Rata-rata'), findsNothing);
        expect(find.text('Transaksi'), findsOneWidget);
        expect(find.text('Cup Kopi'), findsOneWidget);

        // 1-tap toggle KPI visibility button hides remaining KPIs
        await tester.tap(find.byKey(const Key('biz_home_toggle_kpi_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Transaksi'), findsNothing);
        expect(find.text('Cup Kopi'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BusinessStoreProfileDialog hides Upload Foto Toko/Cutout labels, uses icon-only emblems & supports Link Tetap vs Re-Link & Save',
      (tester) async {
        await _seedAuthUser('cafe_real', id: 'biz_owner_1');
        tester.view.physicalSize = const Size(420, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer();
        addTearDown(container.dispose);

        BusinessStoreConfig? result;
        const baseConfig = BusinessStoreConfig(
          id: 'st-1',
          ownerUserId: 'biz_owner_1',
          storeName: 'Fugol Coffee',
          cafeSlug: 'fugol-coffee',
          storeTagline: 'Specialty Slow Bar',
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Scaffold(
                body: Consumer(
                  builder: (ctx, ref, _) => Center(
                    child: ElevatedButton(
                      key: const Key('open_profile_test_btn'),
                      onPressed: () async {
                        result = await showBusinessStoreProfileDialog(
                          ctx,
                          ref: ref,
                          currentConfig: baseConfig,
                        );
                      },
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open_profile_test_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Upload Foto Toko'), findsNothing);
        expect(find.text('Roast Flame & Bean'), findsNothing);
        expect(find.text('Remove Background'), findsOneWidget);
        expect(find.textContaining('Cutout'), findsNothing);
        expect(find.byKey(const Key('profile_upload_photo_btn')), findsOneWidget);
        expect(find.byKey(const Key('profile_emblem_roaster_drum')), findsOneWidget);

        // Edit cafe name -> triggers Re-Link vs Link Tetap confirmation dialog
        await tester.enterText(find.byType(TextField).first, 'Kopi Senja Baru');
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('profile_save_btn')));
        await tester.tap(find.byKey(const Key('profile_save_btn')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('profile_link_change_dialog')), findsOneWidget);
        expect(find.byKey(const Key('profile_confirm_keep_link_btn')), findsOneWidget);
        expect(find.byKey(const Key('profile_confirm_relink_btn')), findsOneWidget);

        // Choose Link Tetap -> name updates while slug stays fugol-coffee!
        await tester.tap(find.byKey(const Key('profile_confirm_keep_link_btn')));
        await tester.pumpAndSettle();

        expect(result?.storeName, 'Kopi Senja Baru');
        expect(result?.cafeSlug, 'fugol-coffee');
        expect(container.read(liveBrewMirrorProvider).branding?.cafeDisplayName, 'Kopi Senja Baru');
        expect(container.read(liveBrewMirrorProvider).branding?.cafeSlug, 'fugol-coffee');
        expect(container.read(tableQrSuiteProvider).config.cafeSlug, 'fugol-coffee');

        // Re-open -> change name again & choose Re-Link & Save -> slug updates to roastery-senja!
        await tester.tap(find.byKey(const Key('open_profile_test_btn')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'Roastery Senja');
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('profile_save_btn')));
        await tester.tap(find.byKey(const Key('profile_save_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('profile_confirm_relink_btn')));
        await tester.pumpAndSettle();

        expect(result?.storeName, 'Roastery Senja');
        expect(result?.cafeSlug, 'roastery-senja');
        expect(container.read(liveBrewMirrorProvider).branding?.cafeSlug, 'roastery-senja');
        expect(container.read(tableQrSuiteProvider).config.cafeSlug, 'roastery-senja');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BusinessMainLayout mobile bottom navbar customizes Left (Kasir), Center (Display) & Right (Stock) freely to Live Brew / Radar / Review at 360x780',
      (tester) async {
        await _seedAuthUser('rusdifn08', id: 'demo_rusdi');
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: BusinessMainLayout(initialTabIndex: 0),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Open Atur Navbar customizer sheet via context on BusinessMainLayout
        final layoutCtx = tester.element(find.byType(BusinessMainLayout));
        showBusinessNavbarCustomizerSheet(layoutCtx);
        await tester.pumpAndSettle();

        // Assign Center Notch -> Live Brew (tabIndex 5)
        await tester.tap(find.byKey(const Key('nav_custom_mod_5')));
        await tester.pumpAndSettle();

        // Assign Left slot -> Radar (tabIndex 8)
        await tester.tap(find.byKey(const Key('nav_custom_slot_left')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('nav_custom_mod_8')));
        await tester.pumpAndSettle();

        // Assign Right slot -> Review (tabIndex 13)
        await tester.tap(find.byKey(const Key('nav_custom_slot_right')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('nav_custom_mod_13')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('nav_custom_done_btn')));
        await tester.pumpAndSettle();

        // Verify navbar labels updated cleanly without overflow
        expect(
          find.descendant(
            of: find.byKey(const Key('biz_bottom_nav_center')),
            matching: find.text('Live Brew'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('biz_bottom_nav_left')),
            matching: find.text('Radar'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('biz_bottom_nav_right')),
            matching: find.text('Review'),
          ),
          findsOneWidget,
        );

        // Tapping Center (Live Brew) switches directly into CustomerLiveBrewTrackerScreen!
        await tester.tap(find.byKey(const Key('biz_bottom_nav_center')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('QR Meja'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
