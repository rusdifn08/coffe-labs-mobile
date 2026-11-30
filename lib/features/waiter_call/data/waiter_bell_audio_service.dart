import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

class WaiterBellAudioService {
  WaiterBellAudioService();

  AudioPlayer? _player;
  Timer? _hapticTimer;
  bool _isRinging = false;

  bool get _isSafeRuntime =>
      !kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST');

  bool get isRinging => _isRinging;

  Future<void> startRinging({bool urgent = false}) async {
    if (_isRinging || !_isSafeRuntime) return;
    _isRinging = true;

    unawaited(_pulseVibration(urgent));
    _hapticTimer?.cancel();
    _hapticTimer = Timer.periodic(
      Duration(milliseconds: urgent ? 1100 : 1650),
      (_) => unawaited(_pulseVibration(urgent)),
    );

    try {
      _player ??= AudioPlayer();
      await _player!.setReleaseMode(ReleaseMode.loop);
      await _player!.setVolume(urgent ? 1.0 : 0.88);
      try {
        await _player!.play(AssetSource('audio/waiter_bell_chime.wav'));
      } catch (_) {
        try {
          // Graceful fallback to base-APK bundled chime if Shorebird OTA delivered without asset diff
          await _player!.play(AssetSource('audio/enjoy.wav'));
        } catch (_) {
          await FlutterRingtonePlayer().playNotification();
        }
      }
    } catch (_) {
      try {
        await FlutterRingtonePlayer().playNotification();
      } catch (_) {}
    }
  }

  Future<void> playSinglePreviewBell() async {
    if (!_isSafeRuntime) return;
    unawaited(HapticFeedback.mediumImpact().catchError((_) {}));
    try {
      _player ??= AudioPlayer();
      await _player!.setReleaseMode(ReleaseMode.stop);
      await _player!.setVolume(0.9);
      try {
        await _player!.play(AssetSource('audio/waiter_bell_chime.wav'));
      } catch (_) {
        try {
          await _player!.play(AssetSource('audio/enjoy.wav'));
        } catch (_) {
          await FlutterRingtonePlayer().playNotification();
        }
      }
    } catch (_) {}
  }

  Future<void> stopRinging() async {
    _isRinging = false;
    _hapticTimer?.cancel();
    _hapticTimer = null;
    if (!_isSafeRuntime) return;
    try {
      await _player?.stop();
    } catch (_) {}
    try {
      await FlutterRingtonePlayer().stop();
    } catch (_) {}
  }

  Future<void> _pulseVibration(bool urgent) async {
    if (!_isSafeRuntime) return;
    try {
      if (urgent) {
        await HapticFeedback.heavyImpact();
        await Future<void>.delayed(const Duration(milliseconds: 140));
        await HapticFeedback.heavyImpact();
      } else {
        await HapticFeedback.mediumImpact();
      }
    } catch (_) {}
  }

  void dispose() {
    _hapticTimer?.cancel();
    _hapticTimer = null;
    try {
      _player?.dispose();
    } catch (_) {}
    _player = null;
  }
}
