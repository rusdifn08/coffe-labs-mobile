import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:coffee_hub_mobile/core/entitlements/entitlement_matrix.dart';
import 'package:coffee_hub_mobile/features/auth/controllers/auth_controller.dart';
import 'package:coffee_hub_mobile/features/creator_recipes/presentation/screens/pro_recipe_creator_studio_screen.dart';
import 'package:coffee_hub_mobile/features/plan_hub/presentation/screens/pro_plan_hub_screen.dart';
import 'package:coffee_hub_mobile/features/pro_studio/domain/pro_studio_models.dart';
import 'package:coffee_hub_mobile/features/pro_studio/presentation/screens/pro_barista_lab_settings_screen.dart';
import 'package:coffee_hub_mobile/features/pro_studio/presentation/screens/pro_profile_identity_studio_screen.dart';
import 'package:coffee_hub_mobile/features/pro_studio/presentation/widgets/social_identity_avatar_and_badge.dart';
import 'package:coffee_hub_mobile/features/seller_store/data/services/adaptive_photo_compressor_service.dart';
import 'package:coffee_hub_mobile/features/seller_store/domain/seller_store_models.dart';
import 'package:coffee_hub_mobile/features/social/widgets/social_post_card.dart';
import 'package:coffee_hub_mobile/models/social_coffee.dart';
import 'package:coffee_hub_mobile/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

class _FakeProAuthController extends AuthController {
  @override
  Future<AuthUser?> build() async => const AuthUser(
        id: 'pro-user-1',
        username: 'rusdifn08',
        email: 'pro@coffeelabs.id',
        fullName: 'Barista Pro',
        role: 'user',
        status: 'active',
        tier: 'Pro',
        avatarUrl: '',
      );
}

class _FakeBizAuthController extends AuthController {
  @override
  Future<AuthUser?> build() async => const AuthUser(
        id: 'biz-user-1',
        username: 'berton01',
        email: 'biz@coffeelabs.id',
        fullName: 'Roastery Senja',
        role: 'user',
        status: 'active',
        tier: 'Business',
        avatarUrl: '',
      );
}

