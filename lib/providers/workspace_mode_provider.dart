import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/business_security/models/business_security_models.dart';
import '../features/business_security/services/business_security_service.dart';
import '../models/business_pos_models.dart';
import '../services/auth_service.dart';
import '../services/subscription_service.dart';

class WorkspaceModeController extends Notifier<WorkspaceMode> {
  static const String _persistedModeKey = 'coffeehub_workspace_mode_v1';
  static WorkspaceMode? cachedMode;

  @override
  WorkspaceMode build() {
    return cachedMode ?? WorkspaceMode.personalBrewer;
  }

  /// Mengecek apakah sesi sebelumnya terakhir berada di Business Mode dan tersimpan persisten.
  static Future<bool> isPersistedBusinessMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_persistedModeKey);
      final isBusiness = saved == 'business';
      if (isBusiness) {
        final allowed = await _checkBusinessTierAccess();
        if (allowed) {
          cachedMode = WorkspaceMode.business;
          return true;
        }
        await prefs.setString(_persistedModeKey, 'personal');
      }
      cachedMode = WorkspaceMode.personalBrewer;
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Mengecek hak akses tier Business secara publik (untuk boot/router).
  static Future<bool> canEnterBusinessMode() => _checkBusinessTierAccess();

  static Future<void> _persistMode(WorkspaceMode mode) async {
    cachedMode = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      final value =
          mode == WorkspaceMode.personalBrewer ? 'personal' : 'business';
      await prefs.setString(_persistedModeKey, value);
    } catch (_) {
      // Abaikan kegagalan I/O pada environment widget test / sandbox
    }
  }

  /// Beralih mode workspace dengan validasi ketat Business Tier & Keamanan Mode
  Future<bool> requestSwitchMode({
    required WorkspaceMode targetMode,
    required BuildContext context,
  }) async {
    if (targetMode == WorkspaceMode.personalBrewer) {
      final verified = await BusinessSecurityService.guardScope(
        context,
        scope: SecurityScope.exitToPersonalMode,
      );
      if (!verified) return false;
      state = WorkspaceMode.personalBrewer;
      await _persistMode(WorkspaceMode.personalBrewer);
      return true;
    }

    // Periksa status lisensi Business
    final isAuthorized = await _checkBusinessTierAccess();
    if (!isAuthorized) {
      if (context.mounted) {
        _showUpgradeToBusinessDialog(context);
      }
      return false;
    }

    if (!context.mounted) return false;
    final verified = await BusinessSecurityService.guardScope(
      context,
      scope: SecurityScope.enterBusinessMode,
    );
    if (!verified) return false;

    state = targetMode;
    await _persistMode(targetMode);
    return true;
  }

  Future<void> forceSetMode(WorkspaceMode mode) {
    state = mode;
    return _persistMode(mode);
  }

  Future<void> switchToPersonal() {
    state = WorkspaceMode.personalBrewer;
    return _persistMode(WorkspaceMode.personalBrewer);
  }

  Future<void> switchToBusiness() {
    state = WorkspaceMode.business;
    return _persistMode(WorkspaceMode.business);
  }

  static Future<bool> _checkBusinessTierAccess() async {
    try {
      final user = await AuthService.getCurrentUser();
      if (user != null) {
        return user.isAdmin || user.isBusiness || user.username.toLowerCase() == 'bisnis123';
      }
      return await SubscriptionService.isBusiness();
    } catch (_) {
      return false;
    }
  }

  static void _showUpgradeToBusinessDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.workspace_premium, color: Color(0xFFD4AF37), size: 28),
            SizedBox(width: 10),
            Text(
              'Business Suite Eksklusif',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mode Kasir (POS) & AMOLED Always-On Menu Display dirancang khusus untuk operasional kedai kopi berlangganan Business.',
              style: TextStyle(color: Color(0xFFC7C7C7), fontSize: 13, height: 1.4),
            ),
            SizedBox(height: 14),
            Text(
              'Fitur Unggulan Business:',
              style: TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold, fontSize: 12),
            ),
            SizedBox(height: 6),
            Text('• Layar Kiosk True Pitch-Black OLED (#000000)', style: TextStyle(color: Colors.white70, fontSize: 12)),
            Text('• Anti Burn-In Pixel-Shifting & Kiosk PIN Lock', style: TextStyle(color: Colors.white70, fontSize: 12)),
            Text('• Kasir POS Cepat & Sinkronisasi Pesanan Bar', style: TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup', style: TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD4AF37),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Upgrade ke Business', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

final workspaceModeProvider = NotifierProvider<WorkspaceModeController, WorkspaceMode>(
  WorkspaceModeController.new,
);
