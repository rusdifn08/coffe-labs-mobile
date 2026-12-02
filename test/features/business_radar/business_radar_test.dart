import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:coffee_hub_mobile/features/auth/controllers/auth_controller.dart';
import 'package:coffee_hub_mobile/features/beans_radar/data/beans_radar_repository.dart';
import 'package:coffee_hub_mobile/features/beans_radar/models/beans_radar_models.dart';
import 'package:coffee_hub_mobile/features/beans_radar/presentation/widgets/coffee_place_detail_sheet.dart';
import 'package:coffee_hub_mobile/features/beans_radar/presentation/widgets/coffee_radar_place_card.dart';
import 'package:coffee_hub_mobile/features/business_radar/presentation/controllers/business_radar_controller.dart';
import 'package:coffee_hub_mobile/features/business_radar/presentation/screens/business_radar_manager_screen.dart';
import 'package:coffee_hub_mobile/features/business_radar/presentation/widgets/business_radar_preview_sheet.dart';
import 'package:coffee_hub_mobile/features/plan_hub/presentation/screens/business_plan_hub_screen.dart';
import 'package:coffee_hub_mobile/features/seller_store/data/services/adaptive_photo_compressor_service.dart';
import 'package:coffee_hub_mobile/features/seller_store/domain/seller_store_models.dart';
import 'package:coffee_hub_mobile/services/auth_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBizAuthController extends AuthController {
  @override
  Future<AuthUser?> build() async => const AuthUser(
        id: 'biz-radar-owner-1',
        username: 'senja_roastery',
        email: 'owner@kopisenja.id',
        fullName: 'Raka Senja',
        role: 'user',
        status: 'active',
        tier: 'Business',
        avatarUrl: '',
      );
}

class _FakeDetailRepo extends BeansRadarRepository {
  final RadarPlaceCard card;
  _FakeDetailRepo(this.card) : super(api: null);

  @override
  Future<RadarPlaceDetail?> fetchPlaceDetail(
    String placeId, {
    required double originLat,
    required double originLng,
  }) async {
    return RadarPlaceDetail(
      card: card,
      timezone: 'Asia/Jakarta',
      is24Hours: false,
      openingHours: const {
        'mon': [
          ['08:00', '22:00'],
        ],
      },
      whatsappNumber: '6281234567890',
      instagramHandle: 'kopisenja.bdg',
      isFavorite: false,
      descriptionAbout:
          'Slow bar dan mikro-roastery dengan biji pilihan petani Jawa Barat.',
      galleryPhotos: const [
        {'url': '', 'caption': 'Bar V60 Slow Brew'},
        {'url': '', 'caption': 'Area Duduk Taman'},
      ],
      linkedRoasteryLineups: const [],
    );
  }
}

