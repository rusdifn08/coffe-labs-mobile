import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class VoiceRecordingResult {
  final File? file;
  final double durationSec;
  final String? errorMessage;
  final bool recorderUnavailable;

  const VoiceRecordingResult({
    this.file,
    this.durationSec = 0,
    this.errorMessage,
    this.recorderUnavailable = false,
  });
}

/// Perekam suara ultra-ringan AAC-LC 16kHz Mono 28kbps dengan proteksi durasi min 2.5s
/// & anti-hening (-48 dBFS) serta pembersihan file temporer segera setelah upload.
class VoiceAudioRecorderService {
  static const double minDurationSec = 2.5;
  static const double maxDurationSec = 60.0;
  static const double silenceThresholdDb = -48.0;

  AudioRecorder? _recorder;
  StreamSubscription<Amplitude>? _ampSub;
  Timer? _elapsedTimer;
  String? _activePath;
  DateTime? _startedAt;
  final List<double> _recentRmsDb = [];

  final ValueNotifier<List<double>> waveformLevels =
      ValueNotifier<List<double>>(List<double>.filled(28, 0.12));
  final ValueNotifier<double> elapsedSeconds = ValueNotifier<double>(0);

  bool _isRecording = false;
  bool get isRecording => _isRecording;

  Future<bool> startRecording({VoidCallback? onMaxDurationReached}) async {
    if (_isRecording) return false;
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) {
      return false;
    }

    try {
      _recorder ??= AudioRecorder();
      final hasPerm = await _recorder!.hasPermission();
      if (!hasPerm) return false;

      final dir = await getTemporaryDirectory();
      final fileName =
          'voice_recipe_${DateTime.now().millisecondsSinceEpoch}.m4a';
      final targetPath = '${dir.path}${Platform.pathSeparator}$fileName';

      const cfg = RecordConfig(
        encoder: AudioEncoder.aacLc,
        sampleRate: 16000,
        numChannels: 1,
        bitRate: 28000,
      );

      _recentRmsDb.clear();
      waveformLevels.value = List<double>.filled(28, 0.14);
      elapsedSeconds.value = 0;

      await _recorder!.start(cfg, path: targetPath);
      _activePath = targetPath;
      _startedAt = DateTime.now();
      _isRecording = true;

      _ampSub?.cancel();
      _ampSub = _recorder!
          .onAmplitudeChanged(const Duration(milliseconds: 60))
          .listen((amp) {
        _recentRmsDb.add(amp.current);
        final normalized = ((amp.current + 54.0) / 50.0).clamp(0.10, 1.0);
        final next = [...waveformLevels.value.skip(1), normalized];
        waveformLevels.value = next;
      });

      _elapsedTimer?.cancel();
      _elapsedTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
        if (!_isRecording || _startedAt == null) return;
        final sec =
            DateTime.now().difference(_startedAt!).inMilliseconds / 1000.0;
        elapsedSeconds.value = sec;
        if (sec >= maxDurationSec && onMaxDurationReached != null) {
          onMaxDurationReached();
        }
      });
      return true;
    } on MissingPluginException {
      _cleanupTimers();
      _isRecording = false;
      return false;
    } catch (_) {
      _cleanupTimers();
      _isRecording = false;
      return false;
    }
  }

  Future<VoiceRecordingResult> stopRecording({bool discard = false}) async {
    _cleanupTimers();
    if (!_isRecording) {
      return const VoiceRecordingResult(errorMessage: 'Tidak sedang merekam.');
    }
    _isRecording = false;
    final dur = _startedAt == null
        ? elapsedSeconds.value
        : DateTime.now().difference(_startedAt!).inMilliseconds / 1000.0;
    String? path;
    try {
      path = await _recorder?.stop() ?? _activePath;
    } catch (_) {
      path = _activePath;
    }
    _activePath = null;

    if (discard || path == null || path.isEmpty) {
      await deleteFileQuietly(path);
      return const VoiceRecordingResult();
    }

    if (dur < minDurationSec) {
      await deleteFileQuietly(path);
      return const VoiceRecordingResult(
        errorMessage:
            'Rekaman terlalu singkat (< 2,5 detik). Ucapkan resep lengkap dalam 1 rekaman.',
      );
    }

    if (_recentRmsDb.isNotEmpty) {
      final peak = _recentRmsDb.reduce((a, b) => a > b ? a : b);
      if (peak < silenceThresholdDb) {
        await deleteFileQuietly(path);
        return const VoiceRecordingResult(
          errorMessage:
              'Suara tidak terdengar jelas di mikrofon. Coba dekatkan suara atau gunakan ketik/dikte.',
        );
      }
    }

    return VoiceRecordingResult(file: File(path), durationSec: dur);
  }

  static Future<void> deleteFileQuietly(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  void _cleanupTimers() {
    _ampSub?.cancel();
    _ampSub = null;
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
  }

  void dispose() {
    _cleanupTimers();
    try {
      _recorder?.dispose();
    } catch (_) {}
    waveformLevels.dispose();
    elapsedSeconds.dispose();
  }
}
