import 'package:coffee_hub_mobile/core/storage/user_scoped_storage.dart';
import 'package:coffee_hub_mobile/features/business_security/models/business_security_models.dart';
import 'package:coffee_hub_mobile/features/business_security/screens/business_security_settings_screen.dart';
import 'package:coffee_hub_mobile/features/business_security/services/business_security_service.dart';
import 'package:coffee_hub_mobile/features/business_security/widgets/security_auth_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    UserScopedStorage.resetForTesting();
    BusinessSecurityService.clearCache();
  });

  group('BusinessSecurityConfig validation & hashing', () {
    test('validates PIN, Password, and Pattern rules accurately', () {
      // PIN: 4-8 numeric digits
      expect(BusinessSecurityConfig.isValidSecret(SecurityAuthMethod.pin, '1234'), isTrue);
      expect(BusinessSecurityConfig.isValidSecret(SecurityAuthMethod.pin, '123456'), isTrue);
      expect(BusinessSecurityConfig.isValidSecret(SecurityAuthMethod.pin, '123'), isFalse);
      expect(BusinessSecurityConfig.isValidSecret(SecurityAuthMethod.pin, '12ab'), isFalse);

      // Password: >= 4 chars
      expect(BusinessSecurityConfig.isValidSecret(SecurityAuthMethod.password, 'kopi2026'), isTrue);
      expect(BusinessSecurityConfig.isValidSecret(SecurityAuthMethod.password, 'abc'), isFalse);

      // Pattern: >= 4 unique nodes in 0..8
      expect(BusinessSecurityConfig.isValidSecret(SecurityAuthMethod.pattern, '0-1-2-5'), isTrue);
      expect(BusinessSecurityConfig.isValidSecret(SecurityAuthMethod.pattern, '0-1-2'), isFalse);
      expect(BusinessSecurityConfig.isValidSecret(SecurityAuthMethod.pattern, '0-1-1-2'), isFalse);
      expect(BusinessSecurityConfig.isValidSecret(SecurityAuthMethod.pattern, '0-1-2-9'), isFalse);
    });

    test('sets, verifies, locks out after 5 wrong attempts, and recovers with backup code', () async {
      final setup = await BusinessSecurityService.setCredential(
        method: SecurityAuthMethod.pin,
        secret: '2580',
      );

      expect(setup.config.isActive, isTrue);
      expect(setup.config.method, SecurityAuthMethod.pin);
      expect(setup.config.pinLength, 4);
      expect(setup.recoveryCode.length, 6);
      expect(setup.config.credentialHash.contains('2580'), isFalse);

      // Correct verification
      final ok = await BusinessSecurityService.verifySecret('2580');
      expect(ok.verified, isTrue);
      expect(ok.updatedConfig.failedAttempts, 0);

      // Wrong verifications until lockout (5 attempts)
      for (var i = 1; i <= 4; i++) {
        final bad = await BusinessSecurityService.verifySecret('9999');
        expect(bad.verified, isFalse);
        expect(bad.updatedConfig.failedAttempts, i);
        expect(bad.updatedConfig.isLockedOut, isFalse);
      }

      final fifth = await BusinessSecurityService.verifySecret('9999');
      expect(fifth.verified, isFalse);
      expect(fifth.updatedConfig.isLockedOut, isTrue);

      // Even correct PIN is rejected while locked out
      final duringLock = await BusinessSecurityService.verifySecret('2580');
      expect(duringLock.verified, isFalse);

      // Offline backup recovery code unlocks/resets lock cleanly
      final rec = await BusinessSecurityService.recoverAndResetWithCodeOrPassword(
        input: setup.recoveryCode.toLowerCase(),
      );
      expect(rec.recovered, isTrue);
      final reloaded = await BusinessSecurityService.loadConfig(forceRefresh: true);
      expect(reloaded.isActive, isFalse);
      expect(reloaded.isLockedOut, isFalse);
    });

    test('supports Pattern & Password credentials with granular scope customization', () async {
      await BusinessSecurityService.setCredential(
        method: SecurityAuthMethod.pattern,
        secret: '0-3-6-7-8',
      );
      final afterToggle = await BusinessSecurityService.updateScopePreferences(
        requireOnDeleteData: false,
        requireOnEnterBusiness: true,
        requireOnExitToPersonal: true,
        requireOnFinanceAccess: true,
      );

      expect(afterToggle.isScopeProtected(SecurityScope.enterBusinessMode), isTrue);
      expect(afterToggle.isScopeProtected(SecurityScope.exitToPersonalMode), isTrue);
      expect(afterToggle.isScopeProtected(SecurityScope.financeAccess), isTrue);
      expect(afterToggle.isScopeProtected(SecurityScope.deleteData), isFalse);
      expect(afterToggle.activeProtectedScopeCount, 3);

      final verifyPattern = await BusinessSecurityService.verifySecret('0-3-6-7-8');
      expect(verifyPattern.verified, isTrue);
    });
  });

  group('SecurityAuthModal & BusinessSecuritySettingsScreen widgets', () {
    testWidgets('SecurityAuthModal verifies password and resolves true', (tester) async {
      final setup = await BusinessSecurityService.setCredential(
        method: SecurityAuthMethod.password,
        secret: 'kopi1234',
      );

      bool? authOutcome;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  authOutcome = await SecurityAuthModal.show(
                    context,
                    config: setup.config,
                    scope: SecurityScope.exitToPersonalMode,
                  );
                },
                child: const Text('Open Auth'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Auth'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('security_auth_password_field')),
        'salah',
      );
      await tester.tap(find.byKey(const Key('security_auth_submit_btn')));
      await tester.pumpAndSettle();
      expect(authOutcome, isNull);
      expect(find.textContaining('tidak cocok'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('security_auth_password_field')),
        'kopi1234',
      );
      await tester.tap(find.byKey(const Key('security_auth_submit_btn')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(authOutcome, isTrue);
    });

    testWidgets('BusinessSecuritySettingsScreen renders all 3 methods and 4 protection scopes', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: BusinessSecuritySettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('security_method_pin')), findsOneWidget);
      expect(find.byKey(const Key('security_method_password')), findsOneWidget);
      expect(find.byKey(const Key('security_method_pattern')), findsOneWidget);

      expect(find.byKey(const Key('security_scope_enter_business')), findsOneWidget);
      expect(find.byKey(const Key('security_scope_exit_personal')), findsOneWidget);
      expect(find.byKey(const Key('security_scope_finance')), findsOneWidget);
      expect(find.byKey(const Key('security_scope_delete_data')), findsOneWidget);
    });
  });
}
