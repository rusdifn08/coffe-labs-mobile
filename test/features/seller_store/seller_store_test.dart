import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:coffee_hub_mobile/features/auth/controllers/auth_controller.dart';
import 'package:coffee_hub_mobile/features/plan_hub/presentation/screens/business_plan_hub_screen.dart';
import 'package:coffee_hub_mobile/features/seller_store/data/services/adaptive_photo_compressor_service.dart';
import 'package:coffee_hub_mobile/features/seller_store/domain/seller_store_models.dart';
import 'package:coffee_hub_mobile/features/seller_store/presentation/controllers/seller_store_controller.dart';
import 'package:coffee_hub_mobile/features/seller_store/presentation/screens/public_seller_storefront_screen.dart';
import 'package:coffee_hub_mobile/features/seller_store/presentation/screens/seller_orders_screen.dart';
import 'package:coffee_hub_mobile/features/seller_store/presentation/screens/seller_product_editor_screen.dart';
import 'package:coffee_hub_mobile/features/seller_store/presentation/screens/seller_products_list_screen.dart';
import 'package:coffee_hub_mobile/features/seller_store/presentation/screens/seller_store_hub_screen.dart';
import 'package:coffee_hub_mobile/features/seller_store/presentation/screens/seller_store_settings_screen.dart';
import 'package:coffee_hub_mobile/features/seller_store/presentation/screens/seller_vouchers_showcases_screen.dart';
import 'package:coffee_hub_mobile/screens/marketplace_screen.dart';
import 'package:coffee_hub_mobile/services/auth_service.dart';
import 'package:coffee_hub_mobile/services/marketplace_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBizAuthController extends AuthController {
  @override
  Future<AuthUser?> build() async => const AuthUser(
        id: 'biz-seller-1',
        username: 'roastery_kobar',
        email: 'seller@coffeelabs.id',
        fullName: 'Kobar Roastery Owner',
        role: 'user',
        status: 'active',
        tier: 'Business',
        avatarUrl: '',
      );
}

class _SeededSellerNotifier extends SellerStoreNotifier {
  @override
  SellerStoreState build() => SellerStoreState(
        hasStore: true,
        previewOnly: true,
        store: const SellerStoreProfile(
          id: 'store-seeded-1',
          storeSlug: 'kobar-roastery',
          storeName: 'Kobar Seeded Roastery',
          storeDescription: 'Roastery specialty Indonesia.',
          cityOrigin: 'Bandung',
          pickupAddress: 'Jl. Dago No. 88',
        ),
        showcases: const [
          SellerShowcaseModel(id: 'sc-1', name: 'Arabika', productsCount: 1),
        ],
        products: const [
          SellerProductModel(
            id: 'prod-1',
            storeId: 'store-seeded-1',
            showcaseId: 'sc-1',
            title: 'Flores Bajawa Honey 250g',
            priceIdr: 118000,
            stockQty: 14,
            primaryImageUrl: '',
            hasVariants: true,
            variants: [
              SellerVariantModel(
                id: 'v-1',
                weightGrams: 250,
                grindOption: 'Biji Utuh (Whole Bean)',
                variantLabel: '250g • Biji Utuh',
                priceIdr: 118000,
                stockQty: 14,
              ),
            ],
          ),
        ],
        orders: [
          SellerOrderModel(
            id: 'ord-1',
            orderNumber: 'CL-20261130-01',
            buyerName: 'Budi Santoso',
            shippingAddressText: 'Jl. Sudirman Kav 10, Jakarta',
            courierCode: 'JNE',
            grandTotalIdr: 136000,
            fulfillmentStatus: 'TO_SHIP',
            createdAt: DateTime(2026, 11, 30, 10, 0),
          ),
        ],
      );
}

Uint8List _buildSyntheticPhotoBmp(int width, int height) {
  final image = img.Image(width: width, height: height, numChannels: 3);
  for (var y = 0; y < height; y++) {
    final ty = y / height;
    for (var x = 0; x < width; x++) {
      final tx = x / width;
      final wave = (math.sin(tx * 18) * math.cos(ty * 14) + 1) * 0.5;
      final r = (95 + tx * 90 + wave * 35).round().clamp(0, 255);
      final g = (55 + ty * 75 + wave * 28).round().clamp(0, 255);
      final b = (32 + (1 - tx) * 45 + wave * 20).round().clamp(0, 255);
      image.setPixelRgb(x, y, r, g, b);
    }
  }
  return Uint8List.fromList(img.encodeBmp(image));
}

