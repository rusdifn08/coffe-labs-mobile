import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../domain/voice_recipe_models.dart';

final voiceRecipeApiServiceProvider = Provider<VoiceRecipeApiService>((ref) {
  return VoiceRecipeApiService(ref.watch(dioClientProvider));
});

class VoiceRecipeApiService {
  final Dio _dio;
  VoiceRecipeApiService(this._dio);

  Future<VoiceQuotaInfo> getQuota() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/recipes/voice-quota',
    );
    final data =
        (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return VoiceQuotaInfo.fromJson(data);
  }

  Future<VoiceCommandResponse> parseAudioFile({
    required File audioFile,
    required double durationSec,
    String mode = 'auto',
  }) async {
    final form = FormData.fromMap({
      'audio': await MultipartFile.fromFile(
        audioFile.path,
        filename: 'voice_cmd.m4a',
      ),
      'duration_sec': durationSec.toStringAsFixed(2),
      'mode': mode,
    });
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/recipes/voice-parse',
      data: form,
      options: Options(
        receiveTimeout: const Duration(seconds: 25),
        sendTimeout: const Duration(seconds: 15),
      ),
    );
    final data =
        (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return VoiceCommandResponse.fromJson(data);
  }

  Future<VoiceCommandResponse> parseTextCommand({
    required String transcript,
    String mode = 'auto',
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/recipes/voice-parse-text',
      data: {
        'transcript': transcript.trim(),
        'mode': mode,
      },
      options: Options(receiveTimeout: const Duration(seconds: 15)),
    );
    final data =
        (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return VoiceCommandResponse.fromJson(data);
  }

  Future<void> savePersonalRecipe(
    VoiceRecipeDraft draft, {
    bool wasEditedByUser = false,
  }) async {
    await _dio.post<Map<String, dynamic>>(
      '/api/v1/recipes/personal',
      data: {
        'source_voice_log_id': draft.sourceVoiceLogId,
        'title': draft.title,
        'method_id': draft.methodId,
        'method_display_name': draft.methodDisplayName,
        'archetype': draft.archetype,
        'bean_name': draft.beanName,
        'bean_origin': draft.beanOrigin,
        'bean_process': draft.beanProcess,
        'coffee_dose_g': draft.coffeeDoseG,
        'water_total_ml': draft.waterTotalMl,
        'ice_grams': draft.iceGrams,
        'brew_ratio': draft.brewRatio,
        'primary_temp_c': draft.primaryTempC,
        'target_grind_microns': draft.targetGrindMicrons,
        'grind_label': draft.grindLabel,
        'target_duration_sec': draft.targetDurationSec,
        'pour_steps': draft.pourSteps.map((e) => e.toBackendJson()).toList(),
        'notes': draft.notes,
        'was_edited_by_user': wasEditedByUser,
      },
    );
  }
}
