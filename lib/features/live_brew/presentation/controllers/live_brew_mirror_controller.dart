import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/subscription_service.dart';
import '../../../admin_control/controllers/system_control_sync_controller.dart';
import '../../../admin_control/models/admin_control_models.dart';
import '../../data/live_brew_v2_api_service.dart';
import '../../domain/live_brew_mirror_models.dart';
import '../../domain/services/ntp_synced_timer_engine.dart';
import '../../domain/services/smart_brew_template_engine.dart';
import '../../domain/table_order_models.dart';

class IncomingLiveReaction {
  final int id;
  final String kind;
  final DateTime receivedAt;

  const IncomingLiveReaction({
    required this.id,
    required this.kind,
    required this.receivedAt,
  });

  String get emoji {
    switch (kind.toLowerCase().trim()) {
      case 'coffee':
        return '☕';
      case 'fire':
        return '🔥';
      case 'heart':
        return '❤️';
      case 'clap':
      default:
        return '👏';
    }
  }
}

class LiveBrewMirrorState {
  final LiveSessionMirrorSnapshot? activeSession;
  final BusinessBrandingModel? branding;
  final List<CafeSeatModel> seats;
  final String? selectedSeatId;
  final bool isBusinessUser;
  final bool canBroadcastLiveBrew;
  final String userTier;
  final bool isAdminUser;
  final bool isAuthenticated;
  final bool requiresAuthRelogin;
  final bool isStartingSession;
  final bool isLoadingBusiness;
  final bool isSavingBranding;
  final bool isGeneratingSeats;
  final bool isWsConnected;
  final int clockOffsetMs;
  final List<IncomingLiveReaction> recentReactions;

  /// Scoped error messages so Studio Meja errors never pollute the Siarkan tab.
  final String? broadcastError;
  final String? studioError;

  // Table Orders & KDS + Draft Workspace Setup State
  final List<TableLiveOrderModel> tableOrders;
  final bool isLoadingOrders;
  final bool isMutatingOrder;
  final String? ordersError;
  final Map<String, dynamic>? draftRecipe;
  final Map<String, dynamic>? baseDraftRecipe;
  final SmartBrewTemplateProfile smartTemplateProfile;
  final Map<String, dynamic>? draftBean;
  final String draftCustomerName;
  final String? selectedOrderItemId;
  final bool isSeatPickerExpanded;
  final List<String> recentScannedTargets;
  final CafeSeatOccupancy postLiveOccupancy;

  const LiveBrewMirrorState({
    this.activeSession,
    this.branding,
    this.seats = const [],
    this.selectedSeatId,
    this.isBusinessUser = false,
    this.canBroadcastLiveBrew = true,
    this.userTier = 'free',
    this.isAdminUser = false,
    this.isAuthenticated = true,
    this.requiresAuthRelogin = false,
    this.isStartingSession = false,
    this.isLoadingBusiness = false,
    this.isSavingBranding = false,
    this.isGeneratingSeats = false,
    this.isWsConnected = false,
    this.clockOffsetMs = 0,
    this.recentReactions = const [],
    this.broadcastError,
    this.studioError,
    this.tableOrders = const [],
    this.isLoadingOrders = false,
    this.isMutatingOrder = false,
    this.ordersError,
    this.draftRecipe,
    this.baseDraftRecipe,
    this.smartTemplateProfile = SmartBrewTemplateProfile.original,
    this.draftBean,
    this.draftCustomerName = 'Tamu Slow Bar',
    this.selectedOrderItemId,
    this.isSeatPickerExpanded = true,
    this.recentScannedTargets = const [],
    this.postLiveOccupancy = CafeSeatOccupancy.terisi,
  });

  /// Backwards-compatible getter.
  String? get errorMessage => broadcastError ?? studioError;

  int get activeProcessingItemsCount {
    var total = 0;
    for (final ord in tableOrders) {
      total += ord.processingCount;
    }
    return total;
  }

  LiveBrewMirrorState copyWith({
    LiveSessionMirrorSnapshot? activeSession,
    bool clearSession = false,
    BusinessBrandingModel? branding,
    List<CafeSeatModel>? seats,
    String? selectedSeatId,
    bool clearSelectedSeat = false,
    bool? isBusinessUser,
    bool? canBroadcastLiveBrew,
    String? userTier,
    bool? isAdminUser,
    bool? isAuthenticated,
    bool? requiresAuthRelogin,
    bool? isStartingSession,
    bool? isLoadingBusiness,
    bool? isSavingBranding,
    bool? isGeneratingSeats,
    bool? isWsConnected,
    int? clockOffsetMs,
    List<IncomingLiveReaction>? recentReactions,
    String? broadcastError,
    bool clearBroadcastError = false,
    String? studioError,
    bool clearStudioError = false,
    bool clearAllErrors = false,
    List<TableLiveOrderModel>? tableOrders,
    bool? isLoadingOrders,
    bool? isMutatingOrder,
    String? ordersError,
    bool clearOrdersError = false,
    Map<String, dynamic>? draftRecipe,
    Map<String, dynamic>? baseDraftRecipe,
    SmartBrewTemplateProfile? smartTemplateProfile,
    Map<String, dynamic>? draftBean,
    String? draftCustomerName,
    String? selectedOrderItemId,
    bool clearSelectedOrderItem = false,
    bool? isSeatPickerExpanded,
    List<String>? recentScannedTargets,
    CafeSeatOccupancy? postLiveOccupancy,
  }) {
    return LiveBrewMirrorState(
      activeSession: clearSession ? null : (activeSession ?? this.activeSession),
      branding: branding ?? this.branding,
      seats: seats ?? this.seats,
      selectedSeatId: clearSelectedSeat ? null : (selectedSeatId ?? this.selectedSeatId),
      isBusinessUser: isBusinessUser ?? this.isBusinessUser,
      canBroadcastLiveBrew: canBroadcastLiveBrew ?? this.canBroadcastLiveBrew,
      userTier: userTier ?? this.userTier,
      isAdminUser: isAdminUser ?? this.isAdminUser,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      requiresAuthRelogin: requiresAuthRelogin ?? this.requiresAuthRelogin,
      isStartingSession: isStartingSession ?? this.isStartingSession,
      isLoadingBusiness: isLoadingBusiness ?? this.isLoadingBusiness,
      isSavingBranding: isSavingBranding ?? this.isSavingBranding,
      isGeneratingSeats: isGeneratingSeats ?? this.isGeneratingSeats,
      isWsConnected: isWsConnected ?? this.isWsConnected,
      clockOffsetMs: clockOffsetMs ?? this.clockOffsetMs,
      recentReactions: clearSession
          ? const []
          : (recentReactions ?? this.recentReactions),
      broadcastError: (clearBroadcastError || clearAllErrors)
          ? null
          : (broadcastError ?? this.broadcastError),
      studioError: (clearStudioError || clearAllErrors)
          ? null
          : (studioError ?? this.studioError),
      tableOrders: tableOrders ?? this.tableOrders,
      isLoadingOrders: isLoadingOrders ?? this.isLoadingOrders,
      isMutatingOrder: isMutatingOrder ?? this.isMutatingOrder,
      ordersError: (clearOrdersError || clearAllErrors)
          ? null
          : (ordersError ?? this.ordersError),
      draftRecipe: draftRecipe ?? this.draftRecipe,
      baseDraftRecipe: baseDraftRecipe ?? this.baseDraftRecipe,
      smartTemplateProfile: smartTemplateProfile ?? this.smartTemplateProfile,
      draftBean: draftBean ?? this.draftBean,
      draftCustomerName: draftCustomerName ?? this.draftCustomerName,
      selectedOrderItemId: clearSelectedOrderItem
          ? null
          : (selectedOrderItemId ?? this.selectedOrderItemId),
      isSeatPickerExpanded: isSeatPickerExpanded ?? this.isSeatPickerExpanded,
      recentScannedTargets: recentScannedTargets ?? this.recentScannedTargets,
      postLiveOccupancy: postLiveOccupancy ?? this.postLiveOccupancy,
    );
  }
}

