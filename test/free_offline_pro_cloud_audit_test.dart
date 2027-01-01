import 'dart:convert';
import 'dart:io';

import 'package:coffee_hub_mobile/core/assets/cloud_asset_manager.dart';
import 'package:coffee_hub_mobile/models/trial_access_policy.dart';
import 'package:coffee_hub_mobile/services/auth_service.dart';
import 'package:coffee_hub_mobile/services/seed_data.dart';
import 'package:coffee_hub_mobile/services/trial_service.dart';
import 'package:coffee_hub_mobile/services/user_cloud_sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final freeUser = AuthUser(
    id: 'user-free-001',
    username: 'free_brewer',
    fullName: 'Free Brewer',
    email: 'free@caffeelabs.local',
    role: 'user',
    status: 'active',
    tier: 'Trial',
    avatarUrl: '',
  );

  final proUser = AuthUser(
    id: 'user-pro-001',
    username: 'pro_brewer',
    fullName: 'Pro Brewer',
    email: 'pro@caffeelabs.local',
    role: 'user',
    status: 'active',
    tier: 'Pro',
    avatarUrl: '',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TrialService.resetPolicyMemoryCache();
    await TrialService.setLocalPolicy(TrialAccessPolicy.strictLimited, notify: false);
  });

  test('Barista portraits, covers, and brew method icons are bundled locally in APK', () {
    const samplePaths = [
      'assets/images/avatars/portraits/agnieszka_rojewska.jpg',
      'assets/images/avatars/covers/alan_adler.jpg',
      'assets/images/methods/aeropress.png',
    ];
    for (final path in samplePaths) {
      expect(
        CloudAssetManager.isCloudAsset(path),
        isFalse,
        reason: '$path must load from APK bundle, not CDN/cloud',
      );
      expect(
        File(path).existsSync(),
        isTrue,
        reason: 'Bundled asset missing on disk: $path',
      );
    }

    // Audio lounge tetap boleh di-offload ke CDN
    expect(CloudAssetManager.isCloudAsset('assets/audio/calm_music.m4a'), isTrue);
  });

  test('All built-in recipes are unlocked offline for Free and Trial users', () async {
    final recipes = SeedData.getDefaultRecipes();
    expect(recipes.length, greaterThan(100));

    for (final recipe in recipes) {
      expect(
        TrialService.isRecipeLockedSync(recipe, isTrial: true, user: freeUser),
        isFalse,
        reason: 'Built-in recipe ${recipe['id']} must be free offline',
      );
    }
    expect(await TrialService.isRecipeAccessible(999), isTrue);
  });

  test('Offline tools are free while backend/cloud/AI tools are locked to Pro', () {
    const offlineFreeSections = [
      'smart_brew',
      'dial_in',
      'grinder',
      'four_six',
      'tds',
      'water',
      'freshness',
      'smart_scale',
      'cupping',
      'brew_doctor',
      'game_brew',
      'journal',
      'favorites',
      'roastery',
    ];
    for (final section in offlineFreeSections) {
      expect(
        TrialService.isToolkitItemLocked(
          isTrial: true,
          sectionId: section,
          user: freeUser,
        ),
        isFalse,
        reason: 'Offline tool $section must stay unlocked for Free users',
      );
    }

    const proCloudSections = [
      'ai_scanner',
      'scanner',
      'voice_recipe',
      'social',
      'beans_radar',
      'cafe_radar',
      'marketplace',
      'live_brew',
      'ebook_drm',
      'lms_academy',
      'cloud_sync',
    ];
    for (final section in proCloudSections) {
      expect(
        TrialService.isToolkitItemLocked(
          isTrial: false,
          sectionId: section,
          user: freeUser,
        ),
        isTrue,
        reason: 'Cloud/DB/AI tool $section must be locked for Free logged-in users',
      );
      expect(
        TrialService.isToolkitItemLocked(
          isTrial: false,
          sectionId: section,
          user: proUser,
        ),
        isFalse,
        reason: 'Cloud/DB/AI tool $section must unlock for Pro users',
      );
    }
  });

  test('Free user never triggers background cloud state sync', () async {
    SharedPreferences.setMockInitialValues({
      'coffeehub_auth_user_json': jsonEncode(freeUser.toJson()),
      'coffeehub_auth_token_v1': 'fake-free-token',
    });
    final synced = await UserCloudSyncService.syncCurrentUser(force: true);
    expect(synced, isFalse);
  });
}
