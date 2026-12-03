import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/business_theme.dart';
import '../providers/business_enterprise_provider.dart';

/// Dialog cerah bergaya Coffee Labs untuk mengatur, memverifikasi, atau mengubah
/// Password Owner Keuangan & visibilitas angka Omset Home (`***`).
class BusinessFinancePasswordDialog {
  BusinessFinancePasswordDialog._();

  static Future<bool> showSetupPassword(
    BuildContext context,
    WidgetRef ref,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => const _SetupFinancePasswordDialog(),
    );
    return result == true;
  }

  static Future<bool> showUnlockDialog(
    BuildContext context,
    WidgetRef ref, {
    String title = 'Buka Omset & Keuangan Owner',
    String subtitle = 'Masukkan password keuangan yang telah diatur Owner kedai.',
  }) async {
    final ent = ref.read(businessEnterpriseProvider);
    if (!ent.settings.hasFinancePassword) {
      return showSetupPassword(context, ref);
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final result = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => _UnlockFinancePasswordDialog(
        title: title,
        subtitle: subtitle,
        hint: ent.settings.financePasswordHint,
      ),
    );
    return result == true;
  }

  static Future<void> showManageDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final ent = ref.read(businessEnterpriseProvider);
    if (!ent.settings.hasFinancePassword) {
      await showSetupPassword(context, ref);
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => const _ManageFinancePasswordDialog(),
    );
  }
}

class _SetupFinancePasswordDialog extends ConsumerStatefulWidget {
  const _SetupFinancePasswordDialog();

  @override
  ConsumerState<_SetupFinancePasswordDialog> createState() =>
      _SetupFinancePasswordDialogState();
}

