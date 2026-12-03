import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Metode autentikasi keamanan Business & Workspace Mode.
enum SecurityAuthMethod {
  pin,
  password,
  pattern;

  String get id => name;

  String get label {
    switch (this) {
      case SecurityAuthMethod.pin:
        return 'PIN Angka';
      case SecurityAuthMethod.password:
        return 'Password';
      case SecurityAuthMethod.pattern:
        return 'Pola 3×3';
    }
  }

  String get shortDescription {
    switch (this) {
      case SecurityAuthMethod.pin:
        return '4–8 digit angka cepat';
      case SecurityAuthMethod.password:
        return 'Kombinasi huruf & angka';
      case SecurityAuthMethod.pattern:
        return 'Geser pola 9 titik';
    }
  }

  IconData get icon {
    switch (this) {
      case SecurityAuthMethod.pin:
        return Icons.dialpad_rounded;
      case SecurityAuthMethod.password:
        return CupertinoIcons.keyboard;
      case SecurityAuthMethod.pattern:
        return Icons.pattern_rounded;
    }
  }

  static SecurityAuthMethod fromId(String? raw) {
    return SecurityAuthMethod.values.firstWhere(
      (m) => m.name == raw,
      orElse: () => SecurityAuthMethod.pin,
    );
  }
}

/// Ruang lingkup aksi yang dapat dilindungi oleh sistem keamanan Business & Personal.
enum SecurityScope {
  enterBusinessMode,
  exitToPersonalMode,
  financeAccess,
  deleteData,
  manageSecurity;

  String get defaultTitle {
    switch (this) {
      case SecurityScope.enterBusinessMode:
        return 'Masuk ke Mode Bisnis';
      case SecurityScope.exitToPersonalMode:
        return 'Kembali ke Mode Personal';
      case SecurityScope.financeAccess:
        return 'Keuangan & Laporan Kas';
      case SecurityScope.deleteData:
        return 'Konfirmasi Hapus Data';
      case SecurityScope.manageSecurity:
        return 'Pengaturan Keamanan';
    }
  }

  String get defaultSubtitle {
    switch (this) {
      case SecurityScope.enterBusinessMode:
        return 'Masukkan kredensial keamanan untuk membuka workspace operasional kedai.';
      case SecurityScope.exitToPersonalMode:
        return 'Verifikasi diperlukan agar hanya pemilik/penanggung jawab yang dapat keluar ke Mode Personal.';
      case SecurityScope.financeAccess:
        return 'Laporan Profit & Loss, Buku Kas, dan Analitik Jam Sibuk dilindungi kunci keamanan.';
      case SecurityScope.deleteData:
        return 'Masukkan kredensial keamanan sebelum menghapus data permanen atau mereset shift.';
      case SecurityScope.manageSecurity:
        return 'Verifikasi kredensial saat ini sebelum mengubah atau menonaktifkan keamanan.';
    }
  }

  IconData get icon {
    switch (this) {
      case SecurityScope.enterBusinessMode:
        return CupertinoIcons.building_2_fill;
      case SecurityScope.exitToPersonalMode:
        return CupertinoIcons.person_crop_circle_fill;
      case SecurityScope.financeAccess:
        return CupertinoIcons.chart_bar_alt_fill;
      case SecurityScope.deleteData:
        return CupertinoIcons.trash_fill;
      case SecurityScope.manageSecurity:
        return CupertinoIcons.lock_shield_fill;
    }
  }
}

/// Konfigurasi keamanan lengkap untuk Business Mode, Business Plan, Keuangan, dan Hapus Data.
@immutable
class BusinessSecurityConfig {
  final bool enabled;
  final SecurityAuthMethod method;
  final String credentialHash;
  final String salt;
  final String recoveryHash;
  final int pinLength;
  final bool requireOnEnterBusiness;
  final bool requireOnExitToPersonal;
  final bool requireOnFinanceAccess;
  final bool requireOnDeleteData;
  final int failedAttempts;
  final DateTime? lockedUntil;
  final DateTime? updatedAt;

  const BusinessSecurityConfig({
    this.enabled = false,
    this.method = SecurityAuthMethod.pin,
    this.credentialHash = '',
    this.salt = '',
    this.recoveryHash = '',
    this.pinLength = 4,
    this.requireOnEnterBusiness = true,
    this.requireOnExitToPersonal = true,
    this.requireOnFinanceAccess = true,
    this.requireOnDeleteData = true,
    this.failedAttempts = 0,
    this.lockedUntil,
    this.updatedAt,
  });

  bool get hasCredential =>
      credentialHash.trim().isNotEmpty && salt.trim().isNotEmpty;

  bool get isActive => enabled && hasCredential;

