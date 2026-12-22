import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'backend_endpoint_manager.dart';
import 'isolate_json_transformer.dart';

part 'dio_client.g.dart';

/// Representasi exception jaringan terstruktur untuk memetakan status HTTP dan kegagalan koneksi.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? endpoint;

  const ApiException({
    required this.message,
    this.statusCode,
    this.endpoint,
  });

  @override
  String toString() => message;
}

/// Interceptor Otentikasi & Resolusi Base URL Dinamis:
/// 1. Menyuntikkan header `Authorization: Bearer <jwt>` secara otomatis.
/// 2. Mendukung override Base URL dari pengaturan lokal (SharedPreferences).
/// 3. Menangani error 401 Unauthorized dengan percobaan refresh JWT otomatis (`/api/auth/refresh`).
class AuthAndRefreshInterceptor extends QueuedInterceptor {
  static const String _authTokenKey = 'coffeehub_auth_token_v1';
  static const String _legacyJwtKey = 'coffeehub_auth_jwt_token';
  static const String _refreshTokenKey = 'coffeehub_refresh_token_v1';
  static const String defaultBaseUrl =
      BackendEndpointManager.defaultProductionUrl;

  final Dio _dio;

  AuthAndRefreshInterceptor(this._dio);

  static Future<String?>? _refreshInFlight;

  /// Menormalisasi URL server tersimpan via [BackendEndpointManager].
  static String normalizeBaseUrl(String? savedUrl) =>
      BackendEndpointManager.normalizeBaseUrl(savedUrl);

  /// Resolusi Base URL aktif dari [BackendEndpointManager] (Multi-CDN + Auto-Failover).
  static Future<String> resolveActiveBaseUrl() =>
      BackendEndpointManager.instance.getActiveBaseUrl();

  /// Serialized single-flight refresh token rotation shared by Dio & WebSocket callers.
  static Future<String?> refreshAccessToken({String? baseUrlOverride}) {
    final existing = _refreshInFlight;
    if (existing != null) return existing;
    final future = _performRefreshAccessToken(baseUrlOverride: baseUrlOverride);
    _refreshInFlight = future;
    future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
    return future;
  }

  static Future<String?> _performRefreshAccessToken({
    String? baseUrlOverride,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString(_refreshTokenKey)?.trim();
      if (refreshToken == null || refreshToken.isEmpty) return null;

      final baseUrl = (baseUrlOverride != null && baseUrlOverride.trim().isNotEmpty)
          ? baseUrlOverride.trim()
          : await resolveActiveBaseUrl();
      final refreshDio = Dio(BaseOptions(baseUrl: baseUrl));
      final refreshResponse = await refreshDio.post<dynamic>(
        '/api/auth/refresh',
        data: {'refresh_token': refreshToken},
      );

      if (refreshResponse.statusCode == 200 && refreshResponse.data is Map) {
        final raw = refreshResponse.data as Map;
        final nested = raw['data'] is Map ? raw['data'] as Map : null;
        final newToken =
            (raw['token'] ?? nested?['token'])?.toString().trim();
        final newRefreshToken =
            (raw['refresh_token'] ?? nested?['refresh_token'])
                ?.toString()
                .trim();

        if (newToken != null && newToken.isNotEmpty) {
          await prefs.setString(_authTokenKey, newToken);
          await prefs.setString(_legacyJwtKey, newToken);
          if (newRefreshToken != null && newRefreshToken.isNotEmpty) {
            await prefs.setString(_refreshTokenKey, newRefreshToken);
          }
          return newToken;
        }
      }
    } catch (_) {}
    return null;
  }

  Future<String> _resolveBaseUrl() => resolveActiveBaseUrl();

  static bool _isPlaceholderToken(String? token) {
    if (token == null) return true;
    final t = token.trim();
    if (t.isEmpty) return true;
    return t.startsWith('demo_business_jwt_token') ||
        t.startsWith('session_token_') ||
        t == 'null' ||
        t == 'undefined';
  }

  Future<String?> _getAccessToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final primary = prefs.getString(_authTokenKey)?.trim();
      if (primary != null && !_isPlaceholderToken(primary)) {
        return primary;
      }
      final legacy = prefs.getString(_legacyJwtKey)?.trim();
      if (legacy != null && !_isPlaceholderToken(legacy)) {
        return legacy;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final baseUrl = await _resolveBaseUrl();
    options.baseUrl = baseUrl;

    final token = await _getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers['Accept'] = 'application/json';
    options.headers['Content-Type'] = 'application/json';

    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    // Mendukung petunjuk migrasi server zero-downtime melalui header respons
    final migrationHint = response.headers.value('x-caffeelabs-api-base') ??
        response.headers.value('x-coffeelabs-api-base');
    if (migrationHint != null && migrationHint.trim().isNotEmpty) {
      unawaited(
        BackendEndpointManager.instance.applyServerMigrationHint(migrationHint),
      );
    }
    handler.next(response);
  }

