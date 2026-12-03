import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/business_theme.dart';
import '../models/business_security_models.dart';
import '../services/business_security_service.dart';
import 'pattern_lock_pad.dart';

/// Modal verifikasi keamanan profesional untuk PIN Angka, Password, atau Pola 3×3.
class SecurityAuthModal extends StatefulWidget {
  final BusinessSecurityConfig config;
  final SecurityScope scope;
  final String? customTitle;
  final String? customSubtitle;

  const SecurityAuthModal({
    super.key,
    required this.config,
    required this.scope,
    this.customTitle,
    this.customSubtitle,
  });

  static Future<bool> show(
    BuildContext context, {
    required BusinessSecurityConfig config,
    required SecurityScope scope,
    String? customTitle,
    String? customSubtitle,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.52),
      builder: (_) => SecurityAuthModal(
        config: config,
        scope: scope,
        customTitle: customTitle,
        customSubtitle: customSubtitle,
      ),
    );
    return result == true;
  }

  @override
  State<SecurityAuthModal> createState() => _SecurityAuthModalState();
}

class _SecurityAuthModalState extends State<SecurityAuthModal> {
  late BusinessSecurityConfig _config;
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _recoveryCtrl = TextEditingController();
  final FocusNode _keyboardFocus = FocusNode();

  String _pinBuffer = '';
  bool _obscurePassword = true;
  bool _isRecoveryMode = false;
  bool _isSubmitting = false;
  String? _errorText;
  PatternVisualState _patternState = PatternVisualState.idle;
  Timer? _cooldownTimer;
  Timer? _patternResetTimer;

  @override
  void initState() {
    super.initState();
    _config = widget.config;
    _startCooldownTickerIfNeeded();
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _patternResetTimer?.cancel();
    _passwordCtrl.dispose();
    _recoveryCtrl.dispose();
    _keyboardFocus.dispose();
    super.dispose();
  }

