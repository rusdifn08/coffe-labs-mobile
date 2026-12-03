import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/user_scoped_storage.dart';
import '../../../services/auth_service.dart';
import '../models/business_security_models.dart';
import '../widgets/security_auth_modal.dart';

/// Layanan keamanan terpusat untuk proteksi Business Mode, Personal Switch,
/// Halaman Keuangan, dan aksi Hapus Data / Tutup Shift.
///
/// Kredensial (PIN, Password, maupun Pola) tidak pernah disimpan sebagai plaintext;
/// hanya hash SHA-256 + salt kriptografis per-akun yang disimpan secara terisolasi.
class BusinessSecurityService {
  BusinessSecurityService._();

  static const String _prefsBaseKey = 'coffee_labs_business_security_v1';
  static const int maxFailedAttemptsBeforeLock = 5;
  static const Duration lockoutDuration = Duration(seconds: 30);

  /// Notifier perubahan konfigurasi agar UI (Setting Personal, Business Plan,
  /// Pengaturan Bisnis, & Home) langsung merefresh status proteksi secara real-time.
  static final ValueNotifier<int> changeNotifier = ValueNotifier<int>(0);

  static String? _cachedScopeKey;
  static BusinessSecurityConfig? _memoryCache;

  /// Menghapus cache memori saat pergantian akun / unit test.
  static void clearCache() {
    _cachedScopeKey = null;
    _memoryCache = null;
  }

  static Future<String> _resolveScopedKey() async {
    final user = await AuthService.getCurrentUser();
    final uid = (user != null && user.id.trim().isNotEmpty)
        ? user.id
        : (user?.username.trim().isNotEmpty == true
            ? 'usr_${user!.username.trim()}'
            : null);
    return UserScopedStorage.scopedKeyAsync(_prefsBaseKey, userId: uid);
  }

  static String _generateSalt([int bytesLength = 16]) {
    final rng = Random.secure();
    final bytes = List<int>.generate(bytesLength, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static String _generateBackupRecoveryCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random.secure();
    return List<String>.generate(
      6,
      (_) => alphabet[rng.nextInt(alphabet.length)],
    ).join();
  }

  static String hashSecret({
    required String salt,
    required String rawSecret,
    bool uppercase = false,
  }) {
    final normalized =
        uppercase ? rawSecret.trim().toUpperCase() : rawSecret.trim();
    final bytes = utf8.encode('$salt:$normalized');
    return sha256.convert(bytes).toString();
  }

  /// Memuat konfigurasi keamanan milik akun aktif saat ini.
  static Future<BusinessSecurityConfig> loadConfig({
    bool forceRefresh = false,
  }) async {
    final scopeKey = await _resolveScopedKey();
    if (!forceRefresh && _cachedScopeKey == scopeKey && _memoryCache != null) {
      return _memoryCache!;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(scopeKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = json.decode(raw);
        if (decoded is Map<String, dynamic>) {
          final parsed = BusinessSecurityConfig.fromJson(decoded);
          _cachedScopeKey = scopeKey;
          _memoryCache = parsed;
          return parsed;
        }
      }
    } catch (_) {}
    const fallback = BusinessSecurityConfig();
    _cachedScopeKey = scopeKey;
    _memoryCache = fallback;
    return fallback;
  }

  /// Mengambil config cache secara sinkron bila sudah pernah dimuat.
  static BusinessSecurityConfig? get cachedConfigSync => _memoryCache;

  static Future<void> saveConfig(BusinessSecurityConfig config) async {
    final scopeKey = await _resolveScopedKey();
    final updated = config.copyWith(updatedAt: DateTime.now());
    _cachedScopeKey = scopeKey;
    _memoryCache = updated;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(scopeKey, json.encode(updated.toJson()));
    } catch (_) {}
    UserScopedStorage.notifyDataMutated();
    changeNotifier.value++;
  }

  /// Menetapkan atau mengubah kredensial keamanan (PIN / Password / Pola)
  /// dan mengembalikan `({config, recoveryCode})` agar user dapat mencatat kode cadangan offline.
  static Future<({BusinessSecurityConfig config, String recoveryCode})>
      setCredential({
    required SecurityAuthMethod method,
    required String secret,
    BusinessSecurityConfig? baseConfig,
    bool activateImmediately = true,
  }) async {
    final normalizedSecret = secret.trim();
    if (!BusinessSecurityConfig.isValidSecret(method, normalizedSecret)) {
      throw ArgumentError('Format kredensial tidak memenuhi syarat minimum.');
    }

    final current = baseConfig ?? await loadConfig();
    final salt = _generateSalt();
    final recoveryCode = _generateBackupRecoveryCode();
    final credentialHash = hashSecret(salt: salt, rawSecret: normalizedSecret);
    final recoveryHash = hashSecret(
      salt: salt,
      rawSecret: recoveryCode,
      uppercase: true,
    );

    final nextPinLength = method == SecurityAuthMethod.pin
        ? normalizedSecret.length.clamp(4, 8)
        : current.pinLength;

    final nextConfig = current.copyWith(
      enabled: activateImmediately ? true : current.enabled,
      method: method,
      credentialHash: credentialHash,
      salt: salt,
      recoveryHash: recoveryHash,
      pinLength: nextPinLength,
      failedAttempts: 0,
      clearLockout: true,
    );

    await saveConfig(nextConfig);
    return (config: nextConfig, recoveryCode: recoveryCode);
  }