  bool _shouldTriggerEndpointFailover(DioException err) {
    final statusCode = err.response?.statusCode;
    if (statusCode == 502 || statusCode == 503 || statusCode == 504) {
      return true;
    }
    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.connectionError ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.unknown;
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;
    final isAuthEndpoint = path.contains('/api/auth/login') ||
        path.contains('/api/auth/register') ||
        path.contains('/api/auth/refresh');

    // 1. Automatic Zero-Downtime Endpoint Failover (Railway -> VPS / Fallback)
    if (_shouldTriggerEndpointFailover(err) &&
        err.requestOptions.extra['failover_retried'] != true) {
      final failedUrl = err.requestOptions.baseUrl.isNotEmpty
          ? err.requestOptions.baseUrl
          : await _resolveBaseUrl();
      final replacementUrl = await BackendEndpointManager.instance
          .failoverOnTransportError(failedUrl: failedUrl);
      if (replacementUrl != null && replacementUrl != failedUrl) {
        try {
          final retryOptions = err.requestOptions;
          retryOptions.extra['failover_retried'] = true;
          retryOptions.baseUrl = replacementUrl;
          final failoverResponse = await _dio.fetch(retryOptions);
          return handler.resolve(failoverResponse);
        } catch (_) {
          // Lanjutkan ke error handler jika retry di endpoint baru juga gagal
        }
      }
    }

    // 2. Backoff sopan untuk HTTP 429 Too Many Requests (tanpa fallback localhost!)
    if (statusCode == 429 && err.requestOptions.extra['retried_429'] != true) {
      final retryOptions = err.requestOptions;
      retryOptions.extra['retried_429'] = true;
      try {
        await Future.delayed(const Duration(seconds: 2));
        retryOptions.baseUrl = await _resolveBaseUrl();
        final retryResponse = await _dio.fetch(retryOptions);
        return handler.resolve(retryResponse);
      } catch (_) {}
    }

    if (statusCode == 401 &&
        !isAuthEndpoint &&
        err.requestOptions.extra['retried_401'] != true) {
      final newToken = await refreshAccessToken();
      if (newToken != null && newToken.isNotEmpty) {
        try {
          final retryOptions = err.requestOptions;
          retryOptions.extra['retried_401'] = true;
          retryOptions.headers['Authorization'] = 'Bearer $newToken';
          final clonedResponse = await _dio.fetch(retryOptions);
          return handler.resolve(clonedResponse);
        } catch (_) {
          // Lanjutkan ke global error mapper jika retry gagal
        }
      }
    }

    handler.next(err);
  }
}

/// Interceptor Pemetaan Error Global (401, 403, 404, 500, Timeout) & Logging Diagnostik.
class GlobalErrorAndLoggingInterceptor extends Interceptor {
  static const List<String> _silentPathFragments = [
    '/monitoring/heartbeat',
    '/monitoring/telemetry',
    '/system/control-snapshot',
  ];

  static bool shouldSilenceLogs(RequestOptions options) {
    if (options.extra['silentTelemetry'] == true ||
        options.extra['silentLog'] == true) {
      return true;
    }
    final path = options.uri.path.isNotEmpty ? options.uri.path : options.path;
    for (final fragment in _silentPathFragments) {
      if (path.contains(fragment)) return true;
    }
    return false;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode && !shouldSilenceLogs(options)) {
      debugPrint('🌐 [DIO REQ] ${options.method} ${options.uri}');
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode && !shouldSilenceLogs(response.requestOptions)) {
      debugPrint('✅ [DIO RES] ${response.statusCode} ${response.requestOptions.uri}');
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode && !shouldSilenceLogs(err.requestOptions)) {
      debugPrint('❌ [DIO ERR] ${err.response?.statusCode ?? err.type} ${err.requestOptions.uri}: ${err.message}');
    }
    handler.next(err);
  }

  /// Utilitas pemetaan DioException ke [ApiException] yang bersih untuk lapisan Repository/UI.
  static ApiException mapDioException(DioException e) {
    final statusCode = e.response?.statusCode;
    final endpoint = e.requestOptions.path;
    final data = e.response?.data;

    String? serverMessage;
    if (data is Map) {
      serverMessage = data['message']?.toString() ?? data['error']?.toString();
    } else if (data is String && data.trim().isNotEmpty) {
      serverMessage = data.trim();
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: serverMessage ??
              'Koneksi timeout ke server backend Railway. Silakan coba sesaat lagi.',
          statusCode: statusCode ?? 408,
          endpoint: endpoint,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          message: 'Tidak ada koneksi internet ke Rust backend.',
          statusCode: 503,
          endpoint: endpoint,
        );
      default:
        break;
    }

    if (statusCode == 401) {
      return ApiException(
        message: serverMessage ?? 'Sesi otentikasi tidak valid atau berakhir (401).',
        statusCode: 401,
        endpoint: endpoint,
      );
    } else if (statusCode == 403) {
      return ApiException(
        message: serverMessage ?? 'Akses ditolak oleh kebijakan keamanan server (403).',
        statusCode: 403,
        endpoint: endpoint,
      );
    } else if (statusCode == 404) {
      return ApiException(
        message: serverMessage ?? 'Layanan endpoint belum aktif pada server backend (404).',
        statusCode: 404,
        endpoint: endpoint,
      );
    } else if (statusCode != null && statusCode >= 500) {
      return ApiException(
        message: serverMessage ?? 'Terjadi gangguan internal pada server Rust ($statusCode).',
        statusCode: statusCode,
        endpoint: endpoint,
      );
    }

    return ApiException(
      message: serverMessage ?? e.message ?? 'Gagal menghubungi server backend.',
      statusCode: statusCode,
      endpoint: endpoint,
    );
  }
}

/// Provider Dependency Injection Singleton-like untuk [Dio] dengan konfigurasi penuh Interceptor.
@Riverpod(keepAlive: true)
Dio dioClient(Ref ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AuthAndRefreshInterceptor.defaultBaseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 20),
      responseType: ResponseType.json,
    ),
  );

  dio.transformer = IsolateJsonTransformer();

  dio.interceptors.addAll([
    AuthAndRefreshInterceptor(dio),
    GlobalErrorAndLoggingInterceptor(),
  ]);

  return dio;
}
