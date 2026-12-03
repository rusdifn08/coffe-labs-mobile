import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coffee_hub_mobile/features/business_pos/models/business_enterprise_models.dart';
import 'package:coffee_hub_mobile/features/business_pos/providers/business_enterprise_provider.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_cashier_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_main_layout.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_menu_management_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/services/store_logo_bg_remover_service.dart';
import 'package:coffee_hub_mobile/features/business_pos/services/thermal_receipt_service.dart';
import 'package:coffee_hub_mobile/features/business_pos/widgets/receipt_preview_modal.dart';
import 'package:coffee_hub_mobile/features/qris_billing/domain/services/emvco_qris_converter.dart';
import 'package:coffee_hub_mobile/models/business_pos_models.dart';
import 'package:coffee_hub_mobile/providers/workspace_mode_provider.dart';
import 'package:coffee_hub_mobile/services/business_pos_api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Business Menu Sync, Soft Delete & No Dummy Data', () {
    test('fetchMenuList returns empty without injecting dummy items', () async {
      final items = await BusinessPosApiService.fetchMenuList();
      expect(items, isEmpty);
    });

    test('soft delete moves item to Trash and restore brings it back', () async {
      final created = await BusinessPosApiService.createMenuItem({
        'name': 'Espresso Tonic Signature',
        'description': 'Double espresso + tonic water',
        'category': 'Signature Coffee',
        'price_cents': 38000,
        'show_in_pos': true,
        'show_in_aod': false,
      });
      expect(created, isNotNull);

      var active = await BusinessPosApiService.fetchMenuList();
      expect(active.map((e) => e.name), contains('Espresso Tonic Signature'));

      // Soft delete -> hilang dari aktif, masuk tempat sampah
      await BusinessPosApiService.deleteMenuItem(
        created!.id,
        itemSnapshot: created,
      );
      active = await BusinessPosApiService.fetchMenuList();
      expect(active.where((e) => e.id == created.id), isEmpty);

      var trash = await BusinessPosApiService.loadTrashMenuItems();
      expect(trash.length, 1);
      expect(trash.first.id, created.id);
      expect(trash.first.isDeleted, isTrue);

      // Restore -> kembali ke aktif, hilang dari tempat sampah
      final restored = await BusinessPosApiService.restoreMenuItem(created.id);
      expect(restored, isNotNull);
      active = await BusinessPosApiService.fetchMenuList();
      expect(active.map((e) => e.name), contains('Espresso Tonic Signature'));
      trash = await BusinessPosApiService.loadTrashMenuItems();
      expect(trash, isEmpty);

      // Permanent delete
      await BusinessPosApiService.deleteMenuItem(restored!.id);
      await BusinessPosApiService.permanentDeleteMenuItem(restored.id);
      expect(await BusinessPosApiService.loadTrashMenuItems(), isEmpty);
      expect(await BusinessPosApiService.fetchMenuList(), isEmpty);
    });
  });

  group('Thermal Receipt Word-Wrap, Alignment & Enterprise Settings', () {
    test('58mm plain text does not mid-word clip long footer and includes shift',
        () {
      final data = ThermalReceiptData(
        storeName: 'Fugol Coffee Roastery',
        storeAddress: 'Jl. Riau No. 48 Bandung',
        orderNumber: '#8842',
        orderTime: DateTime(2026, 12, 2, 14, 15),
        cashierName: 'Raka Pratama',
        shiftName: 'Shift Sore',
        customerName: 'Dine-In • Meja 04',
        items: [
          const PosCartItem(
            menuItem: BusinessMenuItem(
              id: 'm1',
              storeId: 's1',
              name: 'Geisha Panama Carbonic Filter',
              description: '',
              category: 'Filter Coffee',
              priceCents: 45000,
              assetUrl: '',
              assetFormat: 'PNG',
            ),
            quantity: 2,
          ),
        ],
        subtotal: 90000,
        discount: 0,
        tax: 9000,
        serviceCharge: 4500,
        taxPercent: 10,
        servicePercent: 5,
        grandTotal: 103500,
        paymentMethod: 'QRIS',
        footerNote: 'Terima kasih telah menikmati kopi kami bersama keluarga!',
      );

      final plain = ThermalReceiptService.generate58mmPlainText(data);
      expect(plain, contains('FUGOL COFFEE ROASTERY'));
      expect(plain, contains('Shift'));
      expect(plain, contains('Shift Sore'));
      expect(plain, contains('PB1 (10%)'));
      expect(plain, contains('Service (5%)'));
      expect(plain, contains('keluarga!'));
      expect(plain, isNot(contains('menikmati kop\n')));
    });

    test('Static Cafe QRIS converts cleanly into Dynamic QRIS with exact amount',
        () {
      final dyn = EmvcoQrisConverter.buildDynamicQris(
        45000,
        staticQris: EmvcoQrisConverter.defaultCoffeelabsStaticQris,
      );
      expect(EmvcoQrisConverter.verifyQrisCrc16(dyn), isTrue);
      final tags = EmvcoQrisConverter.parseEmvcoTlv(dyn);
      expect(tags.any((t) => t.$1 == '01' && t.$2 == '12'), isTrue);
      expect(tags.any((t) => t.$1 == '54' && t.$2 == '45000'), isTrue);
    });
  });

  group('Workspace Persistence & Navigation UX', () {
    test('WorkspaceModeController persists business mode until personal click',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container
          .read(workspaceModeProvider.notifier)
          .forceSetMode(WorkspaceMode.business);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('coffeehub_workspace_mode_v1'), 'business');

      await container.read(workspaceModeProvider.notifier).switchToPersonal();
      expect(prefs.getString('coffeehub_workspace_mode_v1'), 'personal');
    });

    testWidgets(
      'BusinessSettingsScreen removes Beralih Workspace card & back arrow, shows QRIS & Shift',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: BusinessMainLayout(initialTabIndex: 4),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Beralih Workspace'), findsNothing);
        expect(find.byKey(const Key('settings_switch_personal_btn')), findsOneWidget);
        expect(find.byType(BackButton), findsNothing);
        expect(find.byIcon(CupertinoIcons.back), findsNothing);
        expect(find.text('QRIS KAFE (STATIS → DINAMIS OTOMATIS)'), findsOneWidget);
        expect(find.text('Shift Operasional Aktif'), findsOneWidget);
        expect(find.text('Foto & Logo Toko'), findsOneWidget);
        expect(find.text('Target Omset Harian'), findsOneWidget);
        expect(find.text('Test Print Struk 58mm'), findsOneWidget);
      },
    );

    testWidgets(
      'Sidebar hides right-arrow when collapsed and expands on tapping Store Logo; Home hides Grid 5x2 modul text',
      (tester) async {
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
        await tester.pump(const Duration(milliseconds: 350));

        // Home must NOT display Grid 5x2 · 10 Modul chip
        expect(find.textContaining('Grid 5×2'), findsNothing);
        expect(find.textContaining('10 Modul'), findsNothing);

        // Collapse sidebar
        await tester.tap(find.byKey(const Key('biz_sidebar_collapse_btn')));
        await tester.pumpAndSettle();

        // When collapsed, NO right-arrow expand button should appear
        expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
        expect(find.byKey(const Key('biz_sidebar_collapse_btn')), findsNothing);

        // Tap store logo itself -> expands sidebar back
        await tester.tap(find.byKey(const Key('biz_sidebar_logo_toggle_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('biz_sidebar_collapse_btn')), findsOneWidget);
      },
    );

    test(
      'StoreLogoBgRemoverService removes outer solid background while preserving inner logo',
      () async {
        // 48x48 white background, central 24x24 espresso square with an inner 6x6 white highlight
        final raw = img.Image(width: 48, height: 48, numChannels: 4);
        img.fill(raw, color: img.ColorRgba8(255, 255, 255, 255));
        img.fillRect(
          raw,
          x1: 12,
          y1: 12,
          x2: 35,
          y2: 35,
          color: img.ColorRgba8(74, 46, 27, 255),
        );
        img.fillRect(
          raw,
          x1: 21,
          y1: 21,
          x2: 26,
          y2: 26,
          color: img.ColorRgba8(255, 255, 255, 255),
        );
        final inputBytes = Uint8List.fromList(img.encodePng(raw));

        final res = await StoreLogoBgRemoverService.processLogoBytes(
          inputBytes,
          removeBackground: true,
        );
        expect(res.backgroundRemoved, isTrue);
        expect(res.dataUri, startsWith('data:image/png;base64,'));

        final out = img.decodeImage(res.pngBytes)!;
        // Outer corner is transparent
        expect(out.getPixel(0, 0).a, equals(0));
        // Center inner highlight remains opaque white
        final center = out.getPixel(out.width ~/ 2, out.height ~/ 2);
        expect(center.a, equals(255));
        expect(center.r.toInt(), greaterThan(240));
      },
    );

    testWidgets(
      'BusinessCashierScreen hides menus with showInPos == false',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await BusinessPosApiService.createMenuItem({
          'name': 'Latte Kasir Aktif',
          'category': 'Milk Based',
          'price_cents': 32000,
          'asset_url': '',
          'show_in_pos': true,
          'show_in_aod': true,
        });
        await BusinessPosApiService.createMenuItem({
          'name': 'Menu Pajangan AOD Saja',
          'category': 'Signature Coffee',
          'price_cents': 55000,
          'asset_url': '',
          'show_in_pos': false,
          'show_in_aod': true,
        });

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: BusinessCashierScreen(isEmbeddedInTab: true),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Latte Kasir Aktif'), findsOneWidget);
        expect(find.text('Menu Pajangan AOD Saja'), findsNothing);
      },
    );

    testWidgets(
      'BusinessMenuManagementScreen renders Tempat Sampah filter chip',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: BusinessMenuManagementScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Tempat Sampah'), findsOneWidget);
      },
    );

    testWidgets('ReceiptPreviewModal renders structured fields without cutoff',
        (tester) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final data = ThermalReceiptData(
        storeName: 'Coffee Labs Bar',
        storeAddress: 'Jl. Riau No. 48 Bandung',
        orderNumber: '#1099',
        orderTime: DateTime(2026, 12, 2, 13, 30),
        cashierName: 'Barista Raka',
        shiftName: 'Shift Siang',
        customerName: 'Meja 02',
        items: const [
          PosCartItem(
            menuItem: BusinessMenuItem(
              id: 'm1',
              storeId: 's1',
              name: 'V60 Ethiopia Guji',
              description: '',
              category: 'Filter Coffee',
              priceCents: 35000,
              assetUrl: '',
              assetFormat: 'PNG',
            ),
            quantity: 1,
          ),
        ],
        subtotal: 35000,
        discount: 0,
        tax: 3500,
        serviceCharge: 0,
        taxPercent: 10,
        servicePercent: 0,
        grandTotal: 38500,
        paymentMethod: 'QRIS',
        footerNote: 'Terima kasih telah menikmati kopi kami!',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReceiptPreviewModal(
              data: data,
              onNewTransaction: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('COFFEE LABS BAR'), findsOneWidget);
      expect(find.text('Shift Siang'), findsOneWidget);
      expect(find.text('PB1 (10%)'), findsOneWidget);
      expect(find.text('TOTAL BAYAR'), findsOneWidget);
      expect(
        find.text('Terima kasih telah menikmati kopi kami!'),
        findsOneWidget,
      );
    });
  });

  group('Enterprise Settings Model Persistence', () {
    test('BusinessEnterpriseSettings serializes shiftOptions and cafeStaticQris',
        () {
      const s = BusinessEnterpriseSettings(
        activeShiftName: 'Shift Sore',
        shiftOptions: ['Shift Pagi', 'Shift Sore'],
        cafeStaticQris: EmvcoQrisConverter.defaultCoffeelabsStaticQris,
      );
      final parsed = BusinessEnterpriseSettings.fromJson(s.toJson());
      expect(parsed.activeShiftName, 'Shift Sore');
      expect(parsed.shiftOptions, ['Shift Pagi', 'Shift Sore']);
      expect(
        parsed.cafeStaticQris,
        EmvcoQrisConverter.defaultCoffeelabsStaticQris,
      );
      expect(
        BusinessEnterpriseNotifier.new,
        isNotNull,
      );
    });
  });
}
