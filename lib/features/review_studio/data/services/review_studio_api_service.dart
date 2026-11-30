import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/user_scoped_storage.dart';
import '../../domain/review_studio_models.dart';

final reviewStudioApiProvider = Provider<ReviewStudioApiService>((ref) {
  return ReviewStudioApiService(ref.watch(dioClientProvider));
});

class ReviewStudioApiService {
  static const String _localCacheBaseKey = 'coffeehub_review_studio_cards_v1';
  final Dio _dio;

  ReviewStudioApiService(this._dio);

  Future<ResolvedGooglePlace> resolveMapsLink(
    String mapsUrl, {
    String? placeNameHint,
  }) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/api/v1/review-studio/resolve-maps-link',
      data: {
        'maps_url': mapsUrl.trim(),
        if (placeNameHint != null && placeNameHint.trim().isNotEmpty)
          'place_name_hint': placeNameHint.trim(),
      },
    );
    final raw = resp.data?['data'];
    if (raw is Map<String, dynamic>) {
      return ResolvedGooglePlace.fromJson(raw);
    }
    if (raw is Map) {
      return ResolvedGooglePlace.fromJson(Map<String, dynamic>.from(raw));
    }
    throw Exception('Respons resolver Google Review tidak valid.');
  }

  Future<List<ReviewStudioCardConfig>> listCards() async {
    try {
      final resp =
          await _dio.get<Map<String, dynamic>>('/api/v1/review-studio/cards');
      final list = resp.data?['data'] as List<dynamic>? ?? const [];
      final remote = list
          .whereType<Map>()
          .map((e) => ReviewStudioCardConfig.fromJson(
              Map<String, dynamic>.from(e)))
          .toList();
      await saveLocalCards(remote);
      return remote;
    } catch (_) {
      return loadLocalCards();
    }
  }

  Future<ReviewStudioCardConfig> saveCard(ReviewStudioCardConfig draft) async {
    final existingId = draft.id?.trim() ?? '';
    final Response<Map<String, dynamic>> resp;
    if (existingId.isNotEmpty) {
      resp = await _dio.put<Map<String, dynamic>>(
        '/api/v1/review-studio/cards/$existingId',
        data: draft.toCreatePayload(),
      );
    } else {
      resp = await _dio.post<Map<String, dynamic>>(
        '/api/v1/review-studio/cards',
        data: draft.toCreatePayload(),
      );
    }
    final raw = resp.data?['data'];
    if (raw is Map) {
      return ReviewStudioCardConfig.fromJson(Map<String, dynamic>.from(raw));
    }
    return draft;
  }

  Future<void> deleteCard(String cardId) async {
    await _dio.delete<Map<String, dynamic>>(
      '/api/v1/review-studio/cards/$cardId',
    );
  }

  Future<ReviewCardScanAnalytics?> fetchAnalytics(String cardId) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      '/api/v1/review-studio/cards/$cardId/analytics',
    );
    final raw = resp.data?['data'];
    if (raw is Map) {
      return ReviewCardScanAnalytics.fromJson(Map<String, dynamic>.from(raw));
    }
    return null;
  }

  Future<List<ReviewStudioCardConfig>> loadLocalCards() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await UserScopedStorage.scopedKeyAsync(
        _localCacheBaseKey,
        prefs: prefs,
      );
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = json.decode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((e) =>
              ReviewStudioCardConfig.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveLocalCards(List<ReviewStudioCardConfig> cards) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = await UserScopedStorage.scopedKeyAsync(
        _localCacheBaseKey,
        prefs: prefs,
      );
      await prefs.setString(
        key,
        json.encode([for (final c in cards) c.toStorageJson()]),
      );
    } catch (_) {}
  }
}
