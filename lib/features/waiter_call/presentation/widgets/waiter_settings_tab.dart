import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/waiter_call_models.dart';
import '../controllers/waiter_call_controller.dart';

class WaiterSettingsTab extends StatefulWidget {
  final WaiterCallSettings initialSettings;
  final bool isSaving;
  final Future<void> Function(WaiterCallSettings next) onSave;
  final VoidCallback onTestBell;
  final WaiterPushDiagnosticsSnapshot? pushDiagnostics;
  final Future<void> Function()? onSyncPush;
  final Future<void> Function()? onTestAlarmPush;

  const WaiterSettingsTab({
    super.key,
    required this.initialSettings,
    required this.isSaving,
    required this.onSave,
    required this.onTestBell,
    this.pushDiagnostics,
    this.onSyncPush,
    this.onTestAlarmPush,
  });

  @override
  State<WaiterSettingsTab> createState() => _WaiterSettingsTabState();
}

class _WaiterSettingsTabState extends State<WaiterSettingsTab> {
  late WaiterCallSettings _draft;
  late TextEditingController _primaryReplyCtrl;
  late TextEditingController _secondaryReplyCtrl;
  late TextEditingController _staffNameCtrl;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialSettings;
    _primaryReplyCtrl =
        TextEditingController(text: _draft.defaultQuickReplyMessage);
    _secondaryReplyCtrl =
        TextEditingController(text: _draft.secondaryQuickReplyMessage);
    _staffNameCtrl = TextEditingController(text: _draft.staffDisplayName);
  }

  @override
  void didUpdateWidget(covariant WaiterSettingsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSettings.storeId != widget.initialSettings.storeId &&
        widget.initialSettings.storeId.isNotEmpty) {
      _draft = widget.initialSettings;
      _primaryReplyCtrl.text = _draft.defaultQuickReplyMessage;
      _secondaryReplyCtrl.text = _draft.secondaryQuickReplyMessage;
      _staffNameCtrl.text = _draft.staffDisplayName;
    }
  }

  @override
  void dispose() {
    _primaryReplyCtrl.dispose();
    _secondaryReplyCtrl.dispose();
    _staffNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _captureCafeGps() async {
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _locating = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (!mounted) return;
        messenger.showSnackBar(
          const SnackBar(content: Text('Izin GPS ditolak. Aktifkan di pengaturan perangkat.')),
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      if (!mounted) return;
      setState(() {
        _draft = _draft.copyWith(
          storeLat: pos.latitude,
          storeLng: pos.longitude,
          requireGeofenceCheck: true,
        );
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Titik GPS kafe dikunci: ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengambil GPS: $e')));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _SettingsSectionCard(
          title: 'Balas Cepat 1-Tap & Audio Bel',
          children: [
            _SwitchRow(
              label: 'Aktifkan Layanan QR Panggil Waiters',
              subtitle: 'Tamu dapat memindai QR meja untuk memanggil staf.',
              value: _draft.isEnabled,
              onChanged: (v) => setState(() => _draft = _draft.copyWith(isEnabled: v)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _primaryReplyCtrl,
              decoration: const InputDecoration(
                labelText: 'Pesan Balas Cepat Utama',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => _draft = _draft.copyWith(defaultQuickReplyMessage: v),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _secondaryReplyCtrl,
              decoration: const InputDecoration(
                labelText: 'Pesan Balas Cepat Kedua',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) =>
                  _draft = _draft.copyWith(secondaryQuickReplyMessage: v),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _staffNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Respons ke Tamu',
                hintText: 'Contoh: Budi / Barista Senja',
                helperText:
                    'Tampil sebagai "Direspons oleh …" — bukan username akun.',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              textCapitalization: TextCapitalization.words,
              onChanged: (v) =>
                  _draft = _draft.copyWith(staffDisplayName: v),
            ),
            const SizedBox(height: 10),
            _SwitchRow(
              label: 'Senyapkan Perangkat Kiosk AOD',
              subtitle: 'Tidak membunyikan bel di layar display kasir AOD.',
              value: _draft.muteWhenAodKioskActive,
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(muteWhenAodKioskActive: v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _SettingsSectionCard(
          title: 'Eskalasi & Anti-Iseng (Anti-Prank)',
          children: [
            Text(
              'Eskalasi Prioritas jika belum direspons: ${_draft.escalationTimeoutSec} detik',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            Slider(
              value: _draft.escalationTimeoutSec.toDouble().clamp(15, 180),
              min: 15,
              max: 180,
              divisions: 11,
              label: '${_draft.escalationTimeoutSec}s',
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(escalationTimeoutSec: v.round()),
              ),
            ),
            Text(
              'Jeda Cooldown Anti-Spam setelah selesai: ${_draft.cooldownAfterResolveSec} detik',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            Slider(
              value: _draft.cooldownAfterResolveSec.toDouble().clamp(15, 300),
              min: 15,
              max: 300,
              divisions: 19,
              label: '${_draft.cooldownAfterResolveSec}s',
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(cooldownAfterResolveSec: v.round()),
              ),
            ),
            _SwitchRow(
              label: 'Kunci Jam Operasional Kafe',
              subtitle:
                  'Tolak panggilan otomatis di luar ${_draft.openTimeLocal} – ${_draft.closeTimeLocal}.',
              value: _draft.enforceOperatingHours,
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(enforceOperatingHours: v),
              ),
            ),
            const SizedBox(height: 8),
            _SwitchRow(
              label: 'Anti-Iseng Geofence GPS (${_draft.maxGeofenceMeters}m)',
              subtitle:
                  'Hanya tamu dalam radius ${_draft.maxGeofenceMeters} meter yang dapat memanggil.',
              value: _draft.requireGeofenceCheck,
              onChanged: (v) => setState(
                () => _draft = _draft.copyWith(requireGeofenceCheck: v),
              ),
            ),
            if (_draft.requireGeofenceCheck) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _locating ? null : _captureCafeGps,
                    icon: const Icon(Icons.my_location_rounded, size: 16),
                    label: Text(
                      _locating ? 'Mengambil GPS...' : 'Kunci Titik GPS Kafe',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_draft.storeLat != null && _draft.storeLng != null)
                    Text(
                      '${_draft.storeLat!.toStringAsFixed(4)}, ${_draft.storeLng!.toStringAsFixed(4)}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF15803D),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        if (widget.pushDiagnostics != null || widget.onSyncPush != null)
          _PushDiagnosticsSection(
            diag: widget.pushDiagnostics,
            onSyncPush: widget.onSyncPush,
            onTestAlarmPush: widget.onTestAlarmPush,
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.onTestBell,
                icon: const Icon(Icons.volume_up_rounded, size: 17),
                label: const Text(
                  'Tes Bel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                key: const Key('waiter_save_settings_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryBrown,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: widget.isSaving
                    ? null
                    : () => widget.onSave(
                          _draft.copyWith(
                            defaultQuickReplyMessage: _primaryReplyCtrl.text.trim().isEmpty
                                ? 'Baik, Ditunggu!'
                                : _primaryReplyCtrl.text.trim(),
                            secondaryQuickReplyMessage:
                                _secondaryReplyCtrl.text.trim().isEmpty
                                    ? 'Mohon tunggu 2 menit, kami segera datang!'
                                    : _secondaryReplyCtrl.text.trim(),
                            staffDisplayName: _staffNameCtrl.text.trim(),
                          ),
                        ),
                icon: const Icon(Icons.save_rounded, size: 17),
                label: Text(
                  widget.isSaving ? 'Menyimpan...' : 'Simpan Pengaturan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECE2D6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Switch.adaptive(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _PushDiagnosticsSection extends StatelessWidget {
  final WaiterPushDiagnosticsSnapshot? diag;
  final Future<void> Function()? onSyncPush;
  final Future<void> Function()? onTestAlarmPush;

  const _PushDiagnosticsSection({
    required this.diag,
    required this.onSyncPush,
    required this.onTestAlarmPush,
  });

  @override
  Widget build(BuildContext context) {
    final d = diag;
    final allOk = d != null &&
        d.osPermissionEnabled &&
        d.firebaseReady &&
        d.deviceTokenSynced &&
        d.serverFcmConfigured == true;

    Widget chip(String label, bool? ok) {
      final Color fg;
      final Color bg;
      final IconData icon;
      if (ok == true) {
        fg = const Color(0xFF15803D);
        bg = const Color(0xFFDCFCE7);
        icon = Icons.check_circle_rounded;
      } else if (ok == false) {
        fg = const Color(0xFFB91C1C);
        bg = const Color(0xFFFEE2E2);
        icon = Icons.error_outline_rounded;
      } else {
        fg = AppTheme.textMuted;
        bg = const Color(0xFFF4EFE8);
        icon = Icons.help_outline_rounded;
      }
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ],
        ),
      );
    }

    return _SettingsSectionCard(
      title: 'Status Alarm Push (Aplikasi Tertutup)',
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            chip('Izin Notif OS', d?.osPermissionEnabled),
            chip('Firebase App', d?.firebaseReady),
            chip('Token HP Terkirim', d?.deviceTokenSynced),
            chip(
              d?.serverFcmConfigured == true
                  ? 'FCM Server (${d?.serverProjectId ?? "OK"} · ${d?.serverActiveTokenCount ?? 0} HP)'
                  : 'FCM Server',
              d?.serverFcmConfigured,
            ),
          ],
        ),
        if (!allOk) ...[
          const SizedBox(height: 8),
          Text(
            (d?.lastError != null && d!.lastError!.trim().isNotEmpty)
                ? 'Kendala terdeteksi: ${d.lastError}'
                : (d?.serverFcmConfigured == false
                    ? 'Backend Railway belum memiliki FIREBASE_SERVICE_ACCOUNT_JSON yang valid.'
                    : 'Ketuk "Sinkron & Izin Push" dan pastikan Baterai diset Tidak Dibatasi agar alarm berbunyi saat aplikasi tertutup.'),
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF92400E),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (onSyncPush != null)
              OutlinedButton.icon(
                key: const Key('waiter_sync_push_btn'),
                onPressed: () => onSyncPush!(),
                icon: const Icon(Icons.sync_rounded, size: 15),
                label: const Text(
                  'Sinkron & Izin Push',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
              ),
            if (onTestAlarmPush != null)
              OutlinedButton.icon(
                key: const Key('waiter_test_alarm_notif_btn'),
                onPressed: () => onTestAlarmPush!(),
                icon: const Icon(Icons.notifications_active_rounded, size: 15),
                label: const Text(
                  'Tes Alarm Notif',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