  int get activeProtectedScopeCount {
    if (!isActive) return 0;
    var count = 0;
    if (requireOnEnterBusiness) count++;
    if (requireOnExitToPersonal) count++;
    if (requireOnFinanceAccess) count++;
    if (requireOnDeleteData) count++;
    return count;
  }

  bool isScopeProtected(SecurityScope scope) {
    if (!isActive) return false;
    switch (scope) {
      case SecurityScope.enterBusinessMode:
        return requireOnEnterBusiness;
      case SecurityScope.exitToPersonalMode:
        return requireOnExitToPersonal;
      case SecurityScope.financeAccess:
        return requireOnFinanceAccess;
      case SecurityScope.deleteData:
        return requireOnDeleteData;
      case SecurityScope.manageSecurity:
        return true;
    }
  }

  bool get isLockedOut {
    final until = lockedUntil;
    if (until == null) return false;
    return DateTime.now().isBefore(until);
  }

  int get remainingLockSeconds {
    final until = lockedUntil;
    if (until == null) return 0;
    final diff = until.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  static String normalizePattern(List<int> nodes) => nodes.join('-');

  static bool isValidSecret(SecurityAuthMethod method, String rawSecret) {
    final secret = rawSecret.trim();
    switch (method) {
      case SecurityAuthMethod.pin:
        return RegExp(r'^\d{4,8}$').hasMatch(secret);
      case SecurityAuthMethod.password:
        return secret.length >= 4 && secret.length <= 64;
      case SecurityAuthMethod.pattern:
        final parts = secret.split('-').where((e) => e.isNotEmpty).toList();
        if (parts.length < 4 || parts.length > 9) return false;
        final unique = <int>{};
        for (final p in parts) {
          final idx = int.tryParse(p);
          if (idx == null || idx < 0 || idx > 8) return false;
          unique.add(idx);
        }
        return unique.length == parts.length && unique.length >= 4;
    }
  }

  BusinessSecurityConfig copyWith({
    bool? enabled,
    SecurityAuthMethod? method,
    String? credentialHash,
    String? salt,
    String? recoveryHash,
    int? pinLength,
    bool? requireOnEnterBusiness,
    bool? requireOnExitToPersonal,
    bool? requireOnFinanceAccess,
    bool? requireOnDeleteData,
    int? failedAttempts,
    DateTime? lockedUntil,
    bool clearLockout = false,
    DateTime? updatedAt,
  }) {
    return BusinessSecurityConfig(
      enabled: enabled ?? this.enabled,
      method: method ?? this.method,
      credentialHash: credentialHash ?? this.credentialHash,
      salt: salt ?? this.salt,
      recoveryHash: recoveryHash ?? this.recoveryHash,
      pinLength: pinLength ?? this.pinLength,
      requireOnEnterBusiness:
          requireOnEnterBusiness ?? this.requireOnEnterBusiness,
      requireOnExitToPersonal:
          requireOnExitToPersonal ?? this.requireOnExitToPersonal,
      requireOnFinanceAccess:
          requireOnFinanceAccess ?? this.requireOnFinanceAccess,
      requireOnDeleteData: requireOnDeleteData ?? this.requireOnDeleteData,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockedUntil: clearLockout ? null : (lockedUntil ?? this.lockedUntil),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'method': method.id,
        'credential_hash': credentialHash,
        'salt': salt,
        'recovery_hash': recoveryHash,
        'pin_length': pinLength,
        'require_on_enter_business': requireOnEnterBusiness,
        'require_on_exit_to_personal': requireOnExitToPersonal,
        'require_on_finance_access': requireOnFinanceAccess,
        'require_on_delete_data': requireOnDeleteData,
        'failed_attempts': failedAttempts,
        'locked_until': lockedUntil?.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };

  factory BusinessSecurityConfig.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) {
      if (v == null) return null;
      return DateTime.tryParse(v.toString());
    }

    return BusinessSecurityConfig(
      enabled: json['enabled'] == true,
      method: SecurityAuthMethod.fromId(json['method']?.toString()),
      credentialHash: json['credential_hash']?.toString() ?? '',
      salt: json['salt']?.toString() ?? '',
      recoveryHash: json['recovery_hash']?.toString() ?? '',
      pinLength: ((json['pin_length'] as num?)?.toInt() ?? 4).clamp(4, 8),
      requireOnEnterBusiness: json['require_on_enter_business'] != false,
      requireOnExitToPersonal: json['require_on_exit_to_personal'] != false,
      requireOnFinanceAccess: json['require_on_finance_access'] != false,
      requireOnDeleteData: json['require_on_delete_data'] != false,
      failedAttempts: (json['failed_attempts'] as num?)?.toInt() ?? 0,
      lockedUntil: parseDate(json['locked_until']),
      updatedAt: parseDate(json['updated_at']),
    );
  }
}