Uint8List _buildSyntheticPhotoBmp(int width, int height) {
  final image = img.Image(width: width, height: height, numChannels: 3);
  for (var y = 0; y < height; y++) {
    final ty = y / height;
    for (var x = 0; x < width; x++) {
      final tx = x / width;
      final wave = (math.sin(tx * 16) * math.cos(ty * 12) + 1) * 0.5;
      final r = (88 + tx * 95 + wave * 34).round().clamp(0, 255);
      final g = (62 + ty * 82 + wave * 26).round().clamp(0, 255);
      final b = (36 + (1 - tx) * 42 + wave * 20).round().clamp(0, 255);
      image.setPixelRgb(x, y, r, g, b);
    }
  }
  return Uint8List.fromList(img.encodeBmp(image));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Business Radar WebP Photo Budget', () {
    test('radarPhoto compresses >2MB photo into <=85KB WebP + BlurHash',
        () async {
      final rawBmp = _buildSyntheticPhotoBmp(1100, 840);
      expect(rawBmp.length, greaterThan(2 * 1024 * 1024));

      final res = await AdaptivePhotoCompressorService.compressBytes(
        rawBmp,
        SellerAssetBudget.radarPhoto,
      );

      expect(res.webpBytes.length, greaterThan(12));
      expect(ascii.decode(res.webpBytes.sublist(0, 4)), 'RIFF');
      expect(ascii.decode(res.webpBytes.sublist(8, 12)), 'WEBP');
      expect(res.compressedSizeBytes, lessThanOrEqualTo(85 * 1024));
      expect(res.width, lessThanOrEqualTo(960));
      expect(res.height, lessThanOrEqualTo(720));
      expect(res.blurHash.length, greaterThanOrEqualTo(6));
    });
  });

  group('Business Radar Priority Manager Flow (360x780)', () {
    testWidgets(
        'Business Hub -> Pengaturan Radar -> Configure Boost & Preview -> Save',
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

      Future<void> scrollUntilVisibleOn(Finder target, Type screenType) async {
        final scrollable = find
            .descendant(
              of: find.byType(screenType),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(target, 220, scrollable: scrollable);
        await tester.pumpAndSettle();
      }

      final radarCard = find.byKey(const Key('biz_card_radar_priority'));
      await scrollUntilVisibleOn(radarCard, BusinessPlanHubScreen);
      expect(find.text('Pengaturan Radar'), findsOneWidget);
      expect(find.text('PRIORITAS'), findsOneWidget);

      await tester.tap(radarCard);
      await tester.pumpAndSettle();

      expect(find.byType(BusinessRadarManagerScreen), findsOneWidget);

      // Verify radius slider 5..10 km & radar switches work cleanly
      final cafeSwitch = find.byKey(const Key('radar_cafe_switch'));
      final beansSwitch = find.byKey(const Key('radar_beans_switch'));
      expect(cafeSwitch, findsOneWidget);
      expect(beansSwitch, findsOneWidget);
      await tester.tap(beansSwitch);
      await tester.pumpAndSettle();

      final sliderFinder = find.byKey(const Key('radar_radius_slider'));
      final Slider sliderWidget = tester.widget(sliderFinder);
      expect(sliderWidget.min, 5.0);
      expect(sliderWidget.max, 10.0);
      await tester.drag(sliderFinder, const Offset(120, 0));
      await tester.pumpAndSettle();

      // Identity & Address
      await scrollUntilVisibleOn(
        find.byKey(const Key('radar_name_field')),
        BusinessRadarManagerScreen,
      );
      await tester.enterText(
        find.byKey(const Key('radar_name_field')),
        'Kopi Senja Dago',
      );
      await scrollUntilVisibleOn(
        find.byKey(const Key('radar_address_field')),
        BusinessRadarManagerScreen,
      );
      await tester.enterText(
        find.byKey(const Key('radar_address_field')),
        'Jl. Ir. H. Juanda No. 120',
      );
      await tester.enterText(
        find.byKey(const Key('radar_city_field')),
        'Bandung',
      );

      // Add featured menu via StatefulWidget dialog
      await scrollUntilVisibleOn(
        find.byKey(const Key('radar_add_menu_btn')),
        BusinessRadarManagerScreen,
      );
      await tester.tap(find.byKey(const Key('radar_add_menu_btn')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('radar_menu_name_field')),
        'V60 Malabar Wine',
      );
      await tester.enterText(
        find.byKey(const Key('radar_menu_price_field')),
        '42000',
      );
      await tester.tap(find.byKey(const Key('radar_menu_submit_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('V60 Malabar Wine'), findsOneWidget);

      // Highlight chip + Promo field
      await scrollUntilVisibleOn(
        find.text('Manual Brew V60'),
        BusinessRadarManagerScreen,
      );
      await tester.tap(find.text('Manual Brew V60'));
      await tester.pumpAndSettle();

      await scrollUntilVisibleOn(
        find.byKey(const Key('radar_promo_field')),
        BusinessRadarManagerScreen,
      );
      await tester.enterText(
        find.byKey(const Key('radar_promo_field')),
        'Diskon 15% App Coffee Labs',
      );
      await tester.pumpAndSettle();

      // Open Live Preview sheet with Emerald ✓ Rekomendasi card
      await tester.tap(find.byKey(const Key('radar_preview_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(BusinessRadarPreviewSheet), findsOneWidget);
      expect(find.text('✓ Rekomendasi'), findsOneWidget);
      expect(find.text('Kopi Senja Dago'), findsWidgets);
      expect(find.textContaining('Diskon 15% App Coffee Labs'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Close preview sheet
      Navigator.of(tester.element(find.byType(BusinessRadarPreviewSheet))).pop();
      await tester.pumpAndSettle();

      // Save & Activate
      await tester.tap(find.byKey(const Key('radar_save_activate_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Prioritas Radar aktif'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'CoffeeRadarPlaceCard & Priority JSON hydration render zero overflow at 360px',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final priorityCard = RadarPlaceCard.fromJson({
        'id': '11111111-1111-1111-1111-111111111111',
        'slug': 'kopi-senja-dago',
        'name': 'Kopi Senja Dago Slow Bar & Specialty Roastery',
        'kind': 'ROASTERY_AND_CAFE',
        'category': 'ROASTERY',
        'latitude': -6.8852,
        'longitude': 107.6138,
        'full_address': 'Jl. Ir. H. Juanda No. 120, Coblong, Bandung',
        'district_kecamatan': 'Coblong',
        'city_kabupaten': 'Bandung',
        'rating': 4.9,
        'reviews_count': 240,
        'distance_meters': 3400,
        'sells_roast_beans': true,
        'serves_cafe': true,
        'has_manual_brew_v60': true,
        'is_verified_partner': true,
        'is_business_priority': true,
        'priority_badge_label': 'Rekomendasi',
        'priority_boost_radius_km': 8.0,
        'custom_tagline': 'Single Origin Jawa Barat & Slow Bar Presisi',
        'app_visitor_promo_text':
            'Gratis Es Kopi Susu Gula Aren untuk pengguna Coffee Labs!',
        'highlights_tags': ['Manual Brew V60', 'In-House Roastery', 'WFC'],
        'featured_menus': [
          {'name': 'V60 Gesha Floral Aroma Special', 'price_idr': 68000},
          {'name': 'Iced Creamy Signature Latte', 'price_idr': 36000},
        ],
      });

      final organicCard = RadarPlaceCard.fromJson({
        'id': '22222222-2222-2222-2222-222222222222',
        'name': 'Warung Kopi Organik Terdekat',
        'kind': 'CAFE',
        'category': 'COFFEE_SHOP',
        'latitude': -6.9175,
        'longitude': 107.6191,
        'full_address': 'Jl. Braga No. 10, Bandung',
        'city_kabupaten': 'Bandung',
        'rating': 4.5,
        'reviews_count': 42,
        'distance_meters': 420,
        'is_business_priority': false,
      });

      expect(priorityCard.isBusinessPriority, isTrue);
      expect(priorityCard.priorityBoostRadiusKm, 8.0);
      expect(priorityCard.featuredMenus.length, 2);
      expect(organicCard.isBusinessPriority, isFalse);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                CoffeeRadarPlaceCard(
                  place: priorityCard,
                  isSelected: true,
                  onTapCard: () {},
                  onTapRoute: () {},
                ),
                const SizedBox(height: 10),
                CoffeeRadarPlaceCard(
                  place: organicCard,
                  isSelected: false,
                  onTapCard: () {},
                  onTapRoute: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('✓ Rekomendasi'), findsOneWidget);
      expect(find.text('V60 Gesha Floral Aroma Special'), findsOneWidget);
      expect(find.text('Warung Kopi Organik Terdekat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'CoffeePlaceDetailSheet renders priority promo, gallery, highlights & menus without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final priorityCard = RadarPlaceCard.fromJson({
        'id': '33333333-3333-3333-3333-333333333333',
        'name': 'Kopi Senja Dago',
        'kind': 'ROASTERY_AND_CAFE',
        'category': 'ROASTERY',
        'latitude': -6.8852,
        'longitude': 107.6138,
        'full_address': 'Jl. Ir. H. Juanda No. 120, Bandung',
        'city_kabupaten': 'Bandung',
        'rating': 4.9,
        'reviews_count': 120,
        'distance_meters': 1500,
        'is_business_priority': true,
        'priority_badge_label': 'Rekomendasi',
        'custom_tagline': 'Roastery & Slow Bar Bandung',
        'app_visitor_promo_text': 'Diskon 15% App Coffee Labs',
        'highlights_tags': ['Manual Brew V60', 'Wi-Fi Cepat'],
        'featured_menus': [
          {'name': 'V60 Malabar Wine', 'category': 'Manual Brew', 'price_idr': 42000},
        ],
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    CoffeePlaceDetailSheet.show(
                      context: ctx,
                      place: priorityCard,
                      repository: _FakeDetailRepo(priorityCard),
                      originLat: -6.9175,
                      originLng: 107.6191,
                    );
                  },
                  child: const Text('Buka Detail'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka Detail'));
      await tester.pumpAndSettle();

      expect(find.text('✓ Rekomendasi'), findsOneWidget);
      expect(find.text('Diskon 15% App Coffee Labs'), findsOneWidget);
      expect(find.text('Roastery & Slow Bar Bandung'), findsOneWidget);

      final sheetList = find.byType(ListView).last;
      await tester.scrollUntilVisible(
        find.text('Menu Unggulan'),
        180,
        scrollable: find.descendant(
          of: sheetList,
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentang Tempat Ini'), findsOneWidget);
      expect(find.text('Galeri Foto'), findsOneWidget);
      expect(find.text('Menu Unggulan'), findsOneWidget);
      expect(find.text('V60 Malabar Wine'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Session Refresh Token & Radar Error Formatting', () {
    test('AuthService.persistSessionMirrors stores refresh_token and logout clears it',
        () async {
      final prefs = await SharedPreferences.getInstance();
      const user = AuthUser(
        id: 'biz-1',
        username: 'rusdifn08',
        fullName: 'Admin Rusdi',
        role: 'admin',
        status: 'approved',
        tier: 'business',
        avatarUrl: '',
      );
      await AuthService.persistSessionMirrors(
        prefs,
        user: user,
        token: 'jwt-abc',
        refreshToken: 'rt-xyz-999',
      );
      expect(prefs.getString('coffeehub_auth_token_v1'), 'jwt-abc');
      expect(prefs.getString('coffeehub_auth_jwt_token'), 'jwt-abc');
      expect(prefs.getString('coffeehub_refresh_token_v1'), 'rt-xyz-999');

      await AuthService.logout();
      expect(prefs.getString('coffeehub_refresh_token_v1'), isNull);
      expect(prefs.getString('coffeehub_auth_token_v1'), isNull);
    });

    test('BusinessRadarNotifier formats HTTP 401 cleanly without raw DioException trace',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(businessRadarControllerProvider.notifier);
      final err401 = DioException(
        requestOptions: RequestOptions(path: '/api/v1/business-radar/my-listing'),
        response: Response(
          requestOptions: RequestOptions(path: '/api/v1/business-radar/my-listing'),
          statusCode: 401,
        ),
        type: DioExceptionType.badResponse,
      );

      final msg = ctrl.formatRadarErrorForTest(
        err401,
        fallback: 'Gagal menyimpan konfigurasi radar.',
      );
      expect(msg, contains('Sesi login Anda telah berakhir'));
      expect(msg, isNot(contains('DioException')));
      expect(msg, isNot(contains('validateStatus')));
    });
  });
}
