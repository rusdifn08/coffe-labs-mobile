import 'package:flutter/foundation.dart';

enum VoiceCommandMode {
  createRecipe,
  searchAnalyze,
}

class VoiceQuotaInfo {
  final String tier;
  final int dailyLimit;
  final int usedToday;
  final int remainingToday;

  const VoiceQuotaInfo({
    this.tier = 'Trial',
    this.dailyLimit = 3,
    this.usedToday = 0,
    this.remainingToday = 3,
  });

  factory VoiceQuotaInfo.fromJson(Map<String, dynamic> j) => VoiceQuotaInfo(
        tier: (j['tier'] ?? 'Trial').toString(),
        dailyLimit: (j['daily_limit'] as num?)?.toInt() ?? 3,
        usedToday: (j['used_today'] as num?)?.toInt() ?? 0,
        remainingToday: (j['remaining_today'] as num?)?.toInt() ?? 3,
      );
}

class VoicePourStepDraft {
  final int stepNum;
  final String title;
  final int startSec;
  final int endSec;
  final int durationSec;
  final double pourMl;
  final double cumulativeMl;
  final String technique;
  final String instructionId;

  const VoicePourStepDraft({
    required this.stepNum,
    required this.title,
    required this.startSec,
    required this.endSec,
    required this.durationSec,
    required this.pourMl,
    required this.cumulativeMl,
    required this.technique,
    required this.instructionId,
  });

  factory VoicePourStepDraft.fromJson(Map<String, dynamic> j) {
    final start = (j['start_sec'] as num?)?.toInt() ?? 0;
    final end = (j['end_sec'] as num?)?.toInt() ?? (start + 30);
    return VoicePourStepDraft(
      stepNum: (j['step_num'] as num?)?.toInt() ?? 1,
      title: (j['title'] ?? 'Tuangan').toString(),
      startSec: start,
      endSec: end,
      durationSec: (j['duration_sec'] as num?)?.toInt() ?? (end - start).clamp(5, 86400),
      pourMl: (j['pour_ml'] as num?)?.toDouble() ?? 0,
      cumulativeMl: (j['cumulative_ml'] as num?)?.toDouble() ?? 0,
      technique: (j['technique'] ?? 'Spiral Pour').toString(),
      instructionId: (j['instruction_id'] ?? '').toString(),
    );
  }

  VoicePourStepDraft copyWith({
    int? stepNum,
    String? title,
    int? startSec,
    int? endSec,
    int? durationSec,
    double? pourMl,
    double? cumulativeMl,
    String? technique,
    String? instructionId,
  }) =>
      VoicePourStepDraft(
        stepNum: stepNum ?? this.stepNum,
        title: title ?? this.title,
        startSec: startSec ?? this.startSec,
        endSec: endSec ?? this.endSec,
        durationSec: durationSec ?? this.durationSec,
        pourMl: pourMl ?? this.pourMl,
        cumulativeMl: cumulativeMl ?? this.cumulativeMl,
        technique: technique ?? this.technique,
        instructionId: instructionId ?? this.instructionId,
      );

  Map<String, dynamic> toBackendJson() => {
        'step_num': stepNum,
        'title': title,
        'start_sec': startSec,
        'end_sec': endSec,
        'duration_sec': durationSec,
        'pour_ml': pourMl,
        'cumulative_ml': cumulativeMl,
        'technique': technique,
        'instruction_id': instructionId,
      };
}

class VoiceRecipeDraft {
  final String? sourceVoiceLogId;
  final String cleanedTranscript;
  final String title;
  final String methodId;
  final String methodDisplayName;
  final String archetype;
  final String beanName;
  final String beanOrigin;
  final String beanProcess;
  final List<String> tastingNotes;
  final double coffeeDoseG;
  final double waterTotalMl;
  final double iceGrams;
  final double brewRatio;
  final int primaryTempC;
  final int targetGrindMicrons;
  final String grindLabel;
  final int targetDurationSec;
  final List<VoicePourStepDraft> pourSteps;
  final String notes;
  final Set<String> assumedFields;
  final List<String> mathCorrectionsApplied;
  final String? translatedGrinderPill;
  final String sttProvider;
  final String llmProvider;
  final int totalLatencyMs;

