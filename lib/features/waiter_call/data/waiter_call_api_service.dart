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
      var token = prefs.getString('coffeehub_auth_token_v1') ??
          prefs.getString('coffeehub_auth_jwt_token');
      if (token == null || token.trim().isEmpty) return null;

      if (_isJwtExpiringSoon(token)) {
        final refreshToken = prefs.getString('coffeehub_refresh_token_v1');
        if (refreshToken != null && refreshToken.trim().isNotEmpty) {
          try {
            final refreshDio = Dio(BaseOptions(baseUrl: baseUrl));
            final resp = await refreshDio.post<dynamic>(
              '/api/auth/refresh',
              data: {'refresh_token': refreshToken},
            );
            if (resp.statusCode == 200 && resp.data is Map) {
              final nextToken = (resp.data as Map)['token']?.toString();
              if (nextToken != null && nextToken.trim().isNotEmpty) {
                token = nextToken.trim();
                await prefs.setString('coffeehub_auth_token_v1', token);
                await prefs.setString('coffeehub_auth_jwt_token', token);
              }
            }
          } catch (_) {}
        }
      }
      return token;
    } catch (_) {
      return null;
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
