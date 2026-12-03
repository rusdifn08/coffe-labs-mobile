import 'dart:convert';

import 'package:coffee_hub_mobile/core/storage/user_scoped_storage.dart';
import 'package:coffee_hub_mobile/features/business_pos/models/business_enterprise_models.dart';
import 'package:coffee_hub_mobile/features/business_pos/providers/business_enterprise_provider.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_dashboard_home_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_finance_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_settings_screen.dart';
import 'package:coffee_hub_mobile/features/business_pos/screens/business_social_coffee_screen.dart';
import 'package:coffee_hub_mobile/models/social_coffee.dart';
import 'package:coffee_hub_mobile/services/auth_service.dart';
import 'package:coffee_hub_mobile/services/social_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _seedBusinessUser({String username = 'rusdifn08'}) async {
  SharedPreferences.setMockInitialValues({
    'coffeehub_auth_user_json': jsonEncode({
      'id': 'biz_user_1',
      'username': username,
      'full_name': 'Fugol Coffee Owner',
      'role': 'user',
      'status': 'approved',
      'tier': 'business',
      'avatar_url': '',
    }),
    'coffeehub_social_feed_cache': jsonEncode([
      SocialPost(
        id: 'seed_post_1',
        userId: 'barista_1',
        authorName: 'Risa Putri',
        authorAvatar: 'assets/images/characters/avatar_1.png',
        authorRole: 'Barista',
        content: 'Testing seduh V60 pagi ini.',
        likesCount: 2,
        commentsCount: 0,
        copiesCount: 0,
        tags: const ['V60'],
        isLikedByMe: false,
        createdAt: DateTime.now(),
      ).toJson(),
    ]),
  });
  UserScopedStorage.resetForTesting();
  await UserScopedStorage.resolveActiveUserId();
  await AuthService.getCurrentUser();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    UserScopedStorage.resetForTesting();
  });

  group('Business Mode: Personal Switch, Finance Password & Omset Masking', () {
    testWidgets(
      'BusinessSettingsScreen displays Kembali ke Mode Personal & Password Keuangan cards',
      (tester) async {
        await _seedBusinessUser();
        var switchedToPersonal = false;

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: BusinessSettingsScreen(
                onSwitchToPersonal: () => switchedToPersonal = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final personalBtn = find.byKey(const Key('settings_switch_personal_btn'));
        final finPassBtn = find.byKey(const Key('settings_finance_password_card'));
        expect(personalBtn, findsOneWidget);
        expect(finPassBtn, findsOneWidget);

        await tester.ensureVisible(personalBtn);
        await tester.tap(personalBtn);
        await tester.pump();
        expect(switchedToPersonal, isTrue);
      },
    );

    testWidgets(
      'Home KPI values default masked as *** and unlock with owner password',
      (tester) async {
        await _seedBusinessUser();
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
        await tester.pumpAndSettle();

        // Awalnya KPI Omset Home tersensor Rp *** & *** Order
        expect(find.text('Rp ***'), findsAtLeastNWidgets(2));
        expect(find.text('*** Order'), findsOneWidget);
        expect(find.text('*** Cup'), findsOneWidget);

        // Pasang password & buka akses Home lewat tombol Kunci
        await tester.tap(find.byKey(const Key('biz_home_privacy_lock_btn')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('fin_setup_pwd_input')),
          'kopi1234',
        );
        await tester.enterText(
          find.byKey(const Key('fin_setup_confirm_input')),
          'kopi1234',
        );
        await tester.tap(find.byKey(const Key('fin_setup_save_btn')));
        await tester.pumpAndSettle();

        // Setelah dibuka dengan password, nominal asli tampil
        expect(find.text('Rp ***'), findsNothing);
        expect(find.textContaining('Order'), findsWidgets);

        // Kunci kembali menjadi ***
        await tester.tap(find.byKey(const Key('biz_home_privacy_lock_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Rp ***'), findsAtLeastNWidgets(2));
      },
    );

    testWidgets(
      'BusinessFinanceScreen blocks access with Password Gate when owner password is configured',
      (tester) async {
        await _seedBusinessUser();
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: BusinessFinanceScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Set owner finance password lalu kunci kembali
        await container
            .read(businessEnterpriseProvider.notifier)
            .setFinancePassword(password: 'owner888', hint: 'Kode kedai');
        container.read(businessEnterpriseProvider.notifier).lockFinanceVault();
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('finance_password_gate')), findsOneWidget);
        expect(find.byKey(const Key('finance_net_profit_text')), findsNothing);
        expect(find.text('Petunjuk: Kode kedai'), findsOneWidget);

        // Password salah ditolak
        await tester.enterText(
          find.byKey(const Key('finance_gate_password_input')),
          'salah',
        );
        await tester.tap(find.byKey(const Key('finance_gate_unlock_btn')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Password owner salah'), findsOneWidget);
        expect(find.byKey(const Key('finance_password_gate')), findsOneWidget);

        // Password benar membuka laporan keuangan lengkap
        await tester.enterText(
          find.byKey(const Key('finance_gate_password_input')),
          'owner888',
        );
        await tester.tap(find.byKey(const Key('finance_gate_unlock_btn')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('finance_password_gate')), findsNothing);
        expect(find.byKey(const Key('finance_net_profit_text')), findsOneWidget);

        // Kunci ulang lewat tombol gembok AppBar
        await tester.tap(find.byKey(const Key('finance_lock_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('finance_password_gate')), findsOneWidget);
      },
    );
  });

  group('Business Social Coffee & Verified Branding', () {
    testWidgets(
      'BusinessSocialCoffeeScreen customizes Verified badge, theme & publishes verified post card',
      (tester) async {
        await _seedBusinessUser(username: 'fugol_cafe');

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: BusinessSocialCoffeeScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Pindah ke tab Kustom Verified
        await tester.tap(find.byKey(const Key('biz_social_tab_customize')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('biz_social_tier_certified_roastery')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('biz_social_theme_emerald_official')));
        await tester.pump();

        await tester.ensureVisible(
          find.byKey(const Key('biz_social_tagline_input')),
        );
        await tester.enterText(
          find.byKey(const Key('biz_social_badge_label_input')),
          'Roastery Official Verified',
        );
        await tester.enterText(
          find.byKey(const Key('biz_social_tagline_input')),
          'Single Origin Micro-Lot Roaster',
        );
        await tester.pump();

        await tester.ensureVisible(
          find.byKey(const Key('biz_social_save_branding_btn')),
        );
        await tester.tap(find.byKey(const Key('biz_social_save_branding_btn')));
        await tester.pump();

        await tester.drag(find.byType(ListView).first, const Offset(0, -450));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('biz_social_live_preview_card')),
          findsOneWidget,
        );
        expect(find.text('Single Origin Micro-Lot Roaster'), findsWidgets);

        // Kembali ke Feed & terbitkan postingan
        await tester.tap(find.byKey(const Key('biz_social_tab_feed')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('biz_social_composer_input')),
          'Fresh roast Gayo Anaerobic baru turun dari drum pagi ini!',
        );
        await tester.ensureVisible(
          find.byKey(const Key('biz_social_publish_btn')),
        );
        await tester.tap(find.byKey(const Key('biz_social_publish_btn')));
        await tester.pumpAndSettle(const Duration(seconds: 2));

        // Scroll feed tab ke bawah melewati composer card untuk melihat postingan yang baru terbit
        await tester.drag(find.byType(ListView).first, const Offset(0, -400));
        await tester.pumpAndSettle();

        // Pastikan post terverifikasi dengan seal khusus tampil di feed & cache SocialService
        expect(
          find.byKey(const Key('social_business_verified_seal')),
          findsAtLeastNWidgets(1),
        );
        expect(
          find.textContaining('Fresh roast Gayo Anaerobic'),
          findsOneWidget,
        );

        final feed = await SocialService.getFeed(sort: 'latest');
        final bizPosts = feed.where((p) => p.businessMeta != null).toList();
        expect(bizPosts, isNotEmpty);
        expect(bizPosts.first.businessMeta!.isBusinessVerified, isTrue);
        expect(bizPosts.first.businessMeta!.postCardTheme, 'emerald_official');
        expect(
          bizPosts.first.businessMeta!.customBadgeLabel,
          'Roastery Official Verified',
        );
      },
    );

    test('BusinessSocialProfileConfig roundtrips to JSON inside BusinessEnterpriseSettings', () {
      const cfg = BusinessEnterpriseSettings(
        socialProfile: BusinessSocialProfileConfig(
          verifiedEnabled: true,
          verifiedBadgeTier: 'slow_bar_partner',
          customBadgeLabel: 'Slow Bar Juara',
          postCardTheme: 'espresso_signature',
          customTagline: 'Filter only',
          postCtaType: 'live_brew',
        ),
      );
      final parsed = BusinessEnterpriseSettings.fromJson(cfg.toJson());
      expect(parsed.socialProfile.verifiedEnabled, isTrue);
      expect(parsed.socialProfile.verifiedBadgeTier, 'slow_bar_partner');
      expect(parsed.socialProfile.customBadgeLabel, 'Slow Bar Juara');
      expect(parsed.socialProfile.postCardTheme, 'espresso_signature');
      expect(parsed.socialProfile.postCtaType, 'live_brew');
      expect(BusinessNavSlotOption.byTabIndex(14).label, 'Social');
    });
  });
}