final liveBrewMirrorProvider =
    NotifierProvider<LiveBrewMirrorController, LiveBrewMirrorState>(
  LiveBrewMirrorController.new,
);

class LiveBrewMirrorController extends Notifier<LiveBrewMirrorState> {
  static const String _seatOccupancyKey = 'live_brew_seat_occupancy_map_v1';
  static const String _postLiveOccupancyKey = 'live_brew_post_live_occupancy_v1';
  final NtpSyncedTimerEngine timerEngine = NtpSyncedTimerEngine();
  final Set<String> _endedSessionIds = <String>{};
  WebSocketChannel? _ws;
  StreamSubscription? _wsSub;

  Future<void> _loadPostLiveOccupancy() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_postLiveOccupancyKey);
      if (raw != null && raw.trim().isNotEmpty) {
        state = state.copyWith(
          postLiveOccupancy: CafeSeatOccupancy.fromApi(raw),
        );
      }
    } catch (_) {}
  }

  Future<void> setPostLiveOccupancy(CafeSeatOccupancy next) async {
    state = state.copyWith(postLiveOccupancy: next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_postLiveOccupancyKey, next.apiValue);
    } catch (_) {}
  }

  Future<Map<String, CafeSeatOccupancy>> _loadOccupancyOverrides() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_seatOccupancyKey);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(k, CafeSeatOccupancy.fromApi(v?.toString())),
      );
    } catch (_) {
      return const {};
    }
  }

  Future<List<CafeSeatModel>> _applyOccupancyOverrides(
    List<CafeSeatModel> rawSeats,
  ) async {
    final overrides = await _loadOccupancyOverrides();
    if (overrides.isEmpty && _endedSessionIds.isEmpty) return rawSeats;
    return rawSeats.map((s) {
      final sid = s.activeLiveSessionId?.trim();
      final isEnded = sid != null && _endedSessionIds.contains(sid);
      final occ = overrides[s.id];
      if (!isEnded && occ == null) return s;
      return s.copyWith(
        clearActiveLiveSession: isEnded,
        manualOccupancy: occ,
      );
    }).toList();
  }

  Future<void> _saveOccupancyOverrideToPrefs(
    String seatId,
    CafeSeatOccupancy? occupancy,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = Map<String, CafeSeatOccupancy>.from(
        await _loadOccupancyOverrides(),
      );
      if (occupancy == null) {
        map.remove(seatId);
      } else {
        map[seatId] = occupancy;
      }
      await prefs.setString(
        _seatOccupancyKey,
        jsonEncode(map.map((k, v) => MapEntry(k, v.apiValue))),
      );
    } catch (_) {}
  }

  Future<void> setSeatOccupancy({
    required String seatId,
    CafeSeatOccupancy? occupancy,
  }) async {
    String? clearedSessionId;
    final updated = state.seats.map((s) {
      if (s.id != seatId) return s;
      if (s.isLiveBrewingActive) {
        clearedSessionId = s.activeLiveSessionId?.trim();
      }
      return occupancy == null
          ? s.copyWith(
              clearManualOccupancy: true,
              clearActiveLiveSession: true,
            )
          : s.copyWith(
              manualOccupancy: occupancy,
              clearActiveLiveSession: true,
            );
    }).toList();

    final closedSessionId = clearedSessionId;
    if (closedSessionId != null && closedSessionId.isNotEmpty) {
      _endedSessionIds.add(closedSessionId);
    }
    final clearedActiveSession = closedSessionId != null &&
        state.activeSession?.sessionId == closedSessionId;
    if (clearedActiveSession) {
      await _closeSocket();
      timerEngine.reset();
    }
    state = state.copyWith(
      seats: updated,
      clearSession: clearedActiveSession,
      isWsConnected: clearedActiveSession ? false : null,
    );

    await _saveOccupancyOverrideToPrefs(seatId, occupancy);
    if (closedSessionId != null && closedSessionId.isNotEmpty && !_isTestEnv) {
      unawaited(_api.endRealMirrorSession(closedSessionId));
    }
  }
  Timer? _wsReconnectTimer;
  Timer? _wsKeepAliveTimer;
  DateTime? _lastTelemetryPushAt;
  int _reactionSeq = 0;

  bool get _isTestEnv => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  LiveBrewMirrorState build() {
    void onAuthChanged() {
      if (!_isTestEnv) {
        unawaited(loadBusinessStudio());
      }
    }

    AuthService.changeNotifier.addListener(onAuthChanged);
    ref.onDispose(() {
      AuthService.changeNotifier.removeListener(onAuthChanged);
      _closeSocket();
      timerEngine.stopForRebuild();
    });
    ref.listen<LiveBrewAccessConfig>(liveBrewControlProvider, (_, next) {
      final canB = next.canBroadcast(
        userTier: state.userTier,
        isAdmin: state.isAdminUser,
      );
      final canS = next.canUseTableStudio(
        userTier: state.userTier,
        isAdmin: state.isAdminUser,
      );
      final studioOpened = canS && !state.isBusinessUser;
      state = state.copyWith(
        canBroadcastLiveBrew: canB,
        isBusinessUser: canS,
      );
      if (studioOpened) {
        unawaited(loadBusinessStudio());
      }
    });
    Future.microtask(loadBusinessStudio);
    return const LiveBrewMirrorState();
  }

  LiveBrewV2ApiService get _api => ref.read(liveBrewV2ApiProvider);

  /// Maps raw Dio/network exceptions into clean, actionable Indonesian user copy.
  static ({String message, bool isAuthExpired}) mapFriendlyError(
    Object error, {
    required String fallback,
  }) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final mapped = GlobalErrorAndLoggingInterceptor.mapDioException(error);
      if (status == 401) {
        return (
          message:
              'Sesi login Anda belum aktif atau sudah berakhir. Silakan login ulang di menu Profil agar Live Brew & QR meja dapat tersimpan ke server.',
          isAuthExpired: true,
        );
      }
      if (status == 403) {
        final serverMsg = (mapped.message.trim().isNotEmpty &&
                !mapped.message.contains('DioException'))
            ? mapped.message
            : 'Hak akses fitur Live Brew / Studio Meja saat ini dibatasi oleh konfigurasi tier Admin Coffee Labs.';
        return (
          message: serverMsg,
          isAuthExpired: false,
        );
      }
      if (status == 409) {
        return (
          message:
              'Slug URL kafe tersebut sudah digunakan kafe lain. Gunakan nama slug yang berbeda.',
          isAuthExpired: false,
        );
      }
      if (status == 400 || status == 422) {
        return (message: mapped.message, isAuthExpired: false);
      }
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return (
          message:
              'Tidak dapat terhubung ke server Coffee Labs. Periksa koneksi internet Anda lalu coba lagi.',
          isAuthExpired: false,
        );
      }
      return (message: mapped.message, isAuthExpired: false);
    }
    return (message: fallback, isAuthExpired: false);
  }

  Future<void> loadBusinessStudio() async {
    await _loadRecentScannedTargets();
    await _loadPostLiveOccupancy();
    state = state.copyWith(isLoadingBusiness: true, clearStudioError: true);
    try {
      final token = await AuthService.getToken();
      final user = await AuthService.getCurrentUser();
      final hasToken = token != null && token.trim().isNotEmpty;
      final bool isAdmin = user?.isAdmin ?? false;
      String resolvedTier = 'free';
      if (user != null) {
        if (user.isBusiness || user.username.toLowerCase() == 'bisnis123') {
          resolvedTier = 'business';
        } else if (user.tier.trim().isNotEmpty) {
          resolvedTier = LiveBrewAccessConfig.normalizeTier(user.tier);
        }
      } else {
        if (await SubscriptionService.isBusiness()) {
          resolvedTier = 'business';
        } else if (await SubscriptionService.isProOrBusiness()) {
          resolvedTier = 'pro';
        }
      }

      final lbCfg = ref.read(liveBrewControlProvider);
      final canB = lbCfg.canBroadcast(userTier: resolvedTier, isAdmin: isAdmin);
      final isBiz = lbCfg.canUseTableStudio(userTier: resolvedTier, isAdmin: isAdmin);

      if (!hasToken) {
        state = state.copyWith(
          isAuthenticated: false,
          requiresAuthRelogin: true,
          isBusinessUser: isBiz,
          canBroadcastLiveBrew: canB,
          userTier: resolvedTier,
          isAdminUser: isAdmin,
          isLoadingBusiness: false,
        );
        return;
      }

      if (!isBiz) {
        state = state.copyWith(
          isAuthenticated: true,
          requiresAuthRelogin: false,
          isBusinessUser: false,
          canBroadcastLiveBrew: canB,
          userTier: resolvedTier,
          isAdminUser: isAdmin,
          isLoadingBusiness: false,
        );
        return;
      }

      try {
        final ws = await _api.getBusinessWorkspace();
        final mergedSeats = await _applyOccupancyOverrides(ws.seats);
        state = state.copyWith(
          isAuthenticated: true,
          requiresAuthRelogin: false,
          isBusinessUser: true,
          canBroadcastLiveBrew: canB,
          userTier: resolvedTier,
          isAdminUser: isAdmin,
          branding: ws.branding,
          seats: mergedSeats,
          tableOrders: ws.activeOrders,
          isLoadingBusiness: false,
        );
      } on DioException catch (e) {
        if (e.response?.statusCode == 404) {
          final branding = await _api.getMyBranding();
          final rawSeats = await _api.listMySeats();
          final seats = await _applyOccupancyOverrides(rawSeats);
          state = state.copyWith(
            isAuthenticated: true,
            requiresAuthRelogin: false,
            isBusinessUser: true,
            canBroadcastLiveBrew: canB,
            userTier: resolvedTier,
            isAdminUser: isAdmin,
            branding: branding,
            seats: seats,
            isLoadingBusiness: false,
          );
        } else {
          rethrow;
        }
      }
    } catch (e) {
      final mapped = mapFriendlyError(
        e,
        fallback: 'Gagal memuat konfigurasi Studio Meja.',
      );
      state = state.copyWith(
        isLoadingBusiness: false,
        requiresAuthRelogin: mapped.isAuthExpired,
        isAuthenticated: !mapped.isAuthExpired,
        studioError: mapped.isAuthExpired ? mapped.message : null,
      );
    }
  }

  void selectSeatForBroadcast(String? seatId) {
    state = state.copyWith(
      selectedSeatId: seatId,
      clearSelectedSeat: seatId == null,
    );
  }

  void clearErrors() {
    state = state.copyWith(clearAllErrors: true);
  }

  Future<bool> startRealSession({
    String? seatId,
    String? posOrderId,
    String? posOrderNumber,
    String? customerName,
    String? methodId,
    String? methodName,
    String? recipeTitle,
    Map<String, dynamic>? recipeSnapshot,
    Map<String, dynamic>? beanSnapshot,
    bool? initialTimerRunning,
    int? initialElapsedMs,
    int? initialStepIndex,
    double? initialTempC,
    double? initialWeightG,
  }) async {
    state = state.copyWith(isStartingSession: true, clearBroadcastError: true);
    try {
      final token = await AuthService.getToken();
      if (token == null || token.trim().isEmpty) {
        state = state.copyWith(
          isStartingSession: false,
          isAuthenticated: false,
          requiresAuthRelogin: true,
          broadcastError:
              'Anda belum login. Silakan login di menu Profil terlebih dahulu untuk membuat QR & link Live Brew.',
        );
        return false;
      }

      await _calibrateNtpViaRest();
      final snap = await _api.createRealMirrorSession(
        seatId: seatId ?? state.selectedSeatId,
        posOrderId: posOrderId,
        posOrderNumber: posOrderNumber,
        customerName: customerName,
        methodId: methodId,
        methodName: methodName,
        recipeTitle: recipeTitle,
        recipeSnapshot: recipeSnapshot,
        beanSnapshot: beanSnapshot,
        initialTimerRunning: initialTimerRunning,
        initialElapsedMs: initialElapsedMs,
        initialStepIndex: initialStepIndex,
        initialTempC: initialTempC,
        initialWeightG: initialWeightG,
      );
      timerEngine.applyAuthoritativeSnapshot(snap, forceReset: true);
      _endedSessionIds.remove(snap.sessionId);
      final liveSeats = snap.seatId == null
          ? null
          : state.seats
              .map(
                (s) => s.id == snap.seatId
                    ? s.copyWith(activeLiveSessionId: snap.sessionId)
                    : s,
              )
              .toList();
      state = state.copyWith(
        activeSession: snap,
        seats: liveSeats,
        isAuthenticated: true,
        requiresAuthRelogin: false,
        isStartingSession: false,
        clockOffsetMs: timerEngine.clockOffsetMs,
      );
      await _connectBrewerWs(snap.sessionId);
      return true;
    } catch (e) {
      final mapped = mapFriendlyError(
        e,
        fallback: 'Gagal memulai sesi Live Brew. Periksa koneksi internet Anda lalu coba lagi.',
      );
      state = state.copyWith(
        isStartingSession: false,
        requiresAuthRelogin: mapped.isAuthExpired,
        isAuthenticated: !mapped.isAuthExpired,
        broadcastError: mapped.message,
      );
      return false;
    }
  }

  Future<void> _calibrateNtpViaRest() async {
    if (_isTestEnv) return;
    for (var i = 0; i < 2; i++) {
      final t1 = DateTime.now().millisecondsSinceEpoch;
      final res = await _api.pingNtp(t1);
      if (res != null) {
        timerEngine.recordNtpPong(
          clientSendMs: res['client_send_ms'] ?? t1,
          serverRecvMs: res['server_recv_ms'] ?? t1,
          serverSendMs: res['server_send_ms'] ?? t1,
        );
      }
    }
  }

  void _recordIncomingReaction(String kind, {int? totalCheers}) {
    final cur = state.activeSession;
    if (cur == null) return;
    final nextReaction = IncomingLiveReaction(
      id: ++_reactionSeq,
      kind: kind,
      receivedAt: DateTime.now(),
    );
    final updatedList = [...state.recentReactions, nextReaction];
    final trimmedList = updatedList.length > 14
        ? updatedList.sublist(updatedList.length - 14)
        : updatedList;
    HapticFeedback.lightImpact();
    state = state.copyWith(
      activeSession: _cloneSessionWith(
        cur,
        cheersCount: totalCheers ?? (cur.cheersCount + 1),
      ),
      recentReactions: trimmedList,
    );
  }

  @visibleForTesting
  void debugInjectReaction(String kind) {
    final nextReaction = IncomingLiveReaction(
      id: ++_reactionSeq,
      kind: kind,
      receivedAt: DateTime.now(),
    );
    state = state.copyWith(
      recentReactions: [...state.recentReactions, nextReaction],
    );
  }

  Future<void> _connectBrewerWs(String sessionId) async {
    if (_isTestEnv) return;
    await _closeSocket();
    try {
      final (wsBase, token) = await _api.resolveWsBaseAndToken();
      final uri = Uri.parse(
        token != null && token.isNotEmpty
            ? '$wsBase/api/v1/livebrew/v2/brewer/ws/$sessionId?token=$token'
            : '$wsBase/api/v1/livebrew/v2/brewer/ws/$sessionId',
      );
      _ws = WebSocketChannel.connect(uri);
      state = state.copyWith(isWsConnected: true);
      _wsSub = _ws!.stream.listen(
        (raw) {
          try {
            final ev = jsonDecode(raw.toString()) as Map<String, dynamic>;
            final eventType = ev['event']?.toString();
            if (eventType == 'ntp_pong') {
              timerEngine.recordNtpPong(
                clientSendMs: ((ev['client_send_ms'] as num?) ?? 0).toInt(),
                serverRecvMs: ((ev['server_recv_ms'] as num?) ?? 0).toInt(),
                serverSendMs: ((ev['server_send_ms'] as num?) ?? 0).toInt(),
              );
              state = state.copyWith(clockOffsetMs: timerEngine.clockOffsetMs);
            } else if (eventType == 'mirror_snapshot') {
              if (ev['share_url'] is String) {
                ev['share_url'] =
                    LiveBrewV2ApiService.normalizePublicShareUrl(ev['share_url'] as String);
              }
              final snap = LiveSessionMirrorSnapshot.fromJson(ev);
              if (timerEngine.applyAuthoritativeSnapshot(snap)) {
                state = state.copyWith(activeSession: snap);
              }
            } else if (eventType == 'cheer_burst' && state.activeSession != null) {
              final kind = (ev['cheer_kind'] ?? 'clap').toString();
              final total = ((ev['total_cheers'] as num?) ??
                      (state.activeSession!.cheersCount + 1))
                  .toInt();
              _recordIncomingReaction(kind, totalCheers: total);
            } else if (eventType == 'viewer_count_updated' && state.activeSession != null) {
              final count = ((ev['active_viewers'] as num?) ?? 0).toInt();
              state = state.copyWith(
                activeSession: _cloneSessionWith(
                  state.activeSession!,
                  activeViewersCount: count,
                ),
              );
            }
          } catch (_) {}
        },
        onError: (_) => _scheduleWsReconnect(sessionId),
        onDone: () => _scheduleWsReconnect(sessionId),
      );
      _ws!.sink.add(
        jsonEncode({
          'cmd': 'NTP_PING',
          'client_send_ms': DateTime.now().millisecondsSinceEpoch,
        }),
      );

      // Keepalive ping every 22s + safety reaction sync if WS briefly lags
      _wsKeepAliveTimer?.cancel();
      _wsKeepAliveTimer = Timer.periodic(const Duration(seconds: 22), (_) {
        if (state.activeSession?.sessionId != sessionId) {
          _wsKeepAliveTimer?.cancel();
          return;
        }
        try {
          _ws?.sink.add(
            jsonEncode({
              'cmd': 'NTP_PING',
              'client_send_ms': DateTime.now().millisecondsSinceEpoch,
            }),
          );
        } catch (_) {
          _scheduleWsReconnect(sessionId);
        }
      });
    } catch (_) {
      _scheduleWsReconnect(sessionId);
    }
  }

  void _scheduleWsReconnect(String sessionId) {
    if (_isTestEnv) return;
    if (state.activeSession?.sessionId != sessionId) return;
    state = state.copyWith(isWsConnected: false);
    _wsReconnectTimer?.cancel();
    _wsReconnectTimer = Timer(const Duration(seconds: 3), () async {
      final active = state.activeSession;
      if (active == null || active.sessionId != sessionId) return;
      // Check REST snapshot while reconnecting so no reactions were lost during blip
      try {
        final res = await _api.resolveTarget(
          ParsedLiveBrewTarget(shareCode: active.shareCode),
        );
        final remoteCheers = res.activeBrewSession?.cheersCount ?? active.cheersCount;
        if (remoteCheers > active.cheersCount) {
          _recordIncomingReaction('clap', totalCheers: remoteCheers);
        }
      } catch (_) {}
      if (state.activeSession?.sessionId == sessionId) {
        await _connectBrewerWs(sessionId);
      }
    });
  }

  LiveSessionMirrorSnapshot _cloneSessionWith(
    LiveSessionMirrorSnapshot cur, {
    int? activeViewersCount,
    int? cheersCount,
  }) {
    return LiveSessionMirrorSnapshot.fromJson({
      'session_id': cur.sessionId,
      'share_code': cur.shareCode,
      'share_url': cur.shareUrl,
      'deep_link_url': cur.deepLinkUrl,
      'is_business_session': cur.isBusinessSession,
      'store_id': cur.storeId,
      'seat_id': cur.seatId,
      'pos_order_id': cur.posOrderId,
      'pos_order_number': cur.posOrderNumber,
      'pos_order_status': cur.posOrderStatus,
      'brewer_display_name': cur.brewerDisplayName,
      'customer_name': cur.customerName,
      'phase': cur.phase.apiValue,
      'phase_label_id': cur.phaseLabelId,
      'state_version': cur.stateVersion,
      'selected_method_id': cur.selectedMethodId,
      'selected_method_name': cur.selectedMethodName,
      'selected_recipe_title': cur.selectedRecipeTitle,
      'recipe_snapshot_json': cur.recipeSnapshot,
      'bean_snapshot_json': cur.beanSnapshot,
      'timer_status': cur.timerStatus.apiValue,
      'timer_accumulated_ms': cur.timerAccumulatedMs,
      'timer_anchor_server_ms': cur.timerAnchorServerMs,
      'current_step_index': cur.currentStepIndex,
      'current_weight_g': cur.currentWeightG,
      'current_flow_rate_ml_s': cur.currentFlowRateMlS,
      'current_temp_c': cur.currentTempC,
      'cheers_count': cheersCount ?? cur.cheersCount,
      'active_viewers_count': activeViewersCount ?? cur.activeViewersCount,
      'server_epoch_ms': cur.serverEpochMs,
    });
  }

  Future<void> dispatchCommand(Map<String, dynamic> cmd) async {
    final session = state.activeSession;
    if (session == null || _isTestEnv) return;
    try {
      final updated = await _api.sendCommandRest(session.sessionId, cmd);
      if (timerEngine.applyAuthoritativeSnapshot(updated)) {
        state = state.copyWith(activeSession: updated, clearBroadcastError: true);
      }
    } catch (_) {
      // Fallback to WS if REST temporarily fails
      try {
        _ws?.sink.add(jsonEncode(cmd));
      } catch (_) {}
    }
  }

  Future<void> broadcastRecipeSelection({
    required String methodId,
    required String methodName,
    required String recipeTitle,
    required Map<String, dynamic> recipeSnapshot,
  }) {
    return dispatchCommand({
      'cmd': 'SELECT_RECIPE_PREVIEW',
      'method_id': methodId,
      'method_name': methodName,
      'recipe_title': recipeTitle,
      'recipe_snapshot_json': recipeSnapshot,
    });
  }

  Future<void> broadcastBeanSelection(Map<String, dynamic> beanSnapshot) {
    return dispatchCommand({
      'cmd': 'SELECT_BEAN_PREVIEW',
      'bean_snapshot_json': beanSnapshot,
    });
  }

  Future<void> confirmReadyToBrew() =>
      dispatchCommand({'cmd': 'CONFIRM_READY_TO_BREW'});

  Future<void> timerStartOrResume() =>
      dispatchCommand({'cmd': 'TIMER_START_OR_RESUME'});

  Future<void> timerPause() => dispatchCommand({'cmd': 'TIMER_PAUSE'});

  Future<void> timerReset() => dispatchCommand({'cmd': 'TIMER_RESET'});

  Future<void> advanceStepOrTelemetry({
    required int stepIndex,
    required double weightG,
    required double flowRateMlS,
    required double tempC,
    bool throttle = false,
  }) {
    if (throttle) {
      final now = DateTime.now();
      if (_lastTelemetryPushAt != null &&
          now.difference(_lastTelemetryPushAt!).inMilliseconds < 1800) {
        return Future.value();
      }
      _lastTelemetryPushAt = now;
    }
    return dispatchCommand({
      'cmd': 'ADVANCE_STEP_OR_TELEMETRY',
      'current_step_index': stepIndex,
      'weight_g': weightG,
      'flow_rate_ml_s': flowRateMlS,
      'temp_c': tempC,
    });
  }

  Future<void> completeAndServe({
    required double finalWeightG,
    double accuracyScorePct = 97.5,
  }) async {
    final seatId = state.activeSession?.seatId;
    final sessionId = state.activeSession?.sessionId;
    if (sessionId != null && sessionId.trim().isNotEmpty) {
      _endedSessionIds.add(sessionId.trim());
    }
    await dispatchCommand({
      'cmd': 'COMPLETE_AND_SERVE',
      'final_weight_g': finalWeightG,
      'accuracy_score_pct': accuracyScorePct,
    });
    await _closeSocket();
    timerEngine.reset();
    final targetPostLive = state.postLiveOccupancy;
    final updatedSeatOccupancies = <String, CafeSeatOccupancy>{};
    if (seatId != null || sessionId != null) {
      final seats = state.seats.map((s) {
        final matchSeat = seatId != null && s.id == seatId;
        final matchSession =
            sessionId != null && s.activeLiveSessionId == sessionId;
        if (matchSeat || matchSession) {
          final nextOcc = (s.manualOccupancy == CafeSeatOccupancy.dipesan &&
                  targetPostLive == CafeSeatOccupancy.terisi)
              ? CafeSeatOccupancy.dipesan
              : targetPostLive;
          updatedSeatOccupancies[s.id] = nextOcc;
          return s.copyWith(
            clearActiveLiveSession: true,
            manualOccupancy: nextOcc,
          );
        }
        return s;
      }).toList();
      state = state.copyWith(
        seats: seats,
        clearSession: true,
        isWsConnected: false,
      );
      for (final entry in updatedSeatOccupancies.entries) {
        await _saveOccupancyOverrideToPrefs(entry.key, entry.value);
      }
    } else {
      state = state.copyWith(clearSession: true, isWsConnected: false);
    }
    if (state.isBusinessUser && state.isAuthenticated && !_isTestEnv) {
      unawaited(refreshTableOrders());
      unawaited(_refreshSeatsSilently());
    }
  }

  Future<void> stopBroadcast() async {
    final sessionId = state.activeSession?.sessionId;
    final seatId = state.activeSession?.seatId;
    if (sessionId != null && sessionId.trim().isNotEmpty) {
      _endedSessionIds.add(sessionId.trim());
    }
    await _closeSocket();
    timerEngine.reset();
    // Optimistic clear so QR Meja does not keep a stale "Live Brewing" badge.
    final seats = state.seats.map((s) {
      final matchSeat = seatId != null && s.id == seatId;
      final matchSession =
          sessionId != null && s.activeLiveSessionId == sessionId;
      if (matchSeat || matchSession) {
        return s.copyWith(clearActiveLiveSession: true);
      }
      return s;
    }).toList();
    state = state.copyWith(
      seats: seats,
      clearSession: true,
      isWsConnected: false,
    );
    if (sessionId != null && !_isTestEnv) {
      unawaited(_api.endRealMirrorSession(sessionId));
    }
    if (state.isBusinessUser && state.isAuthenticated && !_isTestEnv) {
      unawaited(_refreshSeatsSilently());
    }
  }

  Future<void> _refreshSeatsSilently() async {
    try {
      final rawSeats = await _api.listMySeats();
      final seats = await _applyOccupancyOverrides(rawSeats);
      state = state.copyWith(seats: seats);
    } catch (_) {}
  }

  /// Sinkronisasi identitas kafe (nama & slug) dari Pengaturan Profil Toko
  /// ke Live Brew, Waiters Call, Google Review, dan QR 3-in-1 secara langsung.
  Future<void> syncStoreIdentity({
    required String cafeDisplayName,
    String? cafeSlug,
    String? logoUrl,
  }) async {
    final trimmedName = cafeDisplayName.trim();
    if (trimmedName.length < 2) return;
    final cleanSlug = (cafeSlug != null && cafeSlug.trim().length >= 2)
        ? cafeSlug.trim().toLowerCase()
        : trimmedName
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
            .replaceAll(RegExp(r'^-+|-+$'), '');
    final resolvedSlug = cleanSlug.length >= 2 ? cleanSlug : 'coffee-labs-bar';

    final cur = state.branding;
    final optimistic = BusinessBrandingModel(
      storeId: cur?.storeId ?? 'local-store',
      cafeSlug: resolvedSlug,
      cafeDisplayName: trimmedName,
      logoCloudinaryUrl: (logoUrl != null && logoUrl.isNotEmpty)
          ? logoUrl
          : cur?.logoCloudinaryUrl,
      primaryColorHex: cur?.primaryColorHex ?? '#12100E',
      accentColorHex: cur?.accentColorHex ?? '#D4A373',
      welcomeMessage: cur?.welcomeMessage ??
          'Nikmati setiap gram ekstraksi kopi Anda secara live bersama $trimmedName.',
      wifiSsid: cur?.wifiSsid,
      wifiPassword: cur?.wifiPassword,
      instagramHandle: cur?.instagramHandle,
      showPosQueuePosition: cur?.showPosQueuePosition ?? true,
      showLiveBeanDetails: cur?.showLiveBeanDetails ?? true,
    );
    state = state.copyWith(branding: optimistic);

    if (state.isAuthenticated && !_isTestEnv) {
      try {
        final saved = await _api.saveBranding(
          cafeSlug: resolvedSlug,
          cafeDisplayName: trimmedName,
          primaryColorHex: optimistic.primaryColorHex,
          accentColorHex: optimistic.accentColorHex,
          welcomeMessage: optimistic.welcomeMessage,
          wifiSsid: optimistic.wifiSsid,
          wifiPassword: optimistic.wifiPassword,
          instagramHandle: optimistic.instagramHandle,
          showPosQueuePosition: optimistic.showPosQueuePosition,
        );
        state = state.copyWith(branding: saved);
      } catch (_) {}
    }
  }

  Future<BusinessBrandingModel?> saveCafeBranding({
    required String cafeSlug,
    required String cafeDisplayName,
    required String primaryColorHex,
    required String accentColorHex,
    required String welcomeMessage,
    String? wifiSsid,
    String? wifiPassword,
    String? instagramHandle,
    bool showPosQueuePosition = true,
  }) async {
    if (cafeDisplayName.trim().length < 2) {
      state = state.copyWith(
        studioError: 'Nama kafe minimal 2 karakter.',
      );
      return null;
    }
    if (cafeSlug.trim().length < 2) {
      state = state.copyWith(
        studioError: 'Slug URL kafe minimal 2 karakter (contoh: kopi-senja).',
      );
      return null;
    }

    state = state.copyWith(isSavingBranding: true, clearStudioError: true);
    try {
      final saved = await _api.saveBranding(
        cafeSlug: cafeSlug,
        cafeDisplayName: cafeDisplayName,
        primaryColorHex: primaryColorHex,
        accentColorHex: accentColorHex,
        welcomeMessage: welcomeMessage,
        wifiSsid: wifiSsid,
        wifiPassword: wifiPassword,
        instagramHandle: instagramHandle,
        showPosQueuePosition: showPosQueuePosition,
      );
      final rawSeats = await _api.listMySeats();
      final seats = await _applyOccupancyOverrides(rawSeats);
      state = state.copyWith(
        branding: saved,
        seats: seats,
        isSavingBranding: false,
        requiresAuthRelogin: false,
        isAuthenticated: true,
        clearStudioError: true,
      );
      return saved;
    } catch (e) {
      final mapped = mapFriendlyError(
        e,
        fallback: 'Gagal menyimpan branding kafe. Coba lagi sesaat lagi.',
      );
      state = state.copyWith(
        isSavingBranding: false,
        requiresAuthRelogin: mapped.isAuthExpired,
        isAuthenticated: !mapped.isAuthExpired,
        studioError: mapped.message,
      );
      return null;
    }
  }

  Future<CafeSeatModel?> createSingleSeat({
    required String seatLabel,
    required CafeSeatKind kind,
    required String zoneArea,
    int capacityPersons = 2,
  }) async {
    if (seatLabel.trim().isEmpty) {
      state = state.copyWith(studioError: 'Nama meja / kursi tidak boleh kosong.');
      return null;
    }
    state = state.copyWith(isGeneratingSeats: true, clearStudioError: true);
    try {
      final seat = await _api.createSeat(
        seatLabel: seatLabel.trim(),
        seatKind: kind,
        zoneArea: zoneArea.trim().isEmpty ? 'Main Area' : zoneArea.trim(),
        capacityPersons: capacityPersons,
      );
      final rawAll = await _api.listMySeats();
      final all = await _applyOccupancyOverrides(rawAll);
      final branding = await _api.getMyBranding();
      state = state.copyWith(
        branding: branding ?? state.branding,
        seats: all,
        isGeneratingSeats: false,
        requiresAuthRelogin: false,
        isAuthenticated: true,
        clearStudioError: true,
      );
      return seat;
    } catch (e) {
      final mapped = mapFriendlyError(
        e,
        fallback: 'Gagal menambahkan meja/kursi baru.',
      );
      state = state.copyWith(
        isGeneratingSeats: false,
        requiresAuthRelogin: mapped.isAuthExpired,
        isAuthenticated: !mapped.isAuthExpired,
        studioError: mapped.message,
      );
      return null;
    }
  }

  Future<List<CafeSeatModel>> generateBatchSeats({
    required String prefix,
    required int startNumber,
    required int endNumber,
    required CafeSeatKind kind,
    required String zoneArea,
    required int capacityPersons,
  }) async {
    if (endNumber < startNumber || startNumber < 1) {
      state = state.copyWith(
        studioError: 'Rentang nomor meja tidak valid (contoh: Dari 1 Sampai 6).',
      );
      return const [];
    }
    state = state.copyWith(isGeneratingSeats: true, clearStudioError: true);
    try {
      final created = await _api.createSeatBatch(
        prefix: prefix,
        startNumber: startNumber,
        endNumber: endNumber,
        seatKind: kind,
        zoneArea: zoneArea,
        capacityPersons: capacityPersons,
      );
      final rawAll = await _api.listMySeats();
      final all = await _applyOccupancyOverrides(rawAll);
      final branding = await _api.getMyBranding();
      state = state.copyWith(
        branding: branding ?? state.branding,
        seats: all,
        isGeneratingSeats: false,
        requiresAuthRelogin: false,
        isAuthenticated: true,
        clearStudioError: true,
      );
      return created;
    } catch (e) {
      final mapped = mapFriendlyError(
        e,
        fallback: 'Gagal membuat barcode meja/kursi. Coba lagi sesaat lagi.',
      );
      state = state.copyWith(
        isGeneratingSeats: false,
        requiresAuthRelogin: mapped.isAuthExpired,
        isAuthenticated: !mapped.isAuthExpired,
        studioError: mapped.message,
      );
      return const [];
    }
  }

  Future<bool> deleteSeat(String seatId) async {
    state = state.copyWith(clearStudioError: true);
    try {
      await _api.deleteSeat(seatId);
      final updated = state.seats.where((s) => s.id != seatId).toList();
      state = state.copyWith(
        seats: updated,
        clearSelectedSeat: state.selectedSeatId == seatId,
      );
      return true;
    } catch (e) {
      final mapped = mapFriendlyError(
        e,
        fallback: 'Gagal menghapus barcode meja/kursi.',
      );
      state = state.copyWith(
        requiresAuthRelogin: mapped.isAuthExpired,
        studioError: mapped.message,
      );
      return false;
    }
  }

  Future<bool> bindPosOrderToSeat({
    required String seatId,
    required String orderNumber,
    String? posOrderId,
    String? customerName,
    String? itemsSummary,
  }) async {
    try {
      await _api.bindPosOrderToSeat(
        seatId: seatId,
        posOrderId: posOrderId,
        posOrderNumber: orderNumber,
        customerName: customerName,
        itemsSummary: itemsSummary,
      );
      final rawAll = await _api.listMySeats();
      final all = await _applyOccupancyOverrides(rawAll);
      state = state.copyWith(seats: all, clearStudioError: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  static const String _recentScanKey = 'coffeehub_livebrew_recent_scans';

  Future<void> _loadRecentScannedTargets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_recentScanKey);
      if (saved != null && saved.isNotEmpty) {
        state = state.copyWith(recentScannedTargets: saved.take(6).toList());
      }
    } catch (_) {}
  }

  Future<void> recordScannedTarget(String rawTarget) async {
    final cleaned = rawTarget.trim();
    if (cleaned.isEmpty) return;
    final next = [
      cleaned,
      ...state.recentScannedTargets.where((e) => e != cleaned),
    ].take(6).toList();
    state = state.copyWith(recentScannedTargets: next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentScanKey, next);
    } catch (_) {}
  }

  void setDraftCustomerName(String name) {
    state = state.copyWith(draftCustomerName: name);
  }

  void setSeatPickerExpanded(bool expanded) {
    state = state.copyWith(isSeatPickerExpanded: expanded);
  }

  Future<void> setDraftRecipe(Map<String, dynamic> recipe) async {
    final cleanBase = Map<String, dynamic>.from(recipe);
    final result = SmartBrewTemplateEngine.apply(
      baseRecipe: cleanBase,
      bean: state.draftBean,
      profile: state.smartTemplateProfile,
    );
    state = state.copyWith(
      baseDraftRecipe: cleanBase,
      draftRecipe: result.tunedRecipe,
    );
    if (state.activeSession != null) {
      final method =
          (result.tunedRecipe['method'] ??
                  result.tunedRecipe['category'] ??
                  'V60')
              .toString();
      final title = (result.tunedRecipe['title'] ?? 'Manual Brew').toString();
      await broadcastRecipeSelection(
        methodId: method.toLowerCase().replaceAll(' ', '_'),
        methodName: method,
        recipeTitle: title,
        recipeSnapshot: result.tunedRecipe,
      );
    }
  }

  Future<void> applySmartTemplateProfile(
    SmartBrewTemplateProfile profile, {
    required Map<String, dynamic> fallbackRecipe,
    Map<String, dynamic>? fallbackBean,
    List<Map<String, dynamic>>? catalog,
  }) async {
    final bean = state.draftBean ?? fallbackBean;
    Map<String, dynamic> base = Map<String, dynamic>.from(
      state.baseDraftRecipe ?? state.draftRecipe ?? fallbackRecipe,
    );

    if (catalog != null && catalog.isNotEmpty) {
      final recommendations = SmartBrewTemplateEngine.recommendCatalogRecipes(
        profile: profile,
        catalog: catalog,
        bean: bean,
        limit: 6,
      );
      if (recommendations.isNotEmpty) {
        final currentTitle =
            (base['title'] ?? '').toString().trim().toLowerCase();
        final currentMatchesProfile = recommendations.any(
          (r) => (r['title'] ?? '').toString().trim().toLowerCase() == currentTitle,
        );
        // When switching templates across the whole catalog, jump to top #1
        // matched recipe if current recipe doesn't belong to this template
        // (or if previously a different template top pick was active).
        if (!currentMatchesProfile || state.smartTemplateProfile != profile) {
          base = Map<String, dynamic>.from(recommendations.first);
        }
      }
    }

    final result = SmartBrewTemplateEngine.apply(
      baseRecipe: base,
      bean: bean,
      profile: profile,
    );
    state = state.copyWith(
      baseDraftRecipe: base,
      smartTemplateProfile: profile,
      draftRecipe: result.tunedRecipe,
    );
    if (state.activeSession != null) {
      final method =
          (result.tunedRecipe['method'] ??
                  result.tunedRecipe['category'] ??
                  'V60')
              .toString();
      final title = (result.tunedRecipe['title'] ?? 'Manual Brew').toString();
      await broadcastRecipeSelection(
        methodId: method.toLowerCase().replaceAll(' ', '_'),
        methodName: method,
        recipeTitle: title,
        recipeSnapshot: result.tunedRecipe,
      );
    }
  }

  Future<void> setDraftBean(Map<String, dynamic> bean) async {
    final base = state.baseDraftRecipe;
    if (base != null &&
        state.smartTemplateProfile != SmartBrewTemplateProfile.original) {
      final result = SmartBrewTemplateEngine.apply(
        baseRecipe: base,
        bean: bean,
        profile: state.smartTemplateProfile,
      );
      state = state.copyWith(
        draftBean: bean,
        draftRecipe: result.tunedRecipe,
      );
    } else {
      state = state.copyWith(draftBean: bean);
    }
    if (state.activeSession != null) {
      await broadcastBeanSelection(bean);
    }
  }

  void selectSeatAndOrderItem({
    String? seatId,
    String? orderItemId,
    String? customerName,
  }) {
    state = state.copyWith(
      selectedSeatId: seatId,
      clearSelectedSeat: seatId == null,
      selectedOrderItemId: orderItemId,
      clearSelectedOrderItem: orderItemId == null,
      draftCustomerName: customerName ?? state.draftCustomerName,
      isSeatPickerExpanded: false,
    );
  }

  Future<LiveSessionMirrorSnapshot?> startDraftLiveBrewSession({
    Map<String, dynamic>? fallbackRecipe,
    Map<String, dynamic>? fallbackBean,
  }) async {
    final recipe = state.draftRecipe ?? fallbackRecipe;
    final bean = state.draftBean ?? fallbackBean;
    final method = (recipe?['method'] ?? recipe?['category'] ?? 'V60').toString();
    final title = (recipe?['title'] ?? 'Manual Brew').toString();

    final linkedItemId = state.selectedOrderItemId;
    if (linkedItemId != null && linkedItemId.isNotEmpty) {
      state = state.copyWith(isStartingSession: true, clearBroadcastError: true);
      try {
        await _calibrateNtpViaRest();
        final snap = await _api.startLiveBrewForOrderItem(
          itemId: linkedItemId,
          methodId: method.toLowerCase().replaceAll(' ', '_'),
          methodName: method,
          recipeTitle: title,
          recipeSnapshot: recipe,
          beanSnapshot: bean,
        );
        timerEngine.applyAuthoritativeSnapshot(snap, forceReset: true);
        _endedSessionIds.remove(snap.sessionId);
        final liveSeats = snap.seatId == null
            ? null
            : state.seats
                .map(
                  (s) => s.id == snap.seatId
                      ? s.copyWith(activeLiveSessionId: snap.sessionId)
                      : s,
                )
                .toList();
        state = state.copyWith(
          activeSession: snap,
          seats: liveSeats,
          isStartingSession: false,
          clearSelectedOrderItem: true,
          clockOffsetMs: timerEngine.clockOffsetMs,
        );
        await _connectBrewerWs(snap.sessionId);
        unawaited(refreshTableOrders());
        return snap;
      } catch (e) {
        final mapped = mapFriendlyError(
          e,
          fallback: 'Gagal memulai Live Brew untuk item pesanan.',
        );
        state = state.copyWith(
          isStartingSession: false,
          broadcastError: mapped.message,
        );
        return null;
      }
    }

    final ok = await startRealSession(
      seatId: state.selectedSeatId,
      customerName: state.draftCustomerName.trim().isEmpty
          ? 'Tamu Coffee Labs'
          : state.draftCustomerName.trim(),
      methodId: method.toLowerCase().replaceAll(' ', '_'),
      methodName: method,
      recipeTitle: title,
      recipeSnapshot: recipe,
      beanSnapshot: bean,
      initialTempC: ((recipe?['waterTempCelsius'] as num?) ?? 92).toDouble(),
    );
    return ok ? state.activeSession : null;
  }

  Future<void> refreshTableOrders() async {
    if (!state.isBusinessUser || !state.isAuthenticated) return;
    state = state.copyWith(isLoadingOrders: true, clearOrdersError: true);
    try {
      final ws = await _api.getBusinessWorkspace();
      final mergedSeats = await _applyOccupancyOverrides(ws.seats);
      state = state.copyWith(
        branding: ws.branding,
        seats: mergedSeats,
        tableOrders: ws.activeOrders,
        isLoadingOrders: false,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        try {
          final branding = await _api.getMyBranding();
          final rawSeats = await _api.listMySeats();
          final seats = await _applyOccupancyOverrides(rawSeats);
          state = state.copyWith(
            branding: branding ?? state.branding,
            seats: seats,
            isLoadingOrders: false,
            clearOrdersError: true,
          );
          return;
        } catch (_) {}
      }
      final mapped = mapFriendlyError(
        e,
        fallback: 'Gagal memuat pesanan meja.',
      );
      state = state.copyWith(
        isLoadingOrders: false,
        ordersError: mapped.message,
      );
    } catch (e) {
      final mapped = mapFriendlyError(
        e,
        fallback: 'Gagal memuat pesanan meja.',
      );
      state = state.copyWith(
        isLoadingOrders: false,
        ordersError: mapped.message,
      );
    }
  }

  Future<TableLiveOrderModel?> addOrderItemsToSeat({
    required String seatId,
    String? customerName,
    String? customerNotes,
    required List<Map<String, dynamic>> items,
  }) async {
    state = state.copyWith(isMutatingOrder: true, clearOrdersError: true);
    try {
      final updatedOrder = await _api.addSeatOrderItems(
        seatId: seatId,
        customerName: customerName,
        customerNotes: customerNotes,
        items: items,
      );
      final others =
          state.tableOrders.where((o) => o.id != updatedOrder.id).toList();
      state = state.copyWith(
        tableOrders: [updatedOrder, ...others],
        isMutatingOrder: false,
      );
      unawaited(_refreshSeatsSilently());
      return updatedOrder;
    } catch (e) {
      final mapped = mapFriendlyError(
        e,
        fallback: 'Gagal menambah pesanan ke meja.',
      );
      state = state.copyWith(
        isMutatingOrder: false,
        ordersError: mapped.message,
      );
      return null;
    }
  }

  Future<bool> updateOrderItem({
    required String itemId,
    TableOrderItemStatus? status,
    int? estimatedMinutes,
    int? deltaMinutes,
  }) async {
    state = state.copyWith(isMutatingOrder: true, clearOrdersError: true);
    try {
      final updatedItem = await _api.updateOrderItem(
        itemId: itemId,
        status: status,
        estimatedMinutes: estimatedMinutes,
        deltaMinutes: deltaMinutes,
      );
      final nextOrders = state.tableOrders.map((ord) {
        final idx = ord.items.indexWhere((it) => it.id == updatedItem.id);
        if (idx == -1) return ord;
        final nextItems = [...ord.items];
        if (updatedItem.status == TableOrderItemStatus.cancelled) {
          nextItems.removeAt(idx);
        } else {
          nextItems[idx] = updatedItem;
        }
        return TableLiveOrderModel(
          id: ord.id,
          storeId: ord.storeId,
          seatId: ord.seatId,
          seatLabel: ord.seatLabel,
          zoneArea: ord.zoneArea,
          orderNumber: ord.orderNumber,
          customerName: ord.customerName,
          customerNotes: ord.customerNotes,
          overallStatus: ord.overallStatus,
          aggregateVersion: ord.aggregateVersion + 1,
          items: nextItems,
        );
      }).toList();
      state = state.copyWith(tableOrders: nextOrders, isMutatingOrder: false);
      unawaited(_refreshSeatsSilently());
      return true;
    } catch (e) {
      final mapped = mapFriendlyError(
        e,
        fallback: 'Gagal memperbarui status pesanan.',
      );
      state = state.copyWith(
        isMutatingOrder: false,
        ordersError: mapped.message,
      );
      return false;
    }
  }

  Future<bool> cancelOrderItem(String itemId) async {
    return updateOrderItem(
      itemId: itemId,
      status: TableOrderItemStatus.cancelled,
    );
  }

  Future<bool> clearSeatWorkspace(String seatId) async {
    state = state.copyWith(isMutatingOrder: true, clearStudioError: true);
    try {
      for (final s in state.seats.where((s) => s.id == seatId)) {
        final sid = s.activeLiveSessionId?.trim();
        if (sid != null && sid.isNotEmpty) {
          _endedSessionIds.add(sid);
        }
      }
      if (state.activeSession?.seatId == seatId &&
          state.activeSession?.sessionId != null) {
        _endedSessionIds.add(state.activeSession!.sessionId);
      }
      await _api.clearSeat(seatId);
      final nextOrders =
          state.tableOrders.where((o) => o.seatId != seatId).toList();
      final wasActiveOnSeat = state.activeSession?.seatId == seatId;
      if (wasActiveOnSeat) {
        await _closeSocket();
        timerEngine.reset();
      }
      final clearedSeats = state.seats
          .map(
            (s) => s.id == seatId
                ? s.copyWith(
                    clearActiveLiveSession: true,
                    clearActivePosOrder: true,
                    activeItemsCount: 0,
                    activeProcessingCount: 0,
                    clearManualOccupancy: true,
                  )
                : s,
          )
          .toList();
      state = state.copyWith(
        seats: clearedSeats,
        tableOrders: nextOrders,
        isMutatingOrder: false,
        clearSession: wasActiveOnSeat,
      );
      await setSeatOccupancy(seatId: seatId, occupancy: null);
      await _refreshSeatsSilently();
      return true;
    } catch (e) {
      final mapped = mapFriendlyError(
        e,
        fallback: 'Gagal mengosongkan meja.',
      );
      state = state.copyWith(
        isMutatingOrder: false,
        studioError: mapped.message,
      );
      return false;
    }
  }

  @visibleForTesting
  void debugSeedSeatsAndTierForTest({
    required List<CafeSeatModel> seats,
    LiveSessionMirrorSnapshot? activeSession,
    bool clearSession = false,
    String userTier = 'business',
    bool isBusinessUser = true,
  }) {
    state = state.copyWith(
      seats: seats,
      activeSession: activeSession,
      clearSession: clearSession,
      userTier: userTier,
      isBusinessUser: isBusinessUser,
      canBroadcastLiveBrew: true,
      isAuthenticated: true,
      requiresAuthRelogin: false,
    );
  }

  Future<void> _closeSocket() async {
    _wsReconnectTimer?.cancel();
    _wsReconnectTimer = null;
    _wsKeepAliveTimer?.cancel();
    _wsKeepAliveTimer = null;
    await _wsSub?.cancel();
    _wsSub = null;
    await _ws?.sink.close();
    _ws = null;
  }
}