  void _startCooldownTickerIfNeeded() {
    _cooldownTimer?.cancel();
    if (!_config.isLockedOut) return;
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (!_config.isLockedOut) {
        t.cancel();
        setState(() => _errorText = null);
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _verifyInput(String rawSecret) async {
    if (_isSubmitting || _config.isLockedOut) return;
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final result = await BusinessSecurityService.verifySecret(rawSecret);
    if (!mounted) return;

    if (result.verified) {
      HapticFeedback.mediumImpact();
      setState(() {
        _isSubmitting = false;
        _patternState = PatternVisualState.success;
      });
      await Future.delayed(const Duration(milliseconds: 140));
      if (mounted) Navigator.pop(context, true);
      return;
    }

    HapticFeedback.heavyImpact();
    _config = result.updatedConfig;
    _startCooldownTickerIfNeeded();
    setState(() {
      _isSubmitting = false;
      _pinBuffer = '';
      _passwordCtrl.clear();
      _patternState = PatternVisualState.error;
      if (_config.isLockedOut) {
        _errorText =
            'Terlalu banyak percobaan salah. Tunggu ${_config.remainingLockSeconds} detik.';
      } else {
        final remaining = BusinessSecurityService.maxFailedAttemptsBeforeLock -
            _config.failedAttempts;
        _errorText =
            '${_config.method.label} tidak cocok (sisa $remaining percobaan).';
      }
    });

    if (_config.method == SecurityAuthMethod.pattern) {
      _patternResetTimer?.cancel();
      _patternResetTimer = Timer(const Duration(milliseconds: 650), () {
        if (mounted) setState(() => _patternState = PatternVisualState.idle);
      });
    }
  }

  Future<void> _submitRecovery() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });
    final res = await BusinessSecurityService.recoverAndResetWithCodeOrPassword(
      input: _recoveryCtrl.text,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res.recovered) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: BusinessTheme.statusSuccess,
        ),
      );
      Navigator.pop(context, true);
      return;
    }
    setState(() => _errorText = res.message);
  }

  void _onPinDigitTap(String digit) {
    if (_isSubmitting || _config.isLockedOut) return;
    HapticFeedback.selectionClick();
    final targetLen = _config.pinLength.clamp(4, 8);
    if (_pinBuffer.length >= targetLen) return;
    setState(() {
      _pinBuffer += digit;
      _errorText = null;
    });
    if (_pinBuffer.length == targetLen) {
      _verifyInput(_pinBuffer);
    }
  }

  void _onPinBackspace() {
    if (_pinBuffer.isEmpty || _isSubmitting) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pinBuffer = _pinBuffer.substring(0, _pinBuffer.length - 1);
      _errorText = null;
    });
  }

  KeyEventResult _handlePinHardwareKey(FocusNode node, KeyEvent event) {
    if (_isRecoveryMode || _config.method != SecurityAuthMethod.pin) {
      return KeyEventResult.ignored;
    }
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final ch = event.character;
    if (ch != null && RegExp(r'^[0-9]$').hasMatch(ch)) {
      _onPinDigitTap(ch);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _onPinBackspace();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter &&
        _pinBuffer.length >= 4) {
      _verifyInput(_pinBuffer);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.customTitle ?? widget.scope.defaultTitle;
    final subtitle = widget.customSubtitle ?? widget.scope.defaultSubtitle;
    final isLocked = _config.isLockedOut;

    return Dialog(
      backgroundColor: BusinessTheme.cardBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          BusinessTheme.espressoPrimary,
                          BusinessTheme.goldAccent,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      _isRecoveryMode
                          ? CupertinoIcons.arrow_counterclockwise_circle_fill
                          : widget.scope.icon,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isRecoveryMode ? 'Pemulihan Keamanan' : title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: BusinessTheme.textLight,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: BusinessTheme.goldAccent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _isRecoveryMode
                                ? 'KODE CADANGAN / PASSWORD AKUN'
                                : 'METODE: ${_config.method.label.toUpperCase()}',
                            style: const TextStyle(
                              color: BusinessTheme.goldAccent,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Batal',
                    onPressed: () => Navigator.pop(context, false),
                    icon: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: BusinessTheme.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _isRecoveryMode
                    ? 'Masukkan Kode Pemulihan 6-karakter atau Password Akun Coffee Labs Anda untuk membuka & mereset kunci sementara.'
                    : subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: BusinessTheme.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),

              if (isLocked && !_isRecoveryMode) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: BusinessTheme.statusDanger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: BusinessTheme.statusDanger.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        CupertinoIcons.timer_fill,
                        color: BusinessTheme.statusDanger,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Terkunci sementara ${_config.remainingLockSeconds} detik demi keamanan.',
                          style: const TextStyle(
                            color: BusinessTheme.statusDanger,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_errorText != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: BusinessTheme.statusDanger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _errorText!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: BusinessTheme.statusDanger,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],

              if (_isRecoveryMode)
                _buildRecoveryBody()
              else
                switch (_config.method) {
                  SecurityAuthMethod.pin => _buildPinBody(isLocked),
                  SecurityAuthMethod.password => _buildPasswordBody(isLocked),
                  SecurityAuthMethod.pattern => _buildPatternBody(isLocked),
                },

              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isRecoveryMode = !_isRecoveryMode;
                        _errorText = null;
                      });
                    },
                    child: Text(
                      _isRecoveryMode
                          ? 'Kembali ke ${_config.method.label}'
                          : 'Lupa ${_config.method.label}?',
                      style: const TextStyle(
                        color: BusinessTheme.goldAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text(
                      'Batal',
                      style: TextStyle(
                        color: BusinessTheme.textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinBody(bool isLocked) {
    final len = _config.pinLength.clamp(4, 8);
    return Focus(
      focusNode: _keyboardFocus,
      autofocus: true,
      onKeyEvent: _handlePinHardwareKey,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List<Widget>.generate(len, (i) {
              final filled = i < _pinBuffer.length;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                margin: const EdgeInsets.symmetric(horizontal: 6),
                width: 15,
                height: 15,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled
                      ? BusinessTheme.espressoPrimary
                      : BusinessTheme.bgSurface,
                  border: Border.all(
                    color: filled
                        ? BusinessTheme.goldAccent
                        : BusinessTheme.borderHighlighted,
                    width: 1.5,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          _PinKeypad(
            enabled: !isLocked && !_isSubmitting,
            onDigit: _onPinDigitTap,
            onBackspace: _onPinBackspace,
            onClear: () => setState(() {
              _pinBuffer = '';
              _errorText = null;
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordBody(bool isLocked) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('security_auth_password_field'),
          controller: _passwordCtrl,
          autofocus: true,
          enabled: !isLocked && !_isSubmitting,
          obscureText: _obscurePassword,
          style: const TextStyle(
            color: BusinessTheme.textLight,
            fontWeight: FontWeight.w700,
          ),
          onSubmitted: (v) {
            if (v.trim().isNotEmpty) _verifyInput(v);
          },
          decoration: InputDecoration(
            labelText: 'Masukkan Password Keamanan',
            prefixIcon: const Icon(
              CupertinoIcons.lock_fill,
              color: BusinessTheme.espressoPrimary,
              size: 18,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? CupertinoIcons.eye_slash_fill
                    : CupertinoIcons.eye_fill,
                size: 18,
                color: BusinessTheme.textMuted,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            filled: true,
            fillColor: BusinessTheme.bgDark,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: BusinessTheme.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: BusinessTheme.espressoPrimary,
                width: 1.6,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          key: const Key('security_auth_submit_btn'),
          onPressed: (isLocked || _isSubmitting)
              ? null
              : () => _verifyInput(_passwordCtrl.text),
          style: ElevatedButton.styleFrom(
            backgroundColor: BusinessTheme.espressoPrimary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(CupertinoIcons.checkmark_shield_fill, size: 18),
          label: const Text(
            'Verifikasi & Lanjutkan',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  Widget _buildPatternBody(bool isLocked) {
    return Column(
      children: [
        PatternLockPad(
          size: 230,
          enabled: !isLocked && !_isSubmitting,
          visualState: _patternState,
          onCompleted: (nodes) {
            if (nodes.length < 4) {
              setState(() {
                _errorText = 'Hubungkan minimal 4 titik pola.';
                _patternState = PatternVisualState.error;
              });
              _patternResetTimer?.cancel();
              _patternResetTimer = Timer(const Duration(milliseconds: 550), () {
                if (mounted) {
                  setState(() => _patternState = PatternVisualState.idle);
                }
              });
              return;
            }
            _verifyInput(BusinessSecurityConfig.normalizePattern(nodes));
          },
        ),
        const SizedBox(height: 8),
        const Text(
          'Gambar pola dari 9 titik di atas',
          style: TextStyle(
            color: BusinessTheme.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildRecoveryBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _recoveryCtrl,
          autofocus: true,
          enabled: !_isSubmitting,
          obscureText: true,
          style: const TextStyle(
            color: BusinessTheme.textLight,
            fontWeight: FontWeight.w700,
          ),
          onSubmitted: (_) => _submitRecovery(),
          decoration: InputDecoration(
            labelText: 'Kode Pemulihan (6 digit) / Password Akun',
            prefixIcon: const Icon(
              CupertinoIcons.shield_lefthalf_fill,
              color: BusinessTheme.goldAccent,
              size: 18,
            ),
            filled: true,
            fillColor: BusinessTheme.bgDark,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: BusinessTheme.borderSubtle),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _isSubmitting ? null : _submitRecovery,
          style: ElevatedButton.styleFrom(
            backgroundColor: BusinessTheme.goldAccent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.lock_open_rounded, size: 18),
          label: const Text(
            'Verifikasi & Buka Kunci',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _PinKeypad extends StatelessWidget {
  final bool enabled;
  final void Function(String digit) onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  const _PinKeypad({
    required this.enabled,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['C', '0', '<'],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows.map((r) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: r.map((token) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _PinKeyButton(
                  token: token,
                  enabled: enabled,
                  onTap: () {
                    if (token == 'C') {
                      onClear();
                    } else if (token == '<') {
                      onBackspace();
                    } else {
                      onDigit(token);
                    }
                  },
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}

class _PinKeyButton extends StatelessWidget {
  final String token;
  final bool enabled;
  final VoidCallback onTap;

  const _PinKeyButton({
    required this.token,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isAction = token == 'C' || token == '<';
    return Material(
      color: isAction ? BusinessTheme.bgSurface : BusinessTheme.bgDark,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: const CircleBorder(),
        child: Container(
          width: 60,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isAction
                  ? BusinessTheme.borderSubtle
                  : BusinessTheme.borderHighlighted,
            ),
          ),
          child: token == '<'
              ? const Icon(
                  CupertinoIcons.delete_left_fill,
                  size: 20,
                  color: BusinessTheme.espressoPrimary,
                )
              : token == 'C'
                  ? const Text(
                      'Reset',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: BusinessTheme.textMuted,
                      ),
                    )
                  : Text(
                      token,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: BusinessTheme.textLight,
                      ),
                    ),
        ),
      ),
    );
  }
}

/// Dialog pembuatan / penggantian kredensial (PIN, Password, atau Pola 3×3) dengan 2 tahap konfirmasi.
class SecurityCredentialSetupDialog extends StatefulWidget {
  final SecurityAuthMethod initialMethod;
  final BusinessSecurityConfig baseConfig;

  const SecurityCredentialSetupDialog({
    super.key,
    required this.initialMethod,
    required this.baseConfig,
  });

  static Future<({BusinessSecurityConfig config, String recoveryCode})?> show(
    BuildContext context, {
    required SecurityAuthMethod method,
    required BusinessSecurityConfig baseConfig,
  }) {
    return showDialog<({BusinessSecurityConfig config, String recoveryCode})>(
      context: context,
      barrierDismissible: true,
      builder: (_) => SecurityCredentialSetupDialog(
        initialMethod: method,
        baseConfig: baseConfig,
      ),
    );
  }

  @override
  State<SecurityCredentialSetupDialog> createState() =>
      _SecurityCredentialSetupDialogState();
}

class _SecurityCredentialSetupDialogState
    extends State<SecurityCredentialSetupDialog> {
  late SecurityAuthMethod _method;
  int _pinTargetLen = 4;
  String _firstSecret = '';
  String _secondPinBuffer = '';
  bool _isConfirmStep = false;
  bool _isSaving = false;
  bool _obscure1 = true;
  bool _obscure2 = true;
  String? _errorText;
  PatternVisualState _patternState = PatternVisualState.idle;

  final TextEditingController _pass1Ctrl = TextEditingController();
  final TextEditingController _pass2Ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _method = widget.initialMethod;
    if (widget.baseConfig.pinLength == 6) {
      _pinTargetLen = 6;
    }
  }

  @override
  void dispose() {
    _pass1Ctrl.dispose();
    _pass2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _saveFinalSecret(String secret) async {
    setState(() => _isSaving = true);
    try {
      final result = await BusinessSecurityService.setCredential(
        method: _method,
        secret: secret,
        baseConfig: widget.baseConfig,
      );
      if (mounted) {
        Navigator.pop(context, result);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorText = 'Gagal menyimpan kredensial: $e';
        });
      }
    }
  }

  void _handlePinSetupTap(String digit) {
    if (_isSaving) return;
    HapticFeedback.selectionClick();
    setState(() => _errorText = null);

    if (!_isConfirmStep) {
      if (_firstSecret.length >= _pinTargetLen) return;
      setState(() => _firstSecret += digit);
      if (_firstSecret.length == _pinTargetLen) {
        Future.delayed(const Duration(milliseconds: 160), () {
          if (mounted) setState(() => _isConfirmStep = true);
        });
      }
    } else {
      if (_secondPinBuffer.length >= _pinTargetLen) return;
      setState(() => _secondPinBuffer += digit);
      if (_secondPinBuffer.length == _pinTargetLen) {
        if (_secondPinBuffer == _firstSecret) {
          _saveFinalSecret(_secondPinBuffer);
        } else {
          HapticFeedback.heavyImpact();
          setState(() {
            _secondPinBuffer = '';
            _errorText = 'Konfirmasi PIN tidak cocok. Ulangi PIN baru Anda.';
          });
        }
      }
    }
  }

  void _handlePatternCompleted(List<int> nodes) {
    if (_isSaving) return;
    if (nodes.length < 4) {
      setState(() {
        _errorText = 'Hubungkan minimal 4 titik agar pola aman.';
        _patternState = PatternVisualState.error;
      });
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) setState(() => _patternState = PatternVisualState.idle);
      });
      return;
    }

    final encoded = BusinessSecurityConfig.normalizePattern(nodes);
    if (!_isConfirmStep) {
      setState(() {
        _firstSecret = encoded;
        _isConfirmStep = true;
        _errorText = null;
        _patternState = PatternVisualState.idle;
      });
      return;
    }

    if (encoded == _firstSecret) {
      setState(() => _patternState = PatternVisualState.success);
      _saveFinalSecret(encoded);
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _errorText = 'Konfirmasi pola tidak sama. Gambar ulang pola baru Anda.';
        _patternState = PatternVisualState.error;
      });
      Future.delayed(const Duration(milliseconds: 550), () {
        if (mounted) setState(() => _patternState = PatternVisualState.idle);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: BusinessTheme.cardBg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: BusinessTheme.espressoPrimary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _method.icon,
                      color: BusinessTheme.espressoPrimary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Atur ${_method.label}',
                          style: const TextStyle(
                            color: BusinessTheme.textLight,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          _method == SecurityAuthMethod.password
                              ? 'Minimal 4 karakter • kombinasi huruf/angka'
                              : (_isConfirmStep
                                  ? 'Langkah 2/2: Konfirmasi ulang ${_method.label}'
                                  : 'Langkah 1/2: Buat ${_method.label} baru'),
                          style: const TextStyle(
                            color: BusinessTheme.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: BusinessTheme.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (_errorText != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: BusinessTheme.statusDanger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _errorText!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: BusinessTheme.statusDanger,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],

              if (_method == SecurityAuthMethod.pin) ...[
                if (!_isConfirmStep && _firstSecret.isEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [4, 6].map((len) {
                      final selected = _pinTargetLen == len;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: ChoiceChip(
                          label: Text(
                            '$len Digit',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : BusinessTheme.textSecondary,
                            ),
                          ),
                          selected: selected,
                          selectedColor: BusinessTheme.espressoPrimary,
                          backgroundColor: BusinessTheme.bgDark,
                          onSelected: (_) =>
                              setState(() => _pinTargetLen = len),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(_pinTargetLen, (i) {
                    final activeLen = _isConfirmStep
                        ? _secondPinBuffer.length
                        : _firstSecret.length;
                    final filled = i < activeLen;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      width: 15,
                      height: 15,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled
                            ? BusinessTheme.espressoPrimary
                            : BusinessTheme.bgSurface,
                        border: Border.all(
                          color: filled
                              ? BusinessTheme.goldAccent
                              : BusinessTheme.borderHighlighted,
                          width: 1.5,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                _PinKeypad(
                  enabled: !_isSaving,
                  onDigit: _handlePinSetupTap,
                  onBackspace: () {
                    setState(() {
                      if (_isConfirmStep) {
                        if (_secondPinBuffer.isNotEmpty) {
                          _secondPinBuffer = _secondPinBuffer.substring(
                            0,
                            _secondPinBuffer.length - 1,
                          );
                        }
                      } else if (_firstSecret.isNotEmpty) {
                        _firstSecret = _firstSecret.substring(
                          0,
                          _firstSecret.length - 1,
                        );
                      }
                    });
                  },
                  onClear: () => setState(() {
                    _firstSecret = '';
                    _secondPinBuffer = '';
                    _isConfirmStep = false;
                    _errorText = null;
                  }),
                ),
              ] else if (_method == SecurityAuthMethod.pattern) ...[
                PatternLockPad(
                  size: 236,
                  enabled: !_isSaving,
                  visualState: _patternState,
                  onCompleted: _handlePatternCompleted,
                ),
                const SizedBox(height: 10),
                if (_isConfirmStep)
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _firstSecret = '';
                      _isConfirmStep = false;
                      _errorText = null;
                      _patternState = PatternVisualState.idle;
                    }),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Ulangi dari Langkah 1'),
                  ),
              ] else ...[
                TextField(
                  key: const Key('security_setup_password_1'),
                  controller: _pass1Ctrl,
                  obscureText: _obscure1,
                  decoration: InputDecoration(
                    labelText: 'Password Keamanan Baru (min. 4)',
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure1
                            ? CupertinoIcons.eye_slash_fill
                            : CupertinoIcons.eye_fill,
                        size: 18,
                      ),
                      onPressed: () => setState(() => _obscure1 = !_obscure1),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('security_setup_password_2'),
                  controller: _pass2Ctrl,
                  obscureText: _obscure2,
                  decoration: InputDecoration(
                    labelText: 'Konfirmasi Password Baru',
                    filled: true,
                    fillColor: BusinessTheme.bgDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure2
                            ? CupertinoIcons.eye_slash_fill
                            : CupertinoIcons.eye_fill,
                        size: 18,
                      ),
                      onPressed: () => setState(() => _obscure2 = !_obscure2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    key: const Key('security_setup_password_save_btn'),
                    onPressed: _isSaving
                        ? null
                        : () {
                            final p1 = _pass1Ctrl.text.trim();
                            final p2 = _pass2Ctrl.text.trim();
                            if (!BusinessSecurityConfig.isValidSecret(
                              SecurityAuthMethod.password,
                              p1,
                            )) {
                              setState(() {
                                _errorText =
                                    'Password minimal 4 karakter (maks. 64).';
                              });
                              return;
                            }
                            if (p1 != p2) {
                              setState(() {
                                _errorText =
                                    'Konfirmasi password tidak cocok.';
                              });
                              return;
                            }
                            _saveFinalSecret(p1);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BusinessTheme.espressoPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(CupertinoIcons.checkmark_shield_fill, size: 18),
                    label: const Text(
                      'Simpan Password Keamanan',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
