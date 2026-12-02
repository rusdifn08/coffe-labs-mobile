import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/api_service.dart';
import '../../../recipes/controllers/recipe_list_controller.dart';
import '../../data/services/recipe_catalog_analyzer_service.dart';
import '../../data/services/voice_audio_recorder_service.dart';
import '../../data/services/voice_recipe_api_service.dart';
import '../../domain/voice_recipe_models.dart';

class VoiceRecipeState {
  final VoiceCommandMode mode;
  final bool isRecording;
  final bool isProcessing;
  final bool isSaving;
  final String processingStageLabel;
  final VoiceQuotaInfo quota;
  final String? lastTranscript;
  final VoiceRecipeDraft? draft;
  final RecipeCatalogAnalyticsSummary? catalogAnalysis;
  final String? errorMessage;
  final String? successNotice;
  final bool wasEditedByUser;
  final bool nativeRecorderAvailable;

  const VoiceRecipeState({
    this.mode = VoiceCommandMode.createRecipe,
    this.isRecording = false,
    this.isProcessing = false,
    this.isSaving = false,
    this.processingStageLabel = '',
    this.quota = const VoiceQuotaInfo(),
    this.lastTranscript,
    this.draft,
    this.catalogAnalysis,
    this.errorMessage,
    this.successNotice,
    this.wasEditedByUser = false,
    this.nativeRecorderAvailable = true,
  });

  VoiceRecipeState copyWith({
    VoiceCommandMode? mode,
    bool? isRecording,
    bool? isProcessing,
    bool? isSaving,
    String? processingStageLabel,
    VoiceQuotaInfo? quota,
    String? lastTranscript,
    VoiceRecipeDraft? draft,
    bool clearDraft = false,
    RecipeCatalogAnalyticsSummary? catalogAnalysis,
    bool clearAnalysis = false,
    String? errorMessage,
    bool clearError = false,
    String? successNotice,
    bool clearNotice = false,
    bool? wasEditedByUser,
    bool? nativeRecorderAvailable,
  }) {
    return VoiceRecipeState(
      mode: mode ?? this.mode,
      isRecording: isRecording ?? this.isRecording,
      isProcessing: isProcessing ?? this.isProcessing,
      isSaving: isSaving ?? this.isSaving,
      processingStageLabel: processingStageLabel ?? this.processingStageLabel,
      quota: quota ?? this.quota,
      lastTranscript: lastTranscript ?? this.lastTranscript,
      draft: clearDraft ? null : (draft ?? this.draft),
      catalogAnalysis:
          clearAnalysis ? null : (catalogAnalysis ?? this.catalogAnalysis),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successNotice: clearNotice ? null : (successNotice ?? this.successNotice),
      wasEditedByUser: wasEditedByUser ?? this.wasEditedByUser,
      nativeRecorderAvailable:
          nativeRecorderAvailable ?? this.nativeRecorderAvailable,
    );
  }
}

final voiceRecipeControllerProvider =
    NotifierProvider<VoiceRecipeNotifier, VoiceRecipeState>(
  VoiceRecipeNotifier.new,
);

class VoiceRecipeNotifier extends Notifier<VoiceRecipeState> {
  final VoiceAudioRecorderService recorder = VoiceAudioRecorderService();
  bool _disposed = false;

  bool get _isTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  VoiceRecipeState build() {
    ref.onDispose(() {
      _disposed = true;
      recorder.dispose();
    });
    return const VoiceRecipeState();
  }

  Future<void> initialize({VoiceCommandMode? initialMode}) async {
    state = state.copyWith(
      mode: initialMode ?? state.mode,
      clearError: true,
      clearNotice: true,
    );
    if (state.mode == VoiceCommandMode.searchAnalyze &&
        state.catalogAnalysis == null) {
      await runCatalogAnalysis('');
    }
    if (_isTestEnv) return;
    try {
      final quota = await ref.read(voiceRecipeApiServiceProvider).getQuota();
      if (!_disposed) {
        state = state.copyWith(quota: quota);
      }
    } catch (_) {}
  }

  void setMode(VoiceCommandMode mode) {
    state = state.copyWith(mode: mode, clearError: true, clearNotice: true);
    if (mode == VoiceCommandMode.searchAnalyze && state.catalogAnalysis == null) {
      unawaited(runCatalogAnalysis(state.lastTranscript ?? ''));
    }
  }

