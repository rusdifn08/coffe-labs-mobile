import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coffee_hub_mobile/core/storage/user_scoped_storage.dart';
import 'package:coffee_hub_mobile/features/business_pos/models/business_stock_models.dart';
import 'package:coffee_hub_mobile/features/business_pos/providers/business_enterprise_provider.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_dashboard_home_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_main_layout.dart';
import 'package:coffee_hub_mobile/features/business_pos/services/business_stock_service.dart';
import 'package:coffee_hub_mobile/models/business_pos_models.dart';
import 'package:coffee_hub_mobile/providers/workspace_mode_provider.dart';
import 'package:coffee_hub_mobile/services/business_pos_api_service.dart';

Future<void> _mockBusinessUser(String username, {String id = 'u_test'}) async {
  SharedPreferences.setMockInitialValues({
    'coffeehub_auth_user_json': jsonEncode({
      'id': id,
      'username': username,
      'full_name': username == 'rusdifn08' ? 'Admin Rusdi' : 'Cafe Pemula',
      'role': username == 'rusdifn08' ? 'admin' : 'user',
      'status': 'approved',
      'tier': 'business',
      'avatar_url': 'assets/images/characters/avatar_1.png',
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

  group('Mode Business Suite & Workspace Tests', () {
    test('WorkspaceMode enum includes business and switches state correctly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(workspaceModeProvider), WorkspaceMode.personalBrewer);

      container.read(workspaceModeProvider.notifier).switchToBusiness();
      expect(container.read(workspaceModeProvider), WorkspaceMode.business);

      container.read(workspaceModeProvider.notifier).switchToPersonal();
      expect(container.read(workspaceModeProvider), WorkspaceMode.personalBrewer);
    });

    test('BusinessStockService loads demo cafe stock for rusdifn08 and calculates capacity', () async {
      await _mockBusinessUser('rusdifn08', id: 'demo_rusdi');

      final items = await BusinessStockService.loadStockItems();
      expect(items.isNotEmpty, true);

      final hasBeans = items.any((i) => i.category == StockCategory.beans);
      final hasDairy = items.any((i) => i.category == StockCategory.dairy);
      final hasSyrup = items.any((i) => i.category == StockCategory.syrup);
      final hasPackaging = items.any((i) => i.category == StockCategory.packaging);

      expect(hasBeans, true);
      expect(hasDairy, true);
      expect(hasSyrup, true);
      expect(hasPackaging, true);

      final capacity = BusinessStockService.calculateTotalBrewCapacity(items);
      expect(capacity, greaterThan(0));

      final lowCount = BusinessStockService.getLowStockAlertCount(items);
      expect(lowCount, greaterThanOrEqualTo(1));
    });

    test('Non-rusdifn08 business accounts have ZERO dummy data (clean KPIs, empty stock, empty menu)', () async {
      await _mockBusinessUser('bisnis123', id: 'biz_real_owner');

      final stock = await BusinessStockService.loadStockItems();
      expect(stock, isEmpty);

      final menus = await BusinessPosApiService.fetchMenuList();
      expect(menus, isEmpty);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(businessEnterpriseProvider.notifier).reloadForActiveUser();
      final state = container.read(businessEnterpriseProvider);
      expect(state.isDemoUser, false);
      expect(state.baselineActive, false);
      expect(state.totalSalesRp, 0);
      expect(state.totalOrdersCount, 0);
      expect(state.totalCupsSold, 0);
      expect(state.topMenuData, isEmpty);
    });

    test('BusinessStockService records restock and usage with audit logs for rusdifn08', () async {
      await _mockBusinessUser('rusdifn08', id: 'demo_rusdi');

      final items = await BusinessStockService.loadStockItems();
      final bean = items.firstWhere((i) => i.category == StockCategory.beans);
      final initialQty = bean.currentQty;

      final successRestock = await BusinessStockService.restockItem(
        itemId: bean.id,
        addQty: 500,
        barista: 'Barista Tester',
        note: 'Restock test batch',
      );
      expect(successRestock, true);

      var updatedItems = await BusinessStockService.loadStockItems();
      var updatedBean = updatedItems.firstWhere((i) => i.id == bean.id);
      expect(updatedBean.currentQty, initialQty + 500);

      final successUsage = await BusinessStockService.recordUsage(
        itemId: bean.id,
        deductQty: 100,
        barista: 'Barista Tester',
        note: 'Dial-in espresso morning',
        isWaste: true,
      );
      expect(successUsage, true);

      updatedItems = await BusinessStockService.loadStockItems();
      updatedBean = updatedItems.firstWhere((i) => i.id == bean.id);
      expect(updatedBean.currentQty, initialQty + 500 - 100);

      final logs = await BusinessStockService.loadRecentLogs();
      expect(logs.isNotEmpty, true);
      expect(logs.any((l) => l.actionType == 'Waste/Tumpah'), true);
      expect(logs.any((l) => l.actionType == 'Restock'), true);
    });

    testWidgets('BusinessMainLayout renders tabs and switches between Home, Display, Stock & Setting', (tester) async {
      await _mockBusinessUser('rusdifn08', id: 'demo_rusdi');
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: BusinessMainLayout(initialTabIndex: 0),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Home'), findsWidgets);
      expect(find.text('Kasir'), findsWidgets);
      expect(find.text('Display'), findsWidgets);
      expect(find.text('Stock'), findsWidgets);
      expect(find.text('Setting'), findsWidgets);
      expect(find.text('Mode Personal'), findsWidgets);

      await tester.tap(find.text('Display').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Luncurkan Layar Penuh Kiosk AOD'), findsOneWidget);

      await tester.tap(find.text('Stock').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Stock Opname Bahan Baku'), findsOneWidget);
      expect(find.text('Semua'), findsOneWidget);

      await tester.tap(find.text('Setting').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Shift Operasional Aktif'), findsOneWidget);
    });

    testWidgets('BusinessDashboardHomeScreen renders 1-row KPIs, 10 compact actions & editable cafe identity for rusdifn08', (tester) async {
      await _mockBusinessUser('rusdifn08', id: 'demo_rusdi');
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: BusinessDashboardHomeScreen(),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('OMSET HARI INI'), findsOneWidget);
      expect(find.text('Rp 1.845.000'), findsOneWidget);
      expect(find.text('Transaksi'), findsOneWidget);
      expect(find.text('48 Order'), findsOneWidget);
      expect(find.text('Cup Kopi'), findsOneWidget);
      expect(find.text('62 Cup'), findsOneWidget);
      expect(find.text('Rata-rata'), findsOneWidget);
      expect(find.text('Rp 38.4k'), findsOneWidget);

      expect(find.text('POS Kasir'), findsOneWidget);
      expect(find.text('Display Kiosk'), findsOneWidget);
      expect(find.text('Stock Opname'), findsOneWidget);
      expect(find.text('Rekap Shift'), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.pencil).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Ubah Identitas Kafe / Resto'), findsOneWidget);
      expect(find.text('PILIH LOGO EMBLEM SPESIAL KAFE'), findsOneWidget);
    });
  });
}