void _expectWebpHeader(List<int> bytes) {
  expect(bytes.length, greaterThan(12));
  expect(ascii.decode(bytes.sublist(0, 4)), 'RIFF');
  expect(ascii.decode(bytes.sublist(8, 12)), 'WEBP');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MarketplaceService.instance.replaceProductsForTest(const []);
  });

  group('Ultra-Compact Adaptive WebP Compression Engine', () {
    test('storeLogo compresses >2MB photo into <=35KB 400x400 WebP + BlurHash',
        () async {
      final rawBmp = _buildSyntheticPhotoBmp(1024, 1024);
      expect(rawBmp.length, greaterThan(2 * 1024 * 1024));

      final res = await AdaptivePhotoCompressorService.compressBytes(
        rawBmp,
        SellerAssetBudget.storeLogo,
      );

      _expectWebpHeader(res.webpBytes);
      expect(res.compressedSizeBytes, lessThanOrEqualTo(35 * 1024));
      expect(res.width, lessThanOrEqualTo(400));
      expect(res.height, lessThanOrEqualTo(400));
      expect(res.blurHash.length, greaterThanOrEqualTo(6));
      expect(res.savingsPercent, greaterThan(90));
    });

    test('productPhoto compresses >2MB photo into <=90KB <=960px WebP + BlurHash',
        () async {
      final rawBmp = _buildSyntheticPhotoBmp(1100, 1100);
      expect(rawBmp.length, greaterThan(2 * 1024 * 1024));

      final res = await AdaptivePhotoCompressorService.compressBytes(
        rawBmp,
        SellerAssetBudget.productPhoto,
      );

      _expectWebpHeader(res.webpBytes);
      expect(res.compressedSizeBytes, lessThanOrEqualTo(90 * 1024));
      expect(res.width, lessThanOrEqualTo(960));
      expect(res.height, lessThanOrEqualTo(960));
      expect(res.blurHash.length, greaterThanOrEqualTo(6));
    });

    test('storeBanner crops 2:1 and compresses into <=80KB <=1200x600 WebP',
        () async {
      final rawBmp = _buildSyntheticPhotoBmp(1400, 900);
      expect(rawBmp.length, greaterThan(2 * 1024 * 1024));

      final res = await AdaptivePhotoCompressorService.compressBytes(
        rawBmp,
        SellerAssetBudget.storeBanner,
      );

      _expectWebpHeader(res.webpBytes);
      expect(res.compressedSizeBytes, lessThanOrEqualTo(80 * 1024));
      expect(res.width, lessThanOrEqualTo(1200));
      expect(res.height, lessThanOrEqualTo(600));
      expect(res.blurHash.length, greaterThanOrEqualTo(6));
    });
  });

  group('Marketplace Dummy Removal Verification', () {
    testWidgets('Marketplace starts empty without hardcoded dummy beans/gear',
        (tester) async {
      expect(MarketplaceService.instance.products, isEmpty);
      expect(MarketplaceService.instance.publicStores, isEmpty);

      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_FakeBizAuthController.new),
          ],
          child: const MaterialApp(home: MarketplaceScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hario V60 Ceramic Dripper 02'), findsNothing);
      expect(find.text('Timemore Chestnut C3 ESP Pro'), findsNothing);
      expect(find.text('Muat Ulang Katalog'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Shopee Seller Hub Flow & Mobile Layout (360x780)', () {
    testWidgets(
        'Business Hub opens Seller Onboarding -> Dashboard -> Product -> Vouchers -> Storefront',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_FakeBizAuthController.new),
          ],
          child: const MaterialApp(home: BusinessPlanHubScreen()),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> scrollAndTap(Finder target, Type screenType) async {
        final scrollable = find.descendant(
          of: find.byType(screenType),
          matching: find.byType(Scrollable),
        ).first;
        await tester.scrollUntilVisible(target, 220, scrollable: scrollable);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await scrollAndTap(
        find.byKey(const Key('biz_card_marketplace')),
        BusinessPlanHubScreen,
      );

      expect(find.byType(SellerStoreHubScreen), findsOneWidget);
      expect(find.text('Buka Toko Resmi Coffee Labs'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('onboarding_store_name_field')),
        'Kobar Specialty Roastery',
      );
      await tester.enterText(
        find.byKey(const Key('onboarding_city_field')),
        'Bandung',
      );
      await scrollAndTap(
        find.byKey(const Key('onboarding_open_store_btn')),
        SellerStoreHubScreen,
      );

      expect(find.text('Kobar Specialty Roastery'), findsOneWidget);
      expect(find.text('Status Pesanan Saya'), findsOneWidget);

      // Add Product with Variant Matrix
      await scrollAndTap(
        find.byKey(const Key('seller_menu_add_product')),
        SellerStoreHubScreen,
      );

      await tester.enterText(
        find.byKey(const Key('seller_product_title_input')),
        'Arabika Gayo Wine 250g',
      );
      await scrollAndTap(
        find.byKey(const Key('seller_variant_toggle')),
        SellerProductEditorScreen,
      );
      expect(find.textContaining('kombinasi varian'), findsOneWidget);

      final publishBtn = find.byKey(const Key('seller_publish_product_btn'));
      await tester.tap(publishBtn);
      await tester.pumpAndSettle();

      expect(find.text('1 SKU terdaftar'), findsOneWidget);

      // My Products + Quick Price/Stock Sheet
      await scrollAndTap(
        find.byKey(const Key('seller_menu_my_products')),
        SellerStoreHubScreen,
      );

      expect(find.byType(SellerProductsListScreen), findsOneWidget);
      expect(find.text('Arabika Gayo Wine 250g'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.flash_on_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quick_save_price_stock_btn')));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Vouchers & Showcases
      await scrollAndTap(
        find.byKey(const Key('seller_menu_vouchers')),
        SellerStoreHubScreen,
      );

      expect(find.byType(SellerVouchersShowcasesScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('seller_create_voucher_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('voucher_code_field')),
        'KOPIHEMAT',
      );
      await tester.tap(find.byKey(const Key('voucher_submit_btn')));
      await tester.pumpAndSettle();
      expect(find.text('KOPIHEMAT'), findsOneWidget);

      await tester.tap(find.byKey(const Key('seller_tab_showcases')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('seller_create_showcase_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('showcase_name_field')),
        'Single Origin Pilihan',
      );
      await tester.tap(find.byKey(const Key('showcase_submit_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Single Origin Pilihan'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Public Storefront Preview
      final viewStoreBtn = find.byKey(const Key('seller_view_storefront_btn'));
      final hubScroll = find.descendant(
        of: find.byType(SellerStoreHubScreen),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(viewStoreBtn, -220, scrollable: hubScroll);
      await tester.pumpAndSettle();
      await tester.tap(viewStoreBtn);
      await tester.pumpAndSettle();

      expect(find.byType(PublicSellerStorefrontScreen), findsOneWidget);
      expect(find.text('Kobar Specialty Roastery'), findsAtLeastNWidgets(1));
      expect(find.text('Klaim'), findsOneWidget);
      final storefrontScroll = find.descendant(
        of: find.byType(PublicSellerStorefrontScreen),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(
        find.text('Arabika Gayo Wine 250g').first,
        220,
        scrollable: storefrontScroll,
      );
      expect(find.text('Arabika Gayo Wine 250g'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Orders fulfillment resi & Store Settings save cleanly at 360x780',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_FakeBizAuthController.new),
            sellerStoreControllerProvider.overrideWith(_SeededSellerNotifier.new),
          ],
          child: const MaterialApp(home: SellerStoreHubScreen(previewOnly: true)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kobar Seeded Roastery'), findsOneWidget);

      // Orders Screen -> Input Resi & Kirim
      await tester.tap(find.byKey(const Key('seller_orders_history_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(SellerOrdersScreen), findsOneWidget);
      expect(find.textContaining('Budi Santoso'), findsOneWidget);

      await tester.tap(find.byKey(const Key('ship_order_ord-1')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('resi_input_field')),
        'JNE99887766',
      );
      await tester.tap(find.byKey(const Key('confirm_ship_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dikirim (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Resi: JNE99887766'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Store Settings -> toggle Vacation Mode -> Save
      await tester.tap(find.byKey(const Key('seller_open_settings_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(SellerStoreSettingsScreen), findsOneWidget);

      final vacSwitch = find.byKey(const Key('seller_vacation_switch'));
      await tester.ensureVisible(vacSwitch);
      await tester.pumpAndSettle();
      await tester.tap(vacSwitch);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('seller_save_settings_btn')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