  Future<void> startRecording() async {
    state = state.copyWith(clearError: true, clearNotice: true);
    final started = await recorder.startRecording(
      onMaxDurationReached: () => unawaited(stopAndProcessRecording()),
    );
    if (!started) {
      state = state.copyWith(
        isRecording: false,
        nativeRecorderAvailable: false,
        errorMessage:
            'Rekam mic langsung membutuhkan build APK terbaru atau izin mikrofon. Gunakan kolom perintah suara / dikte keyboard di bawah — 100% fitur AI tetap berjalan penuh!',
      );
      return;
    }
    state = state.copyWith(isRecording: true, nativeRecorderAvailable: true);
  }

  Future<void> cancelRecording() async {
    await recorder.stopRecording(discard: true);
    state = state.copyWith(isRecording: false, clearError: true);
  }

  Future<void> stopAndProcessRecording() async {
    final res = await recorder.stopRecording(discard: false);
    state = state.copyWith(isRecording: false);
    if (res.errorMessage != null) {
      state = state.copyWith(errorMessage: res.errorMessage);
      return;
    }
    final file = res.file;
    if (file == null) return;

    state = state.copyWith(
      isProcessing: true,
      processingStageLabel: '1/2 Mengenali suara & istilah kopi...',
      clearError: true,
      clearNotice: true,
    );

    try {
      final modeStr = state.mode == VoiceCommandMode.searchAnalyze
          ? 'search'
          : 'auto';
      final future = ref.read(voiceRecipeApiServiceProvider).parseAudioFile(
            audioFile: file,
            durationSec: res.durationSec,
            mode: modeStr,
          );
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 900)).then((_) {
          if (!_disposed && state.isProcessing) {
            state = state.copyWith(
              processingStageLabel:
                  '2/2 Menyusun langkah & menghitung rasio presisi...',
            );
          }
        }),
      );
      final parsed = await future;
      await _applyCommandResponse(parsed);
    } catch (e) {
      state = state.copyWith(
        isProcessing: false,
        processingStageLabel: '',
        errorMessage:
            'Gagal memproses audio di server ($e). Coba ketik/dikte perintah teks di bawah.',
      );
    } finally {
      unawaited(VoiceAudioRecorderService.deleteFileQuietly(file.path));
    }
  }

  Future<void> submitTextCommand(String rawTranscript) async {
    final text = rawTranscript.trim();
    if (text.length < 3) {
      state = state.copyWith(
        errorMessage: 'Tuliskan atau ucapkan minimal 3 karakter perintah kopi.',
      );
      return;
    }
    state = state.copyWith(
      isProcessing: true,
      processingStageLabel: '1/2 Menganalisis perintah & istilah kopi...',
      clearError: true,
      clearNotice: true,
    );

    final modeStr =
        state.mode == VoiceCommandMode.searchAnalyze ? 'search' : 'auto';
    if (!_isTestEnv) {
      try {
        final future =
            ref.read(voiceRecipeApiServiceProvider).parseTextCommand(
                  transcript: text,
                  mode: modeStr,
                );
        unawaited(
          Future<void>.delayed(const Duration(milliseconds: 450)).then((_) {
            if (!_disposed && state.isProcessing) {
              state = state.copyWith(
                processingStageLabel:
                    '2/2 Menghitung rasio & menganalisis katalog resep...',
              );
            }
          }),
        );
        final resp = await future;
        await _applyCommandResponse(resp);
        return;
      } catch (_) {}
    }

    // Deterministic offline / fallback path when server unreachable or in unit tests
    final looksLikeSearch = state.mode == VoiceCommandMode.searchAnalyze ||
        _detectLocalSearch(text);
    if (looksLikeSearch) {
      await runCatalogAnalysis(text);
      state = state.copyWith(
        isProcessing: false,
        processingStageLabel: '',
        lastTranscript: text,
      );
    } else {
      final draft = _buildLocalFallbackDraft(text);
      state = state.copyWith(
        mode: VoiceCommandMode.createRecipe,
        isProcessing: false,
        processingStageLabel: '',
        lastTranscript: text,
        draft: draft,
        wasEditedByUser: false,
      );
    }
  }

  Future<void> _applyCommandResponse(VoiceCommandResponse resp) async {
    if (_disposed) return;
    if (resp.mode == 'search' || resp.searchIntent != null) {
      state = state.copyWith(
        mode: VoiceCommandMode.searchAnalyze,
        quota: resp.quota,
        lastTranscript: resp.cleanedTranscript,
      );
      await runCatalogAnalysis(
        resp.cleanedTranscript,
        serverIntent: resp.searchIntent,
      );
      state = state.copyWith(isProcessing: false, processingStageLabel: '');
    } else {
      state = state.copyWith(
        mode: VoiceCommandMode.createRecipe,
        quota: resp.quota,
        lastTranscript: resp.cleanedTranscript,
        draft: resp.draft,
        wasEditedByUser: false,
        isProcessing: false,
        processingStageLabel: '',
      );
    }
  }

  Future<void> runCatalogAnalysis(
    String transcript, {
    VoiceSearchIntent? serverIntent,
  }) async {
    List<dynamic> recipes =
        ref.read(recipeListControllerProvider).value ?? const [];
    if (recipes.isEmpty) {
      try {
        recipes = await ApiService.getRecipes();
      } catch (_) {}
    }
    final summary = RecipeCatalogAnalyzerService.analyzeAndMatch(
      rawRecipes: recipes,
      transcript: transcript,
      serverIntent: serverIntent,
    );
    if (!_disposed) {
      state = state.copyWith(
        catalogAnalysis: summary,
        lastTranscript: transcript.isEmpty ? state.lastTranscript : transcript,
      );
    }
  }

  void adjustDose(double deltaG) {
    final d = state.draft;
    if (d == null) return;
    final nextDose = ((d.coffeeDoseG + deltaG).clamp(5.0, 250.0) * 2).round() / 2.0;
    final nextRatio = nextDose > 0 ? ((d.waterTotalMl + d.iceGrams) / nextDose) : d.brewRatio;
    state = state.copyWith(
      wasEditedByUser: true,
      draft: d.copyWith(
        coffeeDoseG: nextDose,
        brewRatio: double.parse(nextRatio.toStringAsFixed(1)),
      ),
    );
  }

  void adjustTemp(int deltaC) {
    final d = state.draft;
    if (d == null) return;
    state = state.copyWith(
      wasEditedByUser: true,
      draft: d.copyWith(primaryTempC: (d.primaryTempC + deltaC).clamp(4, 100)),
    );
  }

  void adjustStepWater(int idx, double deltaMl) {
    final d = state.draft;
    if (d == null || idx < 0 || idx >= d.pourSteps.length) return;
    final steps = [...d.pourSteps];
    final nextVal = (steps[idx].pourMl + deltaMl).clamp(0.0, 2500.0);
    steps[idx] = steps[idx].copyWith(pourMl: nextVal);
    state = state.copyWith(
      wasEditedByUser: true,
      draft: d.recalculateSteps(steps),
    );
  }

  void adjustStepDuration(int idx, int deltaSec) {
    final d = state.draft;
    if (d == null || idx < 0 || idx >= d.pourSteps.length) return;
    final steps = [...d.pourSteps];
    final nextDur = (steps[idx].durationSec + deltaSec).clamp(5, 86400);
    steps[idx] = steps[idx].copyWith(durationSec: nextDur);
    state = state.copyWith(
      wasEditedByUser: true,
      draft: d.recalculateSteps(steps),
    );
  }

  void updateDraftTitle(String title) {
    final d = state.draft;
    if (d == null || title.trim().isEmpty) return;
    state = state.copyWith(
      wasEditedByUser: true,
      draft: d.copyWith(title: title.trim()),
    );
  }

  Future<bool> saveDraftToMyRecipes() async {
    final d = state.draft;
    if (d == null) return false;
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      await ApiService.createRecipe(d.toLegacyRecipeMap());
      ref.read(recipeListControllerProvider.notifier).refreshRecipes();
      if (!_isTestEnv) {
        unawaited(
          ref
              .read(voiceRecipeApiServiceProvider)
              .savePersonalRecipe(d, wasEditedByUser: state.wasEditedByUser)
              .catchError((_) {}),
        );
      }
      state = state.copyWith(
        isSaving: false,
        successNotice: 'Resep "${d.title}" tersimpan ke Resep Custom Anda!',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Gagal menyimpan resep: $e',
      );
      return false;
    }
  }

  static bool _detectLocalSearch(String raw) {
    final low = raw.toLowerCase();
    return low.contains('cari') ||
        low.contains('analisis') ||
        low.contains('analisa') ||
        low.contains('dominan') ||
        low.contains('rekomendasi') ||
        low.contains('yang pakai') ||
        low.contains('yang pake');
  }

  static VoiceRecipeDraft _buildLocalFallbackDraft(String raw) {
    final low = raw.toLowerCase();
    final isEspresso = low.contains('espresso');
    final isIced = low.contains('japanese') || low.contains('es ') || low.contains('iced');
    final isCold = low.contains('cold brew');
    final methodId = isEspresso
        ? 'espresso'
        : (isCold ? 'cold_brew' : (isIced ? 'japanese_iced' : 'hario_v60'));
    final methodName = isEspresso
        ? 'Espresso'
        : (isCold ? 'Cold Brew' : (isIced ? 'Japanese Iced' : 'Hario V60'));
    final doseMatch = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:gram|gr|g\b)').firstMatch(low);
    final dose = doseMatch != null
        ? (double.tryParse(doseMatch.group(1)!.replaceAll(',', '.')) ?? 15.0)
        : (isEspresso ? 18.0 : 15.0);
    final ratioMatch = RegExp(r'1\s*(?:banding|:)\s*(\d+(?:[.,]\d+)?)').firstMatch(low);
    final ratio = ratioMatch != null
        ? (double.tryParse(ratioMatch.group(1)!.replaceAll(',', '.')) ?? 15.0)
        : (isEspresso ? 2.0 : 15.0);
    final tempMatch = RegExp(r'(\d{2})\s*(?:derajat|°c|c\b)').firstMatch(low);
    final assumed = <String>{};
    final temp = tempMatch != null
        ? int.tryParse(tempMatch.group(1)!) ?? 90
        : (assumed.add('primary_temp_c') ? (low.contains('wine') ? 90 : 92) : 92);
    assumed.add('target_grind_microns');

    final totalWater = (dose * ratio).round().toDouble();
    final bloom = (dose * 3).clamp(30.0, totalWater * 0.35).round().toDouble();
    final mid = ((totalWater - bloom) * 0.55).round().toDouble();
    final fin = (totalWater - bloom - mid).clamp(0.0, 2000.0);
    final bean = low.contains('gayo wine')
        ? 'Aceh Gayo Wine'
        : (low.contains('malabar')
            ? 'Java Malabar'
            : (low.contains('ethiopia') ? 'Ethiopia Guji' : 'Aceh Gayo Specialty'));
    final proc = bean.contains('Wine') ? 'Wine Process' : 'Washed';

    return VoiceRecipeDraft(
      cleanedTranscript: raw,
      title: '$methodName • $bean',
      methodId: methodId,
      methodDisplayName: methodName,
      archetype: isEspresso ? 'ESPRESSO' : (isCold ? 'COLD_BREW' : 'POUR_OVER'),
      beanName: bean,
      beanOrigin: 'Indonesia',
      beanProcess: proc,
      tastingNotes: bean.contains('Wine')
          ? const ['Berry', 'Winey', 'Sweet Finish']
          : const ['Citrus', 'Floral', 'Balanced'],
      coffeeDoseG: dose,
      waterTotalMl: totalWater,
      iceGrams: isIced ? 90 : 0,
      brewRatio: ratio,
      primaryTempC: temp,
      targetGrindMicrons: isEspresso ? 280 : 650,
      grindLabel: isEspresso ? 'Fine' : 'Medium-Fine',
      targetDurationSec: isEspresso ? 28 : 150,
      pourSteps: isEspresso
          ? [
              VoicePourStepDraft(
                stepNum: 1,
                title: 'Ekstraksi 9-Bar',
                startSec: 0,
                endSec: 28,
                durationSec: 28,
                pourMl: totalWater,
                cumulativeMl: totalWater,
                technique: '9 Bar Espresso',
                instructionId:
                    'Ekstrak ${dose.toStringAsFixed(0)}g kopi di 9 bar selama 28 detik hingga ${totalWater.toStringAsFixed(0)} ml.',
              ),
            ]
          : [
              VoicePourStepDraft(
                stepNum: 1,
                title: 'Blooming',
                startSec: 0,
                endSec: 40,
                durationSec: 40,
                pourMl: bloom,
                cumulativeMl: bloom,
                technique: 'Spiral Pour',
                instructionId:
                    'Basahi merata ${bloom.toStringAsFixed(0)} ml selama 40 detik.',
              ),
              VoicePourStepDraft(
                stepNum: 2,
                title: 'Tuangan Kedua',
                startSec: 40,
                endSec: 85,
                durationSec: 45,
                pourMl: mid,
                cumulativeMl: bloom + mid,
                technique: 'Circular Pour',
                instructionId:
                    'Tuang perlahan ${mid.toStringAsFixed(0)} ml hingga ${(bloom + mid).toStringAsFixed(0)} ml.',
              ),
              VoicePourStepDraft(
                stepNum: 3,
                title: 'Tuangan Akhir & Drawdown',
                startSec: 85,
                endSec: 150,
                durationSec: 65,
                pourMl: fin,
                cumulativeMl: totalWater,
                technique: 'Center Pour',
                instructionId:
                    'Selesaikan ${fin.toStringAsFixed(0)} ml hingga total ${totalWater.toStringAsFixed(0)} ml selesai 02:30.',
              ),
            ],
      notes: 'Resep otomatis dari perintah: "$raw"',
      assumedFields: assumed,
    );
  }
}
