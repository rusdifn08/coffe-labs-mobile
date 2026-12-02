import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/dio_client.dart';
import '../domain/waiter_call_models.dart';

final waiterCallApiServiceProvider = Provider<WaiterCallApiService>((ref) {
  return WaiterCallApiService(ref.watch(dioClientProvider));
});

class WaiterCallApiService {
  final Dio _dio;
  WaiterCallApiService(this._dio);

  Future<List<WaiterCallItem>> listActiveCalls() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/waiter-call/business/active-calls',
    );
    final raw = res.data?['data'] as List? ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => WaiterCallItem.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Future<WaiterCallItem> acknowledgeCall(
    String callId, {
    String? quickReplyMessage,
    String? staffName,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/waiter-call/$callId/ack',
      data: {
        'quick_reply_message': ?quickReplyMessage,
        'staff_name': ?staffName,
      },
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return WaiterCallItem.fromJson(data);
  }

  Future<WaiterCallItem> resolveCall(String callId) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/waiter-call/$callId/resolve',
      data: const {},
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return WaiterCallItem.fromJson(data);
  }

  Future<WaiterCallItem> triggerTestRing({String? seatId}) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/v1/waiter-call/business/test-ring',
      data: {'seat_id': ?seatId},
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return WaiterCallItem.fromJson(data);
  }

  Future<WaiterCallSettings> getSettings() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/waiter-call/business/settings',
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return WaiterCallSettings.fromJson(data);
  }

  Future<WaiterCallSettings> updateSettings(WaiterCallSettings settings) async {
    final res = await _dio.put<Map<String, dynamic>>(
      '/api/v1/waiter-call/business/settings',
      data: settings.toUpdateJson(),
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return WaiterCallSettings.fromJson(data);
  }

  Future<WaiterSlaAnalytics> getAnalytics() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/v1/waiter-call/business/analytics',
    );
    final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return WaiterSlaAnalytics.fromJson(data);
  }

  Future<Uri?> resolveWsUri() async {
    final base = await AuthAndRefreshInterceptor.resolveActiveBaseUrl();
    final token = await _ensureFreshAccessToken(base);
    if (token == null || token.trim().isEmpty) return null;

    final wsBase = base.startsWith('https://')
        ? base.replaceFirst('https://', 'wss://')
        : base.replaceFirst('http://', 'ws://');
    return Uri.parse(
      '$wsBase/api/v1/waiter-call/business/ws?token=${Uri.encodeQueryComponent(token)}',
    );
  }

  Future<String?> _ensureFreshAccessToken(String baseUrl) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final primary = prefs.getString('coffeehub_auth_token_v1')?.trim();
      final legacy = prefs.getString('coffeehub_auth_jwt_token')?.trim();
      final token = (primary != null &&
              primary.isNotEmpty &&
              !primary.startsWith('demo_business_jwt_token') &&
              !primary.startsWith('session_token_'))
          ? primary
          : (legacy != null &&
                  legacy.isNotEmpty &&
                  !legacy.startsWith('demo_business_jwt_token') &&
                  !legacy.startsWith('session_token_'))
              ? legacy
              : null;
      if (token == null || token.trim().isEmpty) return null;

      if (_isJwtExpiringSoon(token)) {
        final refreshed = await AuthAndRefreshInterceptor.refreshAccessToken(
          baseUrlOverride: baseUrl,
        );
        if (refreshed != null && refreshed.isNotEmpty) {
          return refreshed;
        }
        // If token is already past hard expiry and cannot be refreshed, avoid spamming WS 401.
        if (isTokenExpired(token)) {
          return null;
        }
      }
      return token.trim();
    } catch (_) {
      return null;
    }
  }

  static bool isTokenExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final normalized = base64Url.normalize(parts[1]);
      final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (decoded is! Map) return false;
      final exp = (decoded['exp'] as num?)?.toInt();
      if (exp == null) return false;
      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return exp <= nowSec;
    } catch (_) {
      return false;
    }
  }

  bool _isJwtExpiringSoon(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final normalized = base64Url.normalize(parts[1]);
      final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (decoded is! Map) return false;
      final exp = (decoded['exp'] as num?)?.toInt();
      if (exp == null) return false;
      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return exp <= nowSec + 60;
    } catch (_) {
      return false;
    }
  }
}