class _SetupFinancePasswordDialogState
    extends ConsumerState<_SetupFinancePasswordDialog> {
  final TextEditingController _passCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  final TextEditingController _hintCtrl = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;
  String? _errorMsg;

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _hintCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final p1 = _passCtrl.text.trim();
    final p2 = _confirmCtrl.text.trim();
    if (p1.length < 4) {
      setState(() => _errorMsg = 'Password minimal 4 karakter.');
      return;
    }
    if (p1 != p2) {
      setState(() => _errorMsg = 'Konfirmasi password tidak cocok.');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await ref.read(businessEnterpriseProvider.notifier).setFinancePassword(
          password: p1,
          hint: _hintCtrl.text.trim(),
        );
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: BusinessTheme.cardBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(
            CupertinoIcons.lock_shield_fill,
            color: BusinessTheme.goldAccent,
            size: 22,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Pasang Password Keuangan',
              style: TextStyle(
                color: BusinessTheme.textLight,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Mengunci Menu Keuangan & membuka angka Omset Home (***) khusus Owner.',
              style: TextStyle(
                color: BusinessTheme.textMuted,
                fontSize: 12,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('fin_setup_pwd_input'),
              controller: _passCtrl,
              obscureText: _obscure1,
              decoration: InputDecoration(
                labelText: 'Password Baru (min. 4 karakter)',
                filled: true,
                fillColor: BusinessTheme.bgDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure1 ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                    size: 18,
                  ),
                  onPressed: () => setState(() => _obscure1 = !_obscure1),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('fin_setup_confirm_input'),
              controller: _confirmCtrl,
              obscureText: _obscure2,
              decoration: InputDecoration(
                labelText: 'Ulangi Password Baru',
                filled: true,
                fillColor: BusinessTheme.bgDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure2 ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                    size: 18,
                  ),
                  onPressed: () => setState(() => _obscure2 = !_obscure2),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('fin_setup_hint_input'),
              controller: _hintCtrl,
              decoration: InputDecoration(
                labelText: 'Petunjuk Password (Opsional)',
                hintText: 'Contoh: Tahun buka kedai / PIN pribadi',
                filled: true,
                fillColor: BusinessTheme.bgDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMsg!,
                style: const TextStyle(
                  color: BusinessTheme.statusDanger,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            FocusManager.instance.primaryFocus?.unfocus();
            Navigator.pop(context, false);
          },
          child: const Text('Batal'),
        ),
        ElevatedButton(
          key: const Key('fin_setup_save_btn'),
          style: ElevatedButton.styleFrom(
            backgroundColor: BusinessTheme.espressoPrimary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: _submit,
          child: const Text(
            'Simpan Password',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _UnlockFinancePasswordDialog extends ConsumerStatefulWidget {
  final String title;
  final String subtitle;
  final String hint;

  const _UnlockFinancePasswordDialog({
    required this.title,
    required this.subtitle,
    required this.hint,
  });

  @override
  ConsumerState<_UnlockFinancePasswordDialog> createState() =>
      _UnlockFinancePasswordDialogState();
}

class _UnlockFinancePasswordDialogState
    extends ConsumerState<_UnlockFinancePasswordDialog> {
  final TextEditingController _passCtrl = TextEditingController();
  bool _obscure = true;
  String? _errorMsg;

  @override
  void dispose() {
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final ok = await ref
        .read(businessEnterpriseProvider.notifier)
        .verifyAndUnlockFinance(_passCtrl.text);
    if (!mounted) return;
    if (!ok) {
      HapticFeedback.heavyImpact();
      setState(() => _errorMsg = 'Password salah. Coba lagi.');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.mediumImpact();
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: BusinessTheme.cardBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(
            CupertinoIcons.lock_open_fill,
            color: BusinessTheme.goldAccent,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.title,
              style: const TextStyle(
                color: BusinessTheme.textLight,
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.subtitle,
              style: const TextStyle(
                color: BusinessTheme.textMuted,
                fontSize: 12,
                height: 1.35,
              ),
            ),
            if (widget.hint.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: BusinessTheme.bgDark,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: BusinessTheme.borderSubtle),
                ),
                child: Text(
                  'Petunjuk: ${widget.hint.trim()}',
                  style: const TextStyle(
                    color: BusinessTheme.espressoPrimary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              key: const Key('fin_unlock_pwd_input'),
              controller: _passCtrl,
              obscureText: _obscure,
              onSubmitted: (_) => _verify(),
              decoration: InputDecoration(
                labelText: 'Password Keuangan Owner',
                filled: true,
                fillColor: BusinessTheme.bgDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                    size: 18,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMsg!,
                style: const TextStyle(
                  color: BusinessTheme.statusDanger,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            FocusManager.instance.primaryFocus?.unfocus();
            Navigator.pop(context, false);
          },
          child: const Text('Batal'),
        ),
        ElevatedButton(
          key: const Key('fin_unlock_submit_btn'),
          style: ElevatedButton.styleFrom(
            backgroundColor: BusinessTheme.espressoPrimary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: _verify,
          child: const Text(
            'Buka Akses',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _ManageFinancePasswordDialog extends ConsumerStatefulWidget {
  const _ManageFinancePasswordDialog();

  @override
  ConsumerState<_ManageFinancePasswordDialog> createState() =>
      _ManageFinancePasswordDialogState();
}

class _ManageFinancePasswordDialogState
    extends ConsumerState<_ManageFinancePasswordDialog> {
  final TextEditingController _oldCtrl = TextEditingController();
  final TextEditingController _newCtrl = TextEditingController();
  late final TextEditingController _hintCtrl;
  late bool _maskHome;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(businessEnterpriseProvider).settings;
    _hintCtrl = TextEditingController(text: settings.financePasswordHint);
    _maskHome = settings.maskHomeKpiByDefault;
  }

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _hintCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: BusinessTheme.cardBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(
            CupertinoIcons.lock_shield_fill,
            color: BusinessTheme.goldAccent,
            size: 21,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Keamanan Omset & Keuangan',
              style: TextStyle(
                color: BusinessTheme.textLight,
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Material(
              color: Colors.transparent,
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: BusinessTheme.espressoPrimary,
                title: const Text(
                  'Sensor Omset Home (***)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: BusinessTheme.textLight,
                  ),
                ),
                subtitle: const Text(
                  'Sembunyikan angka omset, order & laba di Home sampai password dibuka',
                  style: TextStyle(
                    fontSize: 11,
                    color: BusinessTheme.textMuted,
                  ),
                ),
                value: _maskHome,
                onChanged: (val) async {
                  setState(() => _maskHome = val);
                  final cur = ref.read(businessEnterpriseProvider).settings;
                  await ref
                      .read(businessEnterpriseProvider.notifier)
                      .updateSettings(cur.copyWith(maskHomeKpiByDefault: val));
                },
              ),
            ),
            const Divider(height: 16),
            const Text(
              'Ubah Password Keuangan',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: BusinessTheme.textLight,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('fin_manage_old_pwd'),
              controller: _oldCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Password Saat Ini',
                filled: true,
                fillColor: BusinessTheme.bgDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('fin_manage_new_pwd'),
              controller: _newCtrl,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Password Baru (kosongkan jika hanya ubah opsi)',
                filled: true,
                fillColor: BusinessTheme.bgDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _hintCtrl,
              decoration: InputDecoration(
                labelText: 'Petunjuk Password',
                filled: true,
                fillColor: BusinessTheme.bgDark,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMsg!,
                style: const TextStyle(
                  color: BusinessTheme.statusDanger,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            FocusManager.instance.primaryFocus?.unfocus();
            ref.read(businessEnterpriseProvider.notifier).lockFinanceVault();
            Navigator.pop(context);
          },
          child: const Text('Kunci Sekarang'),
        ),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: BusinessTheme.statusDanger,
          ),
          onPressed: () async {
            final nav = Navigator.of(context);
            final ok = await ref
                .read(businessEnterpriseProvider.notifier)
                .removeFinancePassword(_oldCtrl.text);
            if (!mounted) return;
            if (!ok) {
              setState(
                () => _errorMsg = 'Masukkan Password Saat Ini untuk menghapus.',
              );
              return;
            }
            FocusManager.instance.primaryFocus?.unfocus();
            nav.pop();
          },
          child: const Text('Hapus'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: BusinessTheme.espressoPrimary,
            foregroundColor: Colors.white,
          ),
          onPressed: () async {
            final nav = Navigator.of(context);
            if (_newCtrl.text.trim().isEmpty) {
              FocusManager.instance.primaryFocus?.unfocus();
              nav.pop();
              return;
            }
            if (_newCtrl.text.trim().length < 4) {
              setState(() => _errorMsg = 'Password baru minimal 4 karakter.');
              return;
            }
            final ok = await ref
                .read(businessEnterpriseProvider.notifier)
                .changeFinancePassword(
                  currentPassword: _oldCtrl.text,
                  newPassword: _newCtrl.text,
                  hint: _hintCtrl.text,
                );
            if (!mounted) return;
            if (!ok) {
              setState(() => _errorMsg = 'Password saat ini salah.');
              return;
            }
            FocusManager.instance.primaryFocus?.unfocus();
            nav.pop();
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