  const VoiceRecipeDraft({
    this.sourceVoiceLogId,
    required this.cleanedTranscript,
    required this.title,
    required this.methodId,
    required this.methodDisplayName,
    required this.archetype,
    required this.beanName,
    required this.beanOrigin,
    required this.beanProcess,
    required this.tastingNotes,
    required this.coffeeDoseG,
    required this.waterTotalMl,
    this.iceGrams = 0,
    required this.brewRatio,
    required this.primaryTempC,
    required this.targetGrindMicrons,
    required this.grindLabel,
    required this.targetDurationSec,
    required this.pourSteps,
    required this.notes,
    this.assumedFields = const {},
    this.mathCorrectionsApplied = const [],
    this.translatedGrinderPill,
    this.sttProvider = 'Voice AI',
    this.llmProvider = 'Gemini / Groq AI',
    this.totalLatencyMs = 0,
  });

  factory VoiceRecipeDraft.fromJson(Map<String, dynamic> j) {
    final stepsRaw = (j['pour_steps'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => VoicePourStepDraft.fromJson(e.cast<String, dynamic>()))
        .toList();
    return VoiceRecipeDraft(
      sourceVoiceLogId: j['source_voice_log_id']?.toString(),
      cleanedTranscript: (j['cleaned_transcript'] ?? '').toString(),
      title: (j['title'] ?? 'Resep Suara AI').toString(),
      methodId: (j['method_id'] ?? 'hario_v60').toString(),
      methodDisplayName: (j['method_display_name'] ?? 'Hario V60').toString(),
      archetype: (j['archetype'] ?? 'POUR_OVER').toString(),
      beanName: (j['bean_name'] ?? 'Single Origin Pilihan').toString(),
      beanOrigin: (j['bean_origin'] ?? 'Indonesia').toString(),
      beanProcess: (j['bean_process'] ?? 'Washed').toString(),
      tastingNotes: (j['tasting_notes'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      coffeeDoseG: (j['coffee_dose_g'] as num?)?.toDouble() ?? 15,
      waterTotalMl: (j['water_total_ml'] as num?)?.toDouble() ?? 225,
      iceGrams: (j['ice_grams'] as num?)?.toDouble() ?? 0,
      brewRatio: (j['brew_ratio'] as num?)?.toDouble() ?? 15,
      primaryTempC: (j['primary_temp_c'] as num?)?.toInt() ?? 92,
      targetGrindMicrons: (j['target_grind_microns'] as num?)?.toInt() ?? 650,
      grindLabel: (j['grind_label'] ?? 'Medium-Fine').toString(),
      targetDurationSec: (j['target_duration_sec'] as num?)?.toInt() ?? 150,
      pourSteps: stepsRaw,
      notes: (j['notes'] ?? '').toString(),
      assumedFields: (j['assumed_fields'] as List? ?? const [])
          .map((e) => e.toString())
          .toSet(),
      mathCorrectionsApplied:
          (j['math_corrections_applied'] as List? ?? const [])
              .map((e) => e.toString())
              .toList(),
      translatedGrinderPill: j['translated_grinder_pill']?.toString(),
      sttProvider: (j['stt_provider'] ?? 'Voice AI').toString(),
      llmProvider: (j['llm_provider'] ?? 'Gemini / Groq AI').toString(),
      totalLatencyMs: (j['total_latency_ms'] as num?)?.toInt() ?? 0,
    );
  }

  VoiceRecipeDraft copyWith({
    String? title,
    String? methodId,
    String? methodDisplayName,
    String? beanName,
    double? coffeeDoseG,
    double? waterTotalMl,
    double? iceGrams,
    double? brewRatio,
    int? primaryTempC,
    int? targetGrindMicrons,
    String? grindLabel,
    int? targetDurationSec,
    List<VoicePourStepDraft>? pourSteps,
  }) =>
      VoiceRecipeDraft(
        sourceVoiceLogId: sourceVoiceLogId,
        cleanedTranscript: cleanedTranscript,
        title: title ?? this.title,
        methodId: methodId ?? this.methodId,
        methodDisplayName: methodDisplayName ?? this.methodDisplayName,
        archetype: archetype,
        beanName: beanName ?? this.beanName,
        beanOrigin: beanOrigin,
        beanProcess: beanProcess,
        tastingNotes: tastingNotes,
        coffeeDoseG: coffeeDoseG ?? this.coffeeDoseG,
        waterTotalMl: waterTotalMl ?? this.waterTotalMl,
        iceGrams: iceGrams ?? this.iceGrams,
        brewRatio: brewRatio ?? this.brewRatio,
        primaryTempC: primaryTempC ?? this.primaryTempC,
        targetGrindMicrons: targetGrindMicrons ?? this.targetGrindMicrons,
        grindLabel: grindLabel ?? this.grindLabel,
        targetDurationSec: targetDurationSec ?? this.targetDurationSec,
        pourSteps: pourSteps ?? this.pourSteps,
        notes: notes,
        assumedFields: assumedFields,
        mathCorrectionsApplied: mathCorrectionsApplied,
        translatedGrinderPill: translatedGrinderPill,
        sttProvider: sttProvider,
        llmProvider: llmProvider,
        totalLatencyMs: totalLatencyMs,
      );

  /// Recomputes cumulative ml, total duration & brew ratio after quick +/- edits.
  VoiceRecipeDraft recalculateSteps(List<VoicePourStepDraft> nextSteps) {
    double cum = 0;
    int prevEnd = 0;
    final rebuilt = <VoicePourStepDraft>[];
    for (var i = 0; i < nextSteps.length; i++) {
      final st = nextSteps[i];
      cum += st.pourMl;
      final dur = st.durationSec.clamp(5, 86400);
      final end = prevEnd + dur;
      rebuilt.add(
        st.copyWith(
          stepNum: i + 1,
          startSec: prevEnd,
          endSec: end,
          durationSec: dur,
          cumulativeMl: cum,
        ),
      );
      prevEnd = end;
    }
    final nextWater = cum > 0 ? cum : waterTotalMl;
    final nextRatio =
        coffeeDoseG > 0 ? ((nextWater + iceGrams) / coffeeDoseG) : brewRatio;
    return copyWith(
      pourSteps: rebuilt,
      waterTotalMl: nextWater,
      brewRatio: double.parse(nextRatio.toStringAsFixed(1)),
      targetDurationSec: prevEnd.clamp(15, 86400),
    );
  }

  String get editorCategory {
    if (methodId.contains('v60')) return 'V60';
    if (methodId.contains('japanese')) return 'Japanese';
    if (methodId.contains('kalita')) return 'Kalita';
    if (methodId.contains('origami')) return 'Origami';
    if (methodId.contains('aeropress')) return 'Aeropress';
    if (methodId.contains('espresso')) return 'Espresso';
    if (methodId.contains('cold_brew')) return 'Cold Brew';
    if (methodId.contains('switch')) return 'Hybrid';
    if (methodId.contains('french') || methodId.contains('clever')) return 'Immersion';
    return methodDisplayName;
  }

  Map<String, dynamic> toLegacyRecipeMap({String author = 'Voice AI Barista'}) {
    return {
      'title': title,
      'author': author,
      'beanName': '$beanName ($beanProcess • $beanOrigin)',
      'grindSize': '$grindLabel ($targetGrindMicrons µm)',
      'method': methodDisplayName,
      'category': editorCategory,
      'waterTempCelsius': primaryTempC,
      'coffeeWeightGrams': coffeeDoseG,
      'totalWaterWeightGrams': waterTotalMl.round(),
      'iceWeightGrams': iceGrams.round(),
      'tastingNotes': tastingNotes.join(', '),
      'totalTimeSeconds': targetDurationSec,
      'description': notes,
      'isCustom': true,
      'steps': pourSteps
          .map((s) => {
                'stepOrder': s.stepNum,
                'title': s.title,
                'durationSeconds': s.durationSec,
                'timeSeconds': s.durationSec,
                'waterAddedGrams': s.pourMl.round(),
                'waterGrams': s.pourMl.round(),
                'cumulativeWaterGrams': s.cumulativeMl.round(),
                'instruction': s.instructionId,
              })
          .toList(),
    };
  }
}

class VoiceSearchIntent {
  final String cleanedTranscript;
  final String? dominantFlavor;
  final List<String> beanKeywords;
  final List<String> processKeywords;
  final List<String> methodKeywords;
  final String? tempPreference;
  final String? strength;
  final int? maxDurationSec;
  final String summaryId;

  const VoiceSearchIntent({
    required this.cleanedTranscript,
    this.dominantFlavor,
    this.beanKeywords = const [],
    this.processKeywords = const [],
    this.methodKeywords = const [],
    this.tempPreference,
    this.strength,
    this.maxDurationSec,
    required this.summaryId,
  });

  factory VoiceSearchIntent.fromJson(Map<String, dynamic> j) =>
      VoiceSearchIntent(
        cleanedTranscript: (j['cleaned_transcript'] ?? '').toString(),
        dominantFlavor: j['dominant_flavor']?.toString(),
        beanKeywords: (j['bean_keywords'] as List? ?? const [])
            .map((e) => e.toString().toLowerCase())
            .toList(),
        processKeywords: (j['process_keywords'] as List? ?? const [])
            .map((e) => e.toString().toLowerCase())
            .toList(),
        methodKeywords: (j['method_keywords'] as List? ?? const [])
            .map((e) => e.toString().toLowerCase())
            .toList(),
        tempPreference: j['temp_preference']?.toString(),
        strength: j['strength']?.toString(),
        maxDurationSec: (j['max_duration_sec'] as num?)?.toInt(),
        summaryId: (j['summary_id'] ?? 'Hasil analisis seluruh resep').toString(),
      );
}

class VoiceCommandResponse {
  final String mode;
  final String cleanedTranscript;
  final VoiceRecipeDraft? draft;
  final VoiceSearchIntent? searchIntent;
  final VoiceQuotaInfo quota;
  final String sttProvider;
  final String llmProvider;
  final int totalLatencyMs;

  const VoiceCommandResponse({
    required this.mode,
    required this.cleanedTranscript,
    this.draft,
    this.searchIntent,
    required this.quota,
    required this.sttProvider,
    required this.llmProvider,
    required this.totalLatencyMs,
  });

  factory VoiceCommandResponse.fromJson(Map<String, dynamic> j) =>
      VoiceCommandResponse(
        mode: (j['mode'] ?? 'create').toString(),
        cleanedTranscript: (j['cleaned_transcript'] ?? '').toString(),
        draft: j['draft'] is Map
            ? VoiceRecipeDraft.fromJson(
                (j['draft'] as Map).cast<String, dynamic>(),
              )
            : null,
        searchIntent: j['search_intent'] is Map
            ? VoiceSearchIntent.fromJson(
                (j['search_intent'] as Map).cast<String, dynamic>(),
              )
            : null,
        quota: j['quota'] is Map
            ? VoiceQuotaInfo.fromJson(
                (j['quota'] as Map).cast<String, dynamic>(),
              )
            : const VoiceQuotaInfo(),
        sttProvider: (j['stt_provider'] ?? '').toString(),
        llmProvider: (j['llm_provider'] ?? '').toString(),
        totalLatencyMs: (j['total_latency_ms'] as num?)?.toInt() ?? 0,
      );
}

@immutable
class RecipeSensoryProfile {
  final int acidityScore;
  final int sweetnessScore;
  final int bodyScore;
  final int clarityScore;
  final int bitternessScore;
  final String dominantTrait;
  final String beanLabel;
  final String methodLabel;
  final bool isIced;
  final double brewRatio;
  final int totalSeconds;

  const RecipeSensoryProfile({
    required this.acidityScore,
    required this.sweetnessScore,
    required this.bodyScore,
    required this.clarityScore,
    required this.bitternessScore,
    required this.dominantTrait,
    required this.beanLabel,
    required this.methodLabel,
    required this.isIced,
    required this.brewRatio,
    required this.totalSeconds,
  });
}

class VoiceAnalyzedRecipeMatch {
  final Map<String, dynamic> recipe;
  final int scorePercent;
  final List<String> reasons;
  final RecipeSensoryProfile profile;

  const VoiceAnalyzedRecipeMatch({
    required this.recipe,
    required this.scorePercent,
    required this.reasons,
    required this.profile,
  });
}

class RecipeCatalogAnalyticsSummary {
  final int totalAnalyzed;
  final int matchedCount;
  final int highAcidityCount;
  final int highSweetnessCount;
  final int heavyBodyCount;
  final int cleanFloralCount;
  final List<MapEntry<String, int>> topBeans;
  final List<MapEntry<String, int>> topMethods;
  final double avgRatio;
  final double avgTempC;
  final int avgDurationSec;
  final String insightHeadline;
  final List<VoiceAnalyzedRecipeMatch> matches;

  const RecipeCatalogAnalyticsSummary({
    required this.totalAnalyzed,
    required this.matchedCount,
    required this.highAcidityCount,
    required this.highSweetnessCount,
    required this.heavyBodyCount,
    required this.cleanFloralCount,
    required this.topBeans,
    required this.topMethods,
    required this.avgRatio,
    required this.avgTempC,
    required this.avgDurationSec,
    required this.insightHeadline,
    required this.matches,
  });
}
