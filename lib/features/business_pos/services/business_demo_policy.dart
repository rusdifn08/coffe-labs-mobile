import '../../../services/auth_service.dart';

/// Kebijakan isolasi data demo Mode Bisnis.
///
/// Hanya akun pemilik utama `rusdifn08` yang boleh menampilkan data simulasi/demo
/// (omset awal, contoh stok opname, menu contoh, dan statistik jam sibuk).
/// Seluruh akun bisnis lain wajib mulai bersih (`Rp 0`, `0 Order`, `0 Cup`,
/// bahan & menu kosong sampai diisi atau disinkronkan dari server).
class BusinessDemoPolicy {
  BusinessDemoPolicy._();

  static const String demoUsername = 'rusdifn08';

  static bool isDemoUsername(String? username) {
    return username?.trim().toLowerCase() == demoUsername;
  }

  static Future<bool> isDemoAccount() async {
    final user = await AuthService.getCurrentUser();
    return isDemoUsername(user?.username);
  }
}
