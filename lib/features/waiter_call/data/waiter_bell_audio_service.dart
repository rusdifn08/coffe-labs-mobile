import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

/// Hard alarm for QR Panggil Waiters.
/// Uses Android STREAM_ALARM / iOS playback so it still rings when the phone
/// ringer is silent; volume is forced to max (app-level "200%" intent).
class WaiterBellAudioService {
  WaiterBellAudioService();

  static const MethodChannel _volumeChannel =
      MethodChannel('com.coffeelabs.app/waiter_alarm_audio');

  AudioPlayer? _player;
  Timer? _hapticTimer;
  Timer? _chimeTimer;
  bool _isRinging = false;
  bool _ringtoneStarted = false;
  int _ringSessionId = 0;
  int? _savedAlarmVolume;
  int? _savedAlarmMax;

  bool get _isSafeRuntime =>
      !kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST');

  bool get _supportsRingtonePlugin =>
      _isSafeRuntime && (Platform.isAndroid || Platform.isIOS);

  bool get isRinging => _isRinging;

  Future<void> startRinging({
    bool urgent = false,
    bool forceRestart = false,
  }) async {
    if (!_isSafeRuntime) return;
    if (_isRinging && !forceRestart) return;

    final session = ++_ringSessionId;
    _isRinging = true;

    unawaited(_boostSystemAlarmVolume());
    unawaited(_pulseVibration(urgent));
    _hapticTimer?.cancel();
    _hapticTimer = Timer.periodic(
      Duration(milliseconds: urgent ? 900 : 1400),
      (_) {
        if (_ringSessionId != session || !_isRinging) return;
        unawaited(_pulseVibration(urgent));
      },
    );

    _chimeTimer?.cancel();
    unawaited(_playChimeOnce(session));
    _chimeTimer = Timer.periodic(
      Duration(milliseconds: urgent ? 1500 : 2300),
      (_) {
        if (_ringSessionId != session || !_isRinging) return;
        unawaited(_playChimeOnce(session));
      },
    );
  }

  Future<void> _playChimeOnce(int session) async {
    if (_ringSessionId != session || !_isRinging || !_isSafeRuntime) return;
    if (_ringtoneStarted) return;

    const candidates = [
      'audio/waiter_bell_chime.wav',
      'audio/enjoy.wav',
      'audio/transition.wav',
    ];

    try {
      _player ??= AudioPlayer();
      await _player!.setReleaseMode(ReleaseMode.stop);
      await _player!.setVolume(1.0);

      for (final useMedia in const [false, true]) {
        if (_ringSessionId != session || !_isRinging) return;
        try {
          await _player!.setAudioContext(
            _alarmAudioContext(useMediaFallback: useMedia),
          );
        } catch (_) {}

        for (final asset in candidates) {
          if (_ringSessionId != session || !_isRinging) return;
          try {
            await _player!.stop();
            await _player!.play(AssetSource(asset));
            return;
          } catch (_) {}
        }
      }
    } catch (_) {}

    if (_ringSessionId != session || !_isRinging) return;
    await _playSystemAlarmFallback(session);
  }

  Future<void> playSinglePreviewBell() async {
    if (!_isSafeRuntime) return;
    unawaited(HapticFeedback.mediumImpact().catchError((_) {}));
    const candidates = [
      'audio/waiter_bell_chime.wav',
      'audio/enjoy.wav',
      'audio/transition.wav',
    ];
    try {
      unawaited(_boostSystemAlarmVolume());
      _player ??= AudioPlayer();
      await _player!.setReleaseMode(ReleaseMode.stop);
      await _player!.setVolume(1.0);

      for (final useMedia in const [false, true]) {
        try {
          await _player!.setAudioContext(
            _alarmAudioContext(useMediaFallback: useMedia),
          );
        } catch (_) {}
        for (final asset in candidates) {
          try {
            await _player!.stop();
            await _player!.play(AssetSource(asset));
            return;
          } catch (_) {}
        }
      }
      if (_supportsRingtonePlugin) {
        _ringtoneStarted = true;
        await FlutterRingtonePlayer().playAlarm(
          volume: 1,
          looping: false,
          asAlarm: true,
        );
      }
    } catch (_) {}
  }

  Future<void> stopRinging() async {
    final session = ++_ringSessionId;
    _isRinging = false;
    _hapticTimer?.cancel();
    _hapticTimer = null;
    _chimeTimer?.cancel();
    _chimeTimer = null;
    if (!_isSafeRuntime) return;
    try {
      await _player?.stop();
    } catch (_) {}
    if (_supportsRingtonePlugin && _ringtoneStarted) {
      _ringtoneStarted = false;
      try {
        await FlutterRingtonePlayer().stop();
      } catch (_) {}
    }
    if (_ringSessionId == session) {
      unawaited(_restoreSystemAlarmVolume());
    }
  }

  AudioContext _alarmAudioContext({bool useMediaFallback = false}) {
    return AudioContext(
      android: AudioContextAndroid(
        // CRITICAL: isSpeakerphoneOn: true flips Android 12+ into
        // MODE_IN_COMMUNICATION which can mute AudioPlayer output.
        isSpeakerphoneOn: false,
        stayAwake: true,
        contentType: AndroidContentType.sonification,
        usageType: useMediaFallback
            ? AndroidUsageType.media
            : AndroidUsageType.alarm,
        audioFocus: AndroidAudioFocus.none,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: const {
          AVAudioSessionOptions.mixWithOthers,
        },
      ),
    );
  }

  Future<void> _playSystemAlarmFallback(int session) async {
    if (!_supportsRingtonePlugin || _ringSessionId != session || !_isRinging) {
      return;
    }
    try {
      _ringtoneStarted = true;
      await FlutterRingtonePlayer().playAlarm(
        volume: 1,
        looping: true,
        asAlarm: true,
      );
    } catch (_) {
      try {
        _ringtoneStarted = true;
        await FlutterRingtonePlayer().playNotification(
          volume: 1,
          looping: true,
          asAlarm: true,
        );
      } catch (_) {
        _ringtoneStarted = false;
      }
    }
  }

  Future<void> _boostSystemAlarmVolume() async {
    if (!Platform.isAndroid) return;
    try {
      final raw = await _volumeChannel.invokeMethod<Map<dynamic, dynamic>>(
        'boostAlarmVolumeMax',
      );
      if (raw == null) return;
      _savedAlarmVolume = (raw['previous'] as num?)?.toInt();
      _savedAlarmMax = (raw['max'] as num?)?.toInt();
    } catch (_) {}
  }

  Future<void> _restoreSystemAlarmVolume() async {
    if (!Platform.isAndroid) return;
    final prev = _savedAlarmVolume;
    final max = _savedAlarmMax;
    _savedAlarmVolume = null;
    _savedAlarmMax = null;
    if (prev == null) return;
    try {
      await _volumeChannel.invokeMethod<void>('restoreAlarmVolume', {
        'volume': prev,
        'max': max,
      });
    } catch (_) {}
  }

  Future<void> _pulseVibration(bool urgent) async {
    if (!_isSafeRuntime) return;
    try {
      if (urgent) {
        await HapticFeedback.heavyImpact();
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await HapticFeedback.heavyImpact();
      } else {
        await HapticFeedback.heavyImpact();
      }
    } catch (_) {}
  }

  void dispose() {
    _ringSessionId++;
    _isRinging = false;
    _hapticTimer?.cancel();
    _hapticTimer = null;
    _chimeTimer?.cancel();
    _chimeTimer = null;
    unawaited(_restoreSystemAlarmVolume());
    try {
      _player?.dispose();
    } catch (_) {}
    _player = null;
  }
}