Uint8List _buildSyntheticBmp(int width, int height) {
  final image = img.Image(width: width, height: height, numChannels: 3);
  for (var y = 0; y < height; y++) {
    final ty = y / height;
    for (var x = 0; x < width; x++) {
      final tx = x / width;
      final wave = (math.sin(tx * 15) * math.cos(ty * 12) + 1) * 0.5;
      final r = (80 + tx * 90 + wave * 35).round().clamp(0, 255);
      final g = (55 + ty * 75 + wave * 30).round().clamp(0, 255);
      final b = (30 + (1 - tx) * 45 + wave * 20).round().clamp(0, 255);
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

  group('Entitlement Matrix, Grinder Click Math & WebP Budgets', () {
    test('Capability inheritance (Trial < Pro < Business) & graceful expiry', () {
      final now = DateTime.utc(2026, 11, 30, 12);
      final activeExp = now.add(const Duration(days: 30));
      final expired = now.subtract(const Duration(hours: 1));

      final pro = EntitlementMatrix.parseTier(
        rawTier: 'Pro',
        subscriptionExpiresAt: activeExp,
        now: now,
      );
      final biz = EntitlementMatrix.parseTier(
        rawTier: 'Business',
        subscriptionExpiresAt: activeExp,
        now: now,
      );
      final masked = EntitlementMatrix.parseTier(
        rawTier: 'Pro',
        subscriptionExpiresAt: expired,
        now: now,
      );

      expect(pro, AccountTier.pro);
      expect(EntitlementMatrix.hasCapability(pro, AppCapability.customSocialIdentity), isTrue);
      expect(EntitlementMatrix.hasCapability(pro, AppCapability.publishWorldRecipe), isTrue);
      expect(EntitlementMatrix.hasCapability(pro, AppCapability.proBaristaLabSettings), isTrue);
      expect(EntitlementMatrix.hasCapability(pro, AppCapability.posKiosk), isFalse);
      expect(EntitlementMatrix.hasCapability(pro, AppCapability.sellerStore), isFalse);

      expect(biz, AccountTier.business);
      expect(EntitlementMatrix.hasCapability(biz, AppCapability.customSocialIdentity), isTrue);
      expect(EntitlementMatrix.hasCapability(biz, AppCapability.publishWorldRecipe), isTrue);
      expect(EntitlementMatrix.hasCapability(biz, AppCapability.proBaristaLabSettings), isTrue);
      expect(EntitlementMatrix.hasCapability(biz, AppCapability.posKiosk), isTrue);

      expect(masked, AccountTier.trial);
    });

    test('ProLabMath converts 660um -> 22 Clicks C40 & scales 20g->15g finer', () {
      final c40Std = kBundledGrinderCatalog
          .firstWhere((g) => g.grinderCode == 'COMANDANTE_C40_STD');
      final c40Red = kBundledGrinderCatalog
          .firstWhere((g) => g.grinderCode == 'COMANDANTE_C40_REDCLIX');

      final resStd = ProLabMath.translateMicrons(targetMicrons: 660, grinder: c40Std);
      final resRed = ProLabMath.translateMicrons(targetMicrons: 660, grinder: c40Red);
      expect(resStd.settingValue, 22.0);
      expect(resStd.formattedPill, contains('22 Clicks'));
      expect(resRed.settingValue, 44.0);
      expect(resRed.formattedPill, contains('44 Clicks'));

      final scaled = ProLabMath.scaleRecipeWithDarcy(
        origDoseG: 20.0,
        origWaterMl: 300.0,
        origTempC: 93,
        origGrindMicrons: 660,
        origDurationSec: 180,
        settings: const ProBaristaLabSettings(preferredCoffeeDoseG: 15.0),
        grinder: c40Std,
      );
      expect(scaled.scaledWaterMl, 225.0);
      expect(scaled.scaledGrindMicrons, lessThan(660));
      expect(scaled.scaledDurationSec, lessThan(180));
    });

    test('proAvatar <=40KB & proBanner <=75KB compress cleanly to WebP + BlurHash',
        () async {
      final bmp = _buildSyntheticBmp(1080, 920);
      expect(bmp.length, greaterThan(2 * 1024 * 1024));

      final avatar = await AdaptivePhotoCompressorService.compressBytes(
        bmp,
        SellerAssetBudget.proAvatar,
      );
      expect(ascii.decode(avatar.webpBytes.sublist(0, 4)), 'RIFF');
      expect(ascii.decode(avatar.webpBytes.sublist(8, 12)), 'WEBP');
      expect(avatar.compressedSizeBytes, lessThanOrEqualTo(40 * 1024));
      expect(avatar.blurHash.length, greaterThanOrEqualTo(6));

      final banner = await AdaptivePhotoCompressorService.compressBytes(
        bmp,
        SellerAssetBudget.proBanner,
      );
      expect(ascii.decode(banner.webpBytes.sublist(0, 4)), 'RIFF');
      expect(ascii.decode(banner.webpBytes.sublist(8, 12)), 'WEBP');
      expect(banner.compressedSizeBytes, lessThanOrEqualTo(75 * 1024));
      expect(banner.blurHash.length, greaterThanOrEqualTo(6));
    });
  });

  group('Pro Plan Ecosystem Hub & Studios UI Tests (360x780)', () {
    testWidgets(
        'ProPlanHubScreen replaces calibration duplicates with 3 Pro studios & Business inherits Pro',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_FakeBizAuthController.new),
          ],
          child: const MaterialApp(home: ProPlanHubScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('BUSINESS INHERITED'), findsOneWidget);
      expect(find.text('Studio Identitas & Profil Sosial'), findsOneWidget);
      expect(find.text('Kreator World Recipes'), findsOneWidget);
      expect(find.text('Pro Barista Lab Settings'), findsOneWidget);

      // Ensure wrong calibration cards were completely removed from Pro Plan Hub
      expect(find.text('Smart Brew AI'), findsNothing);
      expect(find.text('Matriks Grinder'), findsNothing);
      expect(find.text('Kalkulator 4:6 Kasuya'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Pro Hub -> Identity Studio, World Recipes Publisher & Barista Lab work with zero overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_FakeProAuthController.new),
          ],
          child: const MaterialApp(home: ProPlanHubScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Studio Identitas & Profil Sosial
      await tester.tap(find.byKey(const Key('pro_card_identity_studio')));
      await tester.pumpAndSettle();
      expect(find.byType(ProProfileIdentityStudioScreen), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('pro_custom_title_field')),
        'Hanya Tukang Kopi',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Hanya Tukang Kopi'), findsWidgets);

      await tester.tap(find.byKey(const Key('pro_save_identity_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Identitas'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // 2. Kreator World Recipes
      await tester.tap(find.byKey(const Key('pro_card_world_recipes')));
      await tester.pumpAndSettle();
      expect(find.byType(ProRecipeCreatorStudioScreen), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('creator_recipe_title_field')),
        'V60 Malabar Bright 2026',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('creator_publish_btn')));
      await tester.pumpAndSettle();
      expect(find.text('V60 Malabar Bright 2026'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // 3. Pro Barista Lab Settings
      await tester.tap(find.byKey(const Key('pro_card_barista_lab')));
      await tester.pumpAndSettle();
      expect(find.byType(ProBaristaLabSettingsScreen), findsOneWidget);
      expect(find.textContaining('22 Clicks'), findsWidgets);

      await tester.tap(find.byKey(const Key('grinder_chip_COMANDANTE_C40_REDCLIX')));
      await tester.pumpAndSettle();
      expect(find.textContaining('44 Clicks'), findsWidgets);

      await tester.tap(find.byKey(const Key('pro_save_lab_btn')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        '3-tier Social Coffee differentiation renders Trial vs Pro Sapphire vs Business Gold cleanly at 360px',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final now = DateTime.now();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                SocialPostCard(
                  post: SocialPost(
                    id: 'p-trial',
                    authorName: 'Brewer Trial',
                    authorAvatar: '',
                    authorRole: 'Barista',
                    authorTier: 'Trial',
                    content: 'Baru belajar seduh V60 hari ini.',
                    likesCount: 2,
                    commentsCount: 0,
                    copiesCount: 0,
                    tags: const ['V60'],
                    isLikedByMe: false,
                    createdAt: now,
                  ),
                  onLike: () {},
                  onComment: () {},
                ),
                SocialPostCard(
                  post: SocialPost(
                    id: 'p-pro',
                    authorName: 'Raka Pro',
                    authorAvatar: '',
                    authorRole: 'user',
                    authorTier: 'Pro',
                    customBaristaTitle: 'Barista Profesional',
                    content: 'Kalibrasi Red Clix 44 klik mantap.',
                    likesCount: 18,
                    commentsCount: 2,
                    copiesCount: 0,
                    tags: const ['Kalibrasi'],
                    isLikedByMe: false,
                    createdAt: now,
                  ),
                  onLike: () {},
                  onComment: () {},
                ),
                SocialPostCard(
                  post: SocialPost(
                    id: 'p-biz',
                    authorName: 'Kopi Senja Official',
                    authorAvatar: '',
                    authorRole: 'user',
                    authorTier: 'Business',
                    customBaristaTitle: 'Head Roaster',
                    customTitleIcon: 'fire',
                    content: 'Resep resmi baru kami siap diseduh!',
                    likesCount: 64,
                    commentsCount: 5,
                    copiesCount: 4,
                    tags: const ['Roastery'],
                    isLikedByMe: false,
                    createdAt: now,
                  ),
                  onLike: () {},
                  onComment: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('avatar_frame_pro_ring')), findsOneWidget);
      expect(find.byKey(const ValueKey('verified_badge_pro_sapphire')), findsOneWidget);
      expect(find.byKey(const ValueKey('avatar_frame_business_squircle')), findsOneWidget);
      expect(find.byKey(const ValueKey('verified_badge_business_gold')), findsOneWidget);
      expect(find.textContaining('Barista Profesional'), findsOneWidget);
      expect(find.textContaining('Head Roaster'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
