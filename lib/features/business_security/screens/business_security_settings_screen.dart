import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/business_theme.dart';
import '../../business_pos/providers/business_enterprise_provider.dart';
import '../models/business_security_models.dart';
import '../services/business_security_service.dart';
import '../widgets/security_auth_modal.dart';

/// Halaman kustomisasi Keamanan Business Mode & Perpindahan Workspace.
///
/// Dapat diakses dari Mode Bisnis (Pengaturan Bisnis) maupun Mode Personal
/// (Pengaturan Akun & Pengaturan Business Plan), mengatur metode PIN / Password / Pola
/// serta cakupan proteksi untuk Perpindahan Mode, Keuangan, dan Hapus Data.
class BusinessSecuritySettingsScreen extends StatefulWidget {
  const BusinessSecuritySettingsScreen({super.key});

  /// Membuka halaman pengaturan keamanan dengan gerbang verifikasi terlebih dahulu
  /// apabila kunci keamanan sudah dikonfigurasi.
  static Future<void> openProtected(BuildContext context) async {
    final config = await BusinessSecurityService.loadConfig(forceRefresh: true);
    if (!context.mounted) return;
    if (config.isActive) {
      final verified = await BusinessSecurityService.guardScope(
        context,
        scope: SecurityScope.manageSecurity,
      );
      if (!verified || !context.mounted) return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BusinessSecuritySettingsScreen()),
    );
  }

  @override
  State<BusinessSecuritySettingsScreen> createState() =>
      _BusinessSecuritySettingsScreenState();
}

