import 'package:coffee_hub_mobile/features/business_pos/models/business_enterprise_models.dart';
import 'package:coffee_hub_mobile/features/business_pos/providers/business_enterprise_provider.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_dashboard_home_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_finance_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_main_layout.dart';
import 'package:coffee_hub_mobile/theme/business_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Mode Business Enterprise Bright Upgrade Tests', () {
    testWidgets(
      'Landscape BusinessMainLayout shows bright sidebar for all enterprise modules & switches to Keuangan cleanly',
      (tester) async {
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
        expect(find.byKey(const Key('biz_sidebar_item_0')), findsOneWidget);
        expect(find.byKey(const Key('biz_sidebar_item_5')), findsOneWidget);
        expect(find.byKey(const Key('biz_sidebar_item_6')), findsOneWidget);
        expect(find.byKey(const Key('biz_sidebar_item_7')), findsOneWidget);
        expect(find.byKey(const Key('biz_sidebar_item_8')), findsOneWidget);
        expect(find.byKey(const Key('biz_sidebar_item_9')), findsOneWidget);
        expect(find.byKey(const Key('biz_sidebar_item_10')), findsOneWidget);
        expect(find.byKey(const Key('biz_feature_card_pos_kasir')), findsOneWidget);
        expect(find.byKey(const Key('biz_feature_card_live_brew')), findsOneWidget);
        expect(find.byKey(const Key('biz_feature_card_waiter_call')), findsOneWidget);
        expect(find.byKey(const Key('biz_feature_card_radar_system')), findsOneWidget);
        expect(find.byKey(const Key('biz_feature_card_finance_report')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('biz_sidebar_item_7')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('Laporan Keuangan & P&L Kedai'), findsOneWidget);
        expect(find.byKey(const Key('finance_add_expense_btn')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Portrait BusinessDashboardHomeScreen renders large cards & card customization sheet cleanly without overflow',
      (tester) async {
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
        expect(find.byKey(const Key('cfg_pin_pos_kasir')), findsOneWidget);
        expect(find.byKey(const Key('cfg_save_cards_btn')), findsOneWidget);

        await tester.ensureVisible(find.byKey(const Key('cfg_pin_pos_kasir')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('cfg_pin_pos_kasir')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('cfg_save_cards_btn')));
        await tester.tap(find.byKey(const Key('cfg_save_cards_btn')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BusinessFinanceScreen records new OpEx expense and updates Net Profit cleanly',
      (tester) async {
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
      'BusinessEnterpriseNotifier tracks live POS sales, parked orders, and owner report export',
      () async {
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
  });
}