  /// Memperbarui salah satu atau seluruh toggle cakupan keamanan tanpa menghapus kredensial.
  static Future<BusinessSecurityConfig> updateScopePreferences({
    bool? enabled,
    bool? requireOnEnterBusiness,
    bool? requireOnExitToPersonal,
    bool? requireOnFinanceAccess,
    bool? requireOnDeleteData,
  }) async {
    final current = await loadConfig();
    final next = current.copyWith(
      enabled: enabled,
      requireOnEnterBusiness: requireOnEnterBusiness,
      requireOnExitToPersonal: requireOnExitToPersonal,
      requireOnFinanceAccess: requireOnFinanceAccess,
      requireOnDeleteData: requireOnDeleteData,
    );
    await saveConfig(next);
    return next;
  }

  /// Verifikasi input PIN / Password / Pola terhadap hash tersimpan.
  static Future<({bool verified, BusinessSecurityConfig updatedConfig})>
      verifySecret(String rawSecret) async {
    final current = await loadConfig(forceRefresh: true);
    if (!current.hasCredential) {
      return (verified: true, updatedConfig: current);
    }
    if (current.isLockedOut) {
      return (verified: false, updatedConfig: current);
    }

    final expected = hashSecret(salt: current.salt, rawSecret: rawSecret);
    if (expected == current.credentialHash) {
      final reset = current.copyWith(
        failedAttempts: 0,
        clearLockout: true,
      );
      await saveConfig(reset);
      return (verified: true, updatedConfig: reset);
    }

    final nextFailures = current.failedAttempts + 1;
    final shouldLock = nextFailures >= maxFailedAttemptsBeforeLock;
    final penalized = current.copyWith(
      failedAttempts: shouldLock ? 0 : nextFailures,
      lockedUntil:
          shouldLock ? DateTime.now().add(lockoutDuration) : null,
      clearLockout: !shouldLock,
    );
    await saveConfig(penalized);
    return (verified: false, updatedConfig: penalized);
  }

  /// Reset/matikan keamanan memakai Kode Cadangan Offline atau Password Akun Coffee Labs.
  static Future<({bool recovered, String message})> recoverAndResetWithCodeOrPassword({
    required String input,
  }) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return (
        recovered: false,
        message: 'Masukkan Kode Pemulihan atau Password Akun Coffee Labs.',
      );
    }

    final current = await loadConfig(forceRefresh: true);

    // 1. Cek kecocokan terhadap Kode Pemulihan Offline (6 karakter)
    if (current.recoveryHash.isNotEmpty && current.salt.isNotEmpty) {
      final candidateRecoveryHash = hashSecret(
        salt: current.salt,
        rawSecret: trimmed,
        uppercase: true,
      );
      if (candidateRecoveryHash == current.recoveryHash) {
        final cleared = current.copyWith(
          enabled: false,
          failedAttempts: 0,
          clearLockout: true,
        );
        await saveConfig(cleared);
        return (
          recovered: true,
          message:
              'Kode Pemulihan cocok! Kunci sementara dinonaktifkan agar Anda dapat membuat kredensial baru.',
        );
      }
    }

    // 2. Cek kecocokan terhadap Password Akun Coffee Labs yang sedang login
    final user = await AuthService.getCurrentUser();
    if (user != null && user.username.trim().isNotEmpty) {
      final loginCheck = await AuthService.login(
        username: user.username,
        password: trimmed,
        notify: false,
      );
      if (loginCheck.success) {
        final cleared = current.copyWith(
          enabled: false,
          failedAttempts: 0,
          clearLockout: true,
        );
        await saveConfig(cleared);
        return (
          recovered: true,
          message:
              'Password akun terverifikasi! Kunci sementara dinonaktifkan.',
        );
      }
    }

    return (
      recovered: false,
      message:
          'Kode Pemulihan atau Password Akun tidak cocok. Pastikan Anda mengetik dengan benar.',
    );
  }

  /// Menghapus seluruh kredensial & mereset ke konfigurasi default nonaktif.
  static Future<void> clearAllSecurity() async {
    await saveConfig(const BusinessSecurityConfig());
  }

  /// Gerbang utama verifikasi keamanan di seluruh aplikasi.
  ///
  /// Mengembalikan `true` bila fitur keamanan untuk `scope` tidak aktif ATAU
  /// user berhasil memverifikasi PIN / Password / Pola. Mengembalikan `false`
  /// bila dialog ditutup atau dibatalkan.
  static Future<bool> guardScope(
    BuildContext context, {
    required SecurityScope scope,
    String? actionLabel,
    String? detailText,
    bool forcePromptIfConfigured = false,
  }) async {
    final config = await loadConfig();
    if (!config.hasCredential) return true;

    final needsPrompt = forcePromptIfConfigured
        ? config.hasCredential
        : config.isScopeProtected(scope);

    if (!needsPrompt) return true;
    if (!context.mounted) return false;

    return SecurityAuthModal.show(
      context,
      config: config,
      scope: scope,
      customTitle: actionLabel,
      customSubtitle: detailText,
    );
  }
}