class _BusinessSecuritySettingsScreenState
    extends State<BusinessSecuritySettingsScreen> {
  BusinessSecurityConfig _config = const BusinessSecurityConfig();
  bool _maskHomeKpi = true;
  bool _hasEnterpriseProvider = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    BusinessSecurityService.changeNotifier.addListener(_onExternalChange);
    _load();
  }

  @override
  void dispose() {
    BusinessSecurityService.changeNotifier.removeListener(_onExternalChange);
    super.dispose();
  }

  void _onExternalChange() {
    _load(silent: true);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent && mounted) setState(() => _isLoading = true);
    final cfg = await BusinessSecurityService.loadConfig(forceRefresh: true);
    var maskHome = _maskHomeKpi;
    var hasEnt = false;
    if (mounted) {
      try {
        final entState =
            ProviderScope.containerOf(context, listen: false)
                .read(businessEnterpriseProvider);
        maskHome = entState.settings.maskHomeKpiByDefault;
        hasEnt = true;
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _config = cfg;
      _maskHomeKpi = maskHome;
      _hasEnterpriseProvider = hasEnt;
      _isLoading = false;
    });
  }

  Future<void> _toggleMaskHomeKpi(bool value) async {
    setState(() => _maskHomeKpi = value);
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final notifier = container.read(businessEnterpriseProvider.notifier);
      final current = container.read(businessEnterpriseProvider).settings;
      await notifier.updateSettings(
        current.copyWith(maskHomeKpiByDefault: value),
      );
      if (value) {
        notifier.lockFinanceVault();
      }
    } catch (_) {}
  }

  Future<void> _setupMethod(SecurityAuthMethod method) async {
    final result = await SecurityCredentialSetupDialog.show(
      context,
      method: method,
      baseConfig: _config,
    );
    if (!mounted || result == null) return;
    setState(() => _config = result.config);
    await _showRecoveryCodeDialog(
      method: result.config.method,
      recoveryCode: result.recoveryCode,
    );
  }

  Future<void> _showRecoveryCodeDialog({
    required SecurityAuthMethod method,
    required String recoveryCode,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BusinessTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            const Icon(
              CupertinoIcons.checkmark_seal_fill,
              color: BusinessTheme.statusSuccess,
              size: 24,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${method.label} Aktif!',
                style: const TextStyle(
                  color: BusinessTheme.textLight,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Simpan Kode Pemulihan Darurat ini di tempat aman. Kode ini dapat digunakan jika Anda lupa PIN/Pola saat kondisi offline:',
              style: TextStyle(
                color: BusinessTheme.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: BusinessTheme.bgDark,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BusinessTheme.goldAccent),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SelectableText(
                    recoveryCode,
                    style: const TextStyle(
                      color: BusinessTheme.espressoPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    tooltip: 'Salin Kode Pemulihan',
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: recoveryCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Kode pemulihan disalin!'),
                          backgroundColor: BusinessTheme.statusSuccess,
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.copy_rounded,
                      size: 19,
                      color: BusinessTheme.espressoPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.espressoPrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Sudah Saya Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleMasterEnabled(bool value) async {
    if (value && !_config.hasCredential) {
      await _setupMethod(_config.method);
      return;
    }
    final next = await BusinessSecurityService.updateScopePreferences(
      enabled: value,
    );
    if (mounted) setState(() => _config = next);
  }

  Future<void> _updateScope({
    bool? enterBiz,
    bool? exitPersonal,
    bool? finance,
    bool? deleteData,
  }) async {
    if (!_config.hasCredential) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pilih dan buat PIN, Password, atau Pola terlebih dahulu agar penguncian aktif.',
          ),
          backgroundColor: BusinessTheme.espressoPrimary,
        ),
      );
    }
    final next = await BusinessSecurityService.updateScopePreferences(
      requireOnEnterBusiness: enterBiz,
      requireOnExitToPersonal: exitPersonal,
      requireOnFinanceAccess: finance,
      requireOnDeleteData: deleteData,
    );
    if (mounted) setState(() => _config = next);
  }

  Future<void> _testVerification() async {
    if (!_config.hasCredential) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Atur PIN, Password, atau Pola terlebih dahulu.'),
        ),
      );
      return;
    }
    final ok = await SecurityAuthModal.show(
      context,
      config: _config,
      scope: SecurityScope.manageSecurity,
      customTitle: 'Uji Coba ${_config.method.label}',
      customSubtitle:
          'Masukkan ${_config.method.label} Anda untuk memastikan sistem verifikasi berjalan lancar.',
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verifikasi berhasil! Kunci keamanan berfungsi normal.'),
          backgroundColor: BusinessTheme.statusSuccess,
        ),
      );
    }
  }

  Future<void> _confirmClearAll() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BusinessTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Hapus Semua Kunci Keamanan?',
          style: TextStyle(
            color: BusinessTheme.textLight,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          'PIN / Password / Pola yang tersimpan akan dihapus. Mode Bisnis, Mode Personal, Keuangan, dan Hapus Data dapat diakses tanpa verifikasi kunci.',
          style: TextStyle(color: BusinessTheme.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: BusinessTheme.statusDanger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus Kunci'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await BusinessSecurityService.clearAllSecurity();
    await _load(silent: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Semua kunci keamanan berhasil dihapus.'),
        backgroundColor: BusinessTheme.espressoPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isActive = _config.isActive;

    return Scaffold(
      backgroundColor: BusinessTheme.bgDark,
      appBar: AppBar(
        backgroundColor: BusinessTheme.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back, color: BusinessTheme.textLight),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Row(
          children: [
            Icon(
              CupertinoIcons.lock_shield_fill,
              color: BusinessTheme.goldAccent,
              size: 20,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Keamanan Mode & Keuangan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: BusinessTheme.textLight,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: BusinessTheme.goldAccent),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                  children: [
                    _buildStatusHeroCard(isActive),
                    const SizedBox(height: 16),
                    _buildMethodSelectorCard(),
                    const SizedBox(height: 16),
                    _buildScopeCustomizationCard(),
                    const SizedBox(height: 16),
                    _buildUtilityActionsCard(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatusHeroCard(bool isActive) {
    final badgeColor = isActive
        ? BusinessTheme.statusSuccess
        : (_config.hasCredential
            ? BusinessTheme.goldAccent
            : BusinessTheme.textMuted);

    final statusLabel = isActive
        ? 'PROTEKSI AKTIF • ${_config.method.label.toUpperCase()}'
        : (_config.hasCredential ? 'DIJEDA SEMENTARA' : 'BELUM DIATUR');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2D190C), Color(0xFF4F2B13)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: BusinessTheme.espressoPrimary.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  isActive
                      ? CupertinoIcons.lock_shield_fill
                      : CupertinoIcons.shield_slash_fill,
                  color: BusinessTheme.goldAccent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        statusLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      isActive
                          ? '${_config.activeProtectedScopeCount} dari 4 area operasi terlindungi'
                          : 'Lindungi Mode Bisnis, Mode Personal, Keuangan & Hapus Data',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                key: const Key('biz_security_master_switch'),
                value: isActive,
                activeTrackColor: BusinessTheme.statusSuccess,
                onChanged: _toggleMasterEnabled,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Pengaturan ini otomatis tersinkronisasi antara Mode Bisnis dan Mode Personal. Staf kasir tidak dapat membuka Laporan Keuangan, mengubah pengaturan ini, atau keluar ke Mode Personal tanpa izin.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMethodSelectorCard() {
    return Container(
      decoration: BusinessTheme.cardDecoration(borderRadius: 18),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '1. PILIH METODE KUNCI (PIN, PASSWORD, ATAU POLA)',
            style: TextStyle(
              color: BusinessTheme.goldAccent,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ketuk salah satu kartu di bawah untuk membuat baru atau mengganti kredensial aktif.',
            style: TextStyle(color: BusinessTheme.textMuted, fontSize: 11.5),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final cols = w >= 660 ? 3 : 1;
              const spacing = 10.0;
              final itemW = (w - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: SecurityAuthMethod.values.map((m) {
                  final isCurrent =
                      _config.hasCredential && _config.method == m;
                  return SizedBox(
                    width: itemW,
                    child: Material(
                      color: isCurrent
                          ? BusinessTheme.espressoPrimary.withValues(alpha: 0.06)
                          : BusinessTheme.bgDark,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        key: Key('security_method_${m.id}'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _setupMethod(m),
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isCurrent
                                  ? BusinessTheme.espressoPrimary
                                  : BusinessTheme.borderSubtle,
                              width: isCurrent ? 1.6 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: (isCurrent
                                          ? BusinessTheme.espressoPrimary
                                          : BusinessTheme.goldAccent)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  m.icon,
                                  color: isCurrent
                                      ? BusinessTheme.espressoPrimary
                                      : BusinessTheme.goldAccent,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.label,
                                      style: const TextStyle(
                                        color: BusinessTheme.textLight,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      m.shortDescription,
                                      style: const TextStyle(
                                        color: BusinessTheme.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: (isCurrent
                                          ? BusinessTheme.statusSuccess
                                          : BusinessTheme.espressoPrimary)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  isCurrent ? 'Aktif • Ubah' : 'Pilih',
                                  style: TextStyle(
                                    color: isCurrent
                                        ? BusinessTheme.statusSuccess
                                        : BusinessTheme.espressoPrimary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildScopeCustomizationCard() {
    return Container(
      decoration: BusinessTheme.cardDecoration(borderRadius: 18),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '2. KUSTOMISASI PROTEKSI AKSES & DATA',
            style: TextStyle(
              color: BusinessTheme.goldAccent,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Sesuaikan bagian mana saja yang wajib memasukkan PIN / Password / Pola.',
            style: TextStyle(color: BusinessTheme.textMuted, fontSize: 11.5),
          ),
          const SizedBox(height: 12),
          _ScopeToggleTile(
            tileKey: const Key('security_scope_enter_business'),
            icon: SecurityScope.enterBusinessMode.icon,
            accent: BusinessTheme.espressoPrimary,
            title: 'Kunci Masuk ke Mode Bisnis',
            subtitle:
                'Meminta verifikasi saat berpindah dari Mode Personal / Business Plan ke Mode Bisnis.',
            value: _config.requireOnEnterBusiness,
            onChanged: (v) => _updateScope(enterBiz: v),
          ),
          const SizedBox(height: 10),
          _ScopeToggleTile(
            tileKey: const Key('security_scope_exit_personal'),
            icon: SecurityScope.exitToPersonalMode.icon,
            accent: const Color(0xFF0F766E),
            title: 'Kunci Kembali ke Mode Personal',
            subtitle:
                'Mencegah kasir/barista keluar dari Mode Bisnis ke akun pribadi atau halaman admin.',
            value: _config.requireOnExitToPersonal,
            onChanged: (v) => _updateScope(exitPersonal: v),
          ),
          const SizedBox(height: 10),
          _ScopeToggleTile(
            tileKey: const Key('security_scope_finance'),
            icon: SecurityScope.financeAccess.icon,
            accent: BusinessTheme.goldAccent,
            title: 'Kunci Halaman Keuangan & Kas',
            subtitle:
                'Melindungi Profit & Loss, Omset Kotor, HPP, Pengeluaran OpEx & Analitik Jam Sibuk.',
            value: _config.requireOnFinanceAccess,
            onChanged: (v) => _updateScope(finance: v),
          ),
          const SizedBox(height: 10),
          _ScopeToggleTile(
            tileKey: const Key('security_scope_delete_data'),
            icon: SecurityScope.deleteData.icon,
            accent: BusinessTheme.statusDanger,
            title: 'Kunci Saat Menghapus Data & Tutup Shift',
            subtitle:
                'Wajib verifikasi sebelum menghapus Menu (termasuk Hapus Permanen), pengeluaran OpEx, kategori stok, atau Tutup/Reset Shift.',
            value: _config.requireOnDeleteData,
            onChanged: (v) => _updateScope(deleteData: v),
          ),
          if (_hasEnterpriseProvider) ...[
            const SizedBox(height: 10),
            _ScopeToggleTile(
              tileKey: const Key('security_scope_mask_home_kpi'),
              icon: CupertinoIcons.eye_slash_fill,
              accent: const Color(0xFF0F766E),
              title: 'Sensor Angka Omset di Home Dashboard (***)',
              subtitle:
                  'Sembunyikan total omset, transaksi & laba di halaman depan kasir hingga dibuka dengan kunci keamanan.',
              value: _maskHomeKpi,
              onChanged: _toggleMaskHomeKpi,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUtilityActionsCard() {
    return Container(
      decoration: BusinessTheme.cardDecoration(borderRadius: 18),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('security_test_btn'),
              onPressed: _testVerification,
              icon: const Icon(CupertinoIcons.checkmark_shield, size: 17),
              label: const Text(
                'Uji Coba Kunci',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: BusinessTheme.espressoPrimary,
                backgroundColor: BusinessTheme.bgDark,
                side: const BorderSide(color: BusinessTheme.borderHighlighted),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (_config.hasCredential) ...[
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('security_clear_btn'),
                onPressed: _confirmClearAll,
                icon: const Icon(CupertinoIcons.trash, size: 16),
                label: const Text(
                  'Hapus Semua Kunci',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: BusinessTheme.statusDanger,
                  backgroundColor:
                      BusinessTheme.statusDanger.withValues(alpha: 0.06),
                  side: BorderSide(
                    color: BusinessTheme.statusDanger.withValues(alpha: 0.35),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScopeToggleTile extends StatelessWidget {
  final Key tileKey;
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ScopeToggleTile({
    required this.tileKey,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: BusinessTheme.bgDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: value
              ? accent.withValues(alpha: 0.3)
              : BusinessTheme.borderSubtle,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SwitchListTile.adaptive(
          key: tileKey,
          contentPadding: EdgeInsets.zero,
          activeTrackColor: accent,
          secondary: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 19),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: BusinessTheme.textLight,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(
              color: BusinessTheme.textMuted,
              fontSize: 11,
              height: 1.3,
            ),
          ),
          value: value,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
