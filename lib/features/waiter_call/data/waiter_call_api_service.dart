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
    String? token;
    try {
      final prefs = await SharedPreferences.getInstance();
      token = prefs.getString('coffeehub_auth_token_v1') ??
          prefs.getString('coffeehub_auth_jwt_token');
    } catch (_) {}
    if (token == null || token.trim().isEmpty) return null;

    final wsBase = base.startsWith('https://')
        ? base.replaceFirst('https://', 'wss://')
        : base.replaceFirst('http://', 'ws://');
    return Uri.parse(
      '$wsBase/api/v1/waiter-call/business/ws?token=${Uri.encodeQueryComponent(token)}',
    );
  }
}
