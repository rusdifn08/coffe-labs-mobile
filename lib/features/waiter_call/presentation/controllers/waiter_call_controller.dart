import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../../services/auth_service.dart';
import '../../../notifications/data/services/device_token_lifecycle_service.dart';
import '../../../notifications/data/services/local_push_orchestrator.dart';
import '../../data/waiter_bell_audio_service.dart';
import '../../data/waiter_call_api_service.dart';
import '../../data/waiter_call_push_handler.dart';
import '../../domain/waiter_call_models.dart';

const _kStaffDisplayNamePref = 'waiter_call_staff_display_name_v1';

class WaiterPushDiagnosticsSnapshot {
  final bool osPermissionEnabled;
  final bool firebaseReady;
  final bool deviceTokenSynced;
  final bool? serverFcmConfigured;
  final int? serverActiveTokenCount;
  final String? serverProjectId;
  final String? lastError;

  const WaiterPushDiagnosticsSnapshot({
    this.osPermissionEnabled = false,
    this.firebaseReady = false,
    this.deviceTokenSynced = false,
    this.serverFcmConfigured,
    this.serverActiveTokenCount,
    this.serverProjectId,
    this.lastError,
  });
}

class WaiterCallState {
  final bool isShiftOnline;
  final bool isWsConnected;
  final bool isLoading;
  final bool isSavingSettings;
  final bool isMutedLocally;
  final List<WaiterCallItem> activeCalls;
  final WaiterCallSettings settings;
  final WaiterSlaAnalytics analytics;
  final WaiterPushDiagnosticsSnapshot? pushDiagnostics;
  final String? lastNotice;
  final String? errorMessage;

  const WaiterCallState({
    this.isShiftOnline = true,
    this.isWsConnected = false,
    this.isLoading = false,
    this.isSavingSettings = false,
    this.isMutedLocally = false,
    this.activeCalls = const [],
    this.settings = const WaiterCallSettings(),
    this.analytics = const WaiterSlaAnalytics(),
    this.pushDiagnostics,
    this.lastNotice,
    this.errorMessage,
  });

  WaiterCallItem? get urgentRingingCall {
    final ringing = activeCalls.where((c) => c.isRinging).toList();
    if (ringing.isEmpty) return null;
    ringing.sort((a, b) {
      if (a.status != b.status) {
        if (a.status == WaiterCallStatus.escalatedUrgent) return -1;
        if (b.status == WaiterCallStatus.escalatedUrgent) return 1;
      }
      return a.createdAt.compareTo(b.createdAt);
    });
    return ringing.first;
  }

  WaiterCallState copyWith({
    bool? isShiftOnline,
    bool? isWsConnected,
    bool? isLoading,
    bool? isSavingSettings,
    bool? isMutedLocally,
    List<WaiterCallItem>? activeCalls,
    WaiterCallSettings? settings,
    WaiterSlaAnalytics? analytics,
    WaiterPushDiagnosticsSnapshot? pushDiagnostics,
    String? lastNotice,
    bool clearNotice = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WaiterCallState(
      isShiftOnline: isShiftOnline ?? this.isShiftOnline,
      isWsConnected: isWsConnected ?? this.isWsConnected,
      isLoading: isLoading ?? this.isLoading,
      isSavingSettings: isSavingSettings ?? this.isSavingSettings,
      isMutedLocally: isMutedLocally ?? this.isMutedLocally,
      activeCalls: activeCalls ?? this.activeCalls,
      settings: settings ?? this.settings,
      analytics: analytics ?? this.analytics,
      pushDiagnostics: pushDiagnostics ?? this.pushDiagnostics,
      lastNotice: clearNotice ? null : (lastNotice ?? this.lastNotice),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final waiterCallControllerProvider =
    NotifierProvider<WaiterCallNotifier, WaiterCallState>(
  WaiterCallNotifier.new,
);

class WaiterCallNotifier extends Notifier<WaiterCallState> {
  final WaiterBellAudioService _audio = WaiterBellAudioService();
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _wsSub;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  Timer? _syncPollTimer;
  DateTime? _lastWsActivityAt;
  DateTime? _lastSyncPollAt;
  int _reconnectAttempt = 0;
  bool _businessAuthorized = false;
  String? _activeUserId;
  bool _disposed = false;

  bool get _isTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  WaiterCallState build() {
    ref.onDispose(() {
      _disposed = true;
      _stopSyncPolling();
      _teardownWs();
      _audio.dispose();
    });
    return const WaiterCallState();
  }

  void syncBusinessSession(AuthUser? user) {
    final authorized = user != null &&
        (user.isAdmin ||
            user.isBusiness ||
            user.username.trim().toLowerCase() == 'bisnis123');
    final nextUserId = user?.id;
    if (authorized == _businessAuthorized && nextUserId == _activeUserId) {
      return;
    }
    _businessAuthorized = authorized;
    _activeUserId = nextUserId;
    if (_isTestEnv) return;

    _stopSyncPolling();
    _teardownWs();
    if (authorized && state.isShiftOnline) {
      unawaited(connectAndLoad());
    } else {
      unawaited(_audio.stopRinging());
      state = state.copyWith(isWsConnected: false, activeCalls: const []);
    }
  }

  Future<void> connectAndLoad() async {
    if (_disposed || _isTestEnv || !state.isShiftOnline) return;
    final token = await AuthService.getToken();
    if (token == null || token.trim().isEmpty || _disposed) return;
    _startSyncPolling();
    unawaited(refreshPushDiagnostics(requestPermission: true));
    await refreshAll();
    await _connectWebSocket();
  }

  Future<WaiterPushDiagnosticsSnapshot> refreshPushDiagnostics({
    bool requestPermission = false,
    bool forceResync = false,
  }) async {
    if (_disposed || _isTestEnv) {
      return state.pushDiagnostics ?? const WaiterPushDiagnosticsSnapshot();
    }
    final lifecycle = ref.read(deviceTokenLifecycleServiceProvider);
    if (requestPermission || forceResync) {
      await lifecycle.initializeAndSyncToken(
        requestPermission: requestPermission,
        forceResync: forceResync,
      );
    }
    final diag = await lifecycle.inspectDiagnostics();
    bool? serverConfigured;
    int? serverTokens;
    String? serverProjectId;
    try {
      final serverStatus =
          await ref.read(notificationApiServiceProvider).getPushDeviceStatus();
      serverConfigured = serverStatus['fcm_server_configured'] == true;
      serverTokens = (serverStatus['active_device_tokens'] as num?)?.toInt();
      serverProjectId = serverStatus['fcm_project_id']?.toString();
    } catch (_) {}

    final snapshot = WaiterPushDiagnosticsSnapshot(
      osPermissionEnabled: diag.osPermissionEnabled,
      firebaseReady: diag.firebaseConfigured,
      deviceTokenSynced: diag.fcmTokenRegistered,
      serverFcmConfigured: serverConfigured,
      serverActiveTokenCount: serverTokens,
      serverProjectId: serverProjectId,
      lastError: lifecycle.lastFirebaseError,
    );
    if (!_disposed) {
      state = state.copyWith(
        pushDiagnostics: snapshot,
        lastNotice: forceResync
            ? (diag.fcmTokenRegistered
                ? 'Token Push HP berhasil disinkronkan ke server!'
                : 'Sinkronisasi Push selesai (${diag.statusNote})')
            : null,
      );
    }
    return snapshot;
  }

  Future<void> triggerLocalAlarmNotificationTest() async {
    if (_isTestEnv) return;
    try {
      await ref.read(localPushOrchestratorProvider).initialize();
      final plugin = FlutterLocalNotificationsPlugin();
      await WaiterCallPushHandler.showUrgentWaiterNotification(plugin, {
        'type': 'WAITER_CALL_RING',
        'call_id': 'local-alarm-test',
        'seat_label': 'Meja Uji Alarm',
        'zone_area': 'Lantai 1',
        'reason_label': 'Uji Notifikasi Alarm Bel',
        'guest_note': 'Tes suara alarm saat aplikasi background / terkunci',
        'is_escalated': 'true',
      });
      if (!_disposed) {
        state = state.copyWith(
          lastNotice:
              'Notifikasi Alarm Uji dipicu di channel waiter_call_urgent_bell_v2.',
        );
      }
    } catch (e) {
      if (!_disposed) {
        state = state.copyWith(
          errorMessage: 'Gagal memicu notifikasi alarm lokal: $e',
        );
      }
    }
  }

  Future<void> onAppResumed() async {
    if (_disposed || _isTestEnv || !state.isShiftOnline || !_businessAuthorized) {
      return;
    }
    _startSyncPolling();
    await syncActiveCallsOnly();
    if (!state.isWsConnected) {
      await _connectWebSocket();
    }
  }

  void _startSyncPolling() {
    if (_disposed || _isTestEnv || !state.isShiftOnline || !_businessAuthorized) {
      return;
    }
    _syncPollTimer ??= Timer.periodic(const Duration(seconds: 6), (_) {
      unawaited(_onSyncPollTick());
    });
  }

  void _stopSyncPolling() {
    _syncPollTimer?.cancel();
    _syncPollTimer = null;
  }

  Future<void> _onSyncPollTick() async {
    if (_disposed || _isTestEnv || !state.isShiftOnline || !_businessAuthorized) {
      return;
    }
    final now = DateTime.now();
    final wsHealthy = state.isWsConnected &&
        _lastWsActivityAt != null &&
        now.difference(_lastWsActivityAt!) < const Duration(seconds: 35);
    // If WS recently proved alive and we polled < 15s ago, skip this tick;
    // otherwise sync immediately so dropped calls or silent WS stalls cannot stick.
    if (wsHealthy &&
        _lastSyncPollAt != null &&
        now.difference(_lastSyncPollAt!) < const Duration(seconds: 15)) {
      return;
    }
    await syncActiveCallsOnly();
    if (!state.isWsConnected && _reconnectTimer == null) {
      unawaited(_connectWebSocket());
    }
  }

  Future<void> syncActiveCallsOnly() async {
    if (_disposed || _isTestEnv) return;
    _lastSyncPollAt = DateTime.now();
    try {
      final calls =
          await ref.read(waiterCallApiServiceProvider).listActiveCalls();
      if (_disposed) return;
      final prevUrgent = state.urgentRingingCall;
      final prevRingCount = prevUrgent?.ringCount ?? 0;

      state = state.copyWith(activeCalls: calls, clearError: true);

      final nextUrgent = state.urgentRingingCall;
      final forceRestart = nextUrgent != null &&
          (prevUrgent == null ||
              prevUrgent.id != nextUrgent.id ||
              nextUrgent.ringCount > prevRingCount);
      _syncBellAudio(forceRestart: forceRestart);
    } catch (_) {}
  }

  Future<void> refreshAll() async {
    if (_disposed || _isTestEnv) return;
    final token = await AuthService.getToken();
    if (token == null || token.trim().isEmpty || _disposed) {
      state = state.copyWith(isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final api = ref.read(waiterCallApiServiceProvider);
      final calls = await api.listActiveCalls();
      final settings = await api.getSettings();
      final analytics = await api.getAnalytics();
      final merged = await _mergeLocalStaffName(settings);
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        activeCalls: calls,
        settings: merged,
        analytics: analytics,
      );
      _syncBellAudio();
    } catch (e) {
      if (_disposed) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<WaiterCallSettings> _mergeLocalStaffName(WaiterCallSettings remote) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final local = (prefs.getString(_kStaffDisplayNamePref) ?? '').trim();
      if (remote.staffDisplayName.trim().isNotEmpty) {
        if (local != remote.staffDisplayName.trim()) {
          await prefs.setString(
            _kStaffDisplayNamePref,
            remote.staffDisplayName.trim(),
          );
        }
        return remote;
      }
      if (local.isEmpty) return remote;
      return remote.copyWith(staffDisplayName: local);
    } catch (_) {
      return remote;
    }
  }

  Future<void> _connectWebSocket() async {
    if (_disposed || _isTestEnv || !state.isShiftOnline) return;
    _teardownWs();
    WebSocketChannel? pendingChannel;
    try {
      final uri = await ref.read(waiterCallApiServiceProvider).resolveWsUri();
      if (uri == null || _disposed) {
        state = state.copyWith(isWsConnected: false);
        return;
      }
      final channel = WebSocketChannel.connect(uri);
      pendingChannel = channel;
      // Await handshake inside try/catch so HTTP 401 or socket errors never leak
      // as unhandled zone exceptions into Dart VM logs.
      await channel.ready;
      if (_disposed || !state.isShiftOnline) {
        try {
          await channel.sink.close();
        } catch (_) {}
        return;
      }
      _channel = channel;
      _wsSub = channel.stream.listen(
        _handleWsMessage,
        onError: (_) {
          if (identical(_channel, channel)) _scheduleReconnect();
        },
        onDone: () {
          if (identical(_channel, channel)) _scheduleReconnect();
        },
        cancelOnError: false,
      );
      _reconnectAttempt = 0;
      _lastWsActivityAt = DateTime.now();
      state = state.copyWith(isWsConnected: true);
      _heartbeatTimer?.cancel();
      _heartbeatTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        try {
          _channel?.sink.add(jsonEncode({'type': 'PING'}));
        } catch (_) {}
      });
    } catch (_) {
      try {
        await pendingChannel?.sink.close();
      } catch (_) {}
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed || _isTestEnv || !state.isShiftOnline || !_businessAuthorized) {
      return;
    }
    state = state.copyWith(isWsConnected: false);
    _reconnectTimer?.cancel();
    final sec = math.min(30, math.pow(2, math.min(4, _reconnectAttempt)).toInt() * 2);
    _reconnectAttempt++;
    _reconnectTimer = Timer(Duration(seconds: sec), () {
      unawaited(_connectWebSocket());
    });
  }

  @visibleForTesting
  void handleWsMessageForTest(String raw) => _handleWsMessage(raw);

  void _handleWsMessage(dynamic raw) {
    if (_disposed || raw is! String) return;
    try {
      _lastWsActivityAt = DateTime.now();
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final type = (map['type'] ?? '').toString().toUpperCase();
      switch (type) {
        case 'SNAPSHOT_SYNC':
          final rawCalls = map['calls'] as List? ?? const [];
          final parsed = rawCalls
              .whereType<Map>()
              .map((e) => WaiterCallItem.fromJson(e.cast<String, dynamic>()))
              .toList();
          state = state.copyWith(activeCalls: parsed, isMutedLocally: false);
          _syncBellAudio();
        case 'INCOMING_TABLE_CALL':
          final c = map['call'];
          if (c is Map) {
            final item = WaiterCallItem.fromJson(c.cast<String, dynamic>());
            final list = [...state.activeCalls];
            final idx = list.indexWhere((x) => x.id == item.id);
            if (idx >= 0) {
              list[idx] = item;
            } else {
              list.insert(0, item);
            }
            state = state.copyWith(activeCalls: list, isMutedLocally: false);
            _syncBellAudio(forceRestart: true);
          }
        case 'CALL_ESCALATED':
          final cid = (map['call_id'] ?? '').toString();
          final list = state.activeCalls.map((x) {
            return x.id == cid
                ? x.copyWith(status: WaiterCallStatus.escalatedUrgent)
                : x;
          }).toList();
          state = state.copyWith(activeCalls: list, isMutedLocally: false);
          _syncBellAudio(forceRestart: true);
        case 'CALL_CLAIMED_STOP_RING':
          final cid = (map['call_id'] ?? '').toString();
          final by = (map['claimed_by_name'] ?? 'Barista').toString();
          final msg =
              (map['quick_reply_message'] ?? 'Baik, Ditunggu!').toString();
          final list = state.activeCalls.map((x) {
            return x.id == cid
                ? x.copyWith(
                    status: WaiterCallStatus.acknowledged,
                    claimedByName: by,
                    quickReplyMessage: msg,
                  )
                : x;
          }).toList();
          state = state.copyWith(
            activeCalls: list,
            lastNotice: 'Direspons oleh $by: "$msg"',
          );
          _syncBellAudio();
        case 'CALL_RESOLVED':
        case 'CALL_CANCELLED_BY_GUEST':
          final cid = (map['call_id'] ?? '').toString();
          final list = state.activeCalls.where((x) => x.id != cid).toList();
          state = state.copyWith(activeCalls: list);
          _syncBellAudio();
      }
    } catch (_) {}
  }

  void _syncBellAudio({bool forceRestart = false}) {
    if (_disposed || _isTestEnv) return;
    final ringing = state.urgentRingingCall;
    // Hard alarm: ignore local mute so silent/vibrate phones still ring until ack.
    if (ringing == null || !state.isShiftOnline) {
      unawaited(_audio.stopRinging());
    } else {
      unawaited(
        _audio.startRinging(
          urgent: ringing.status == WaiterCallStatus.escalatedUrgent,
          forceRestart: forceRestart,
        ),
      );
    }
  }

  Future<void> acknowledgeCall(
    String callId, {
    String? customMessage,
  }) async {
    final msg = customMessage ?? state.settings.defaultQuickReplyMessage;
    final staffName = state.settings.resolvedStaffDisplayName();
    final previousCalls = state.activeCalls;
    final updatedList = previousCalls.map((c) {
      return c.id == callId
          ? c.copyWith(
              status: WaiterCallStatus.acknowledged,
              quickReplyMessage: msg,
              claimedByName: staffName,
              acknowledgedAt: DateTime.now(),
            )
          : c;
    }).toList();
    state = state.copyWith(
      activeCalls: updatedList,
      lastNotice: 'Balas cepat terkirim: "$msg" • $staffName',
      clearError: true,
    );
    _syncBellAudio();

    if (callId.startsWith('demo-')) return;

    var sentOverWs = false;
    if (_channel != null && state.isWsConnected) {
      try {
        _channel!.sink.add(
          jsonEncode({
            'type': 'ACK',
            'call_id': callId,
            'quick_reply_message': msg,
            'staff_name': staffName,
          }),
        );
        sentOverWs = true;
      } catch (_) {}
    }

    try {
      await ref.read(waiterCallApiServiceProvider).acknowledgeCall(
            callId,
            quickReplyMessage: msg,
            staffName: staffName,
          );
    } on DioException catch (e) {
      if (_disposed) return;
      if (e.response?.statusCode == 409) {
        final serverMsg =
            (e.response?.data is Map ? e.response?.data['message'] : null)
                    ?.toString() ??
                'Panggilan sudah direspons staf lain.';
        state = state.copyWith(lastNotice: serverMsg);
        unawaited(refreshAll());
      } else if (!sentOverWs) {
        state = state.copyWith(
          activeCalls: previousCalls,
          errorMessage:
              'Gagal mengirim balasan ke server. Periksa koneksi atau login ulang.',
          lastNotice:
              'Gagal mengirim balasan ke server (HTTP ${e.response?.statusCode ?? 'offline'}).',
        );
        _syncBellAudio();
      } else {
        unawaited(
          Future<void>.delayed(
            const Duration(milliseconds: 1200),
            syncActiveCallsOnly,
          ),
        );
      }
    } catch (_) {
      if (_disposed) return;
      if (!sentOverWs) {
        state = state.copyWith(
          activeCalls: previousCalls,
          errorMessage: 'Gagal mengirim balasan ke server. Silakan coba lagi.',
          lastNotice: 'Gagal mengirim balasan ke server.',
        );
        _syncBellAudio();
      } else {
        unawaited(
          Future<void>.delayed(
            const Duration(milliseconds: 1200),
            syncActiveCallsOnly,
          ),
        );
      }
    }
  }

  Future<void> resolveCall(String callId) async {
    final previousCalls = state.activeCalls;
    state = state.copyWith(
      activeCalls: previousCalls.where((c) => c.id != callId).toList(),
      lastNotice: 'Meja ditandai selesai dilayani.',
      clearError: true,
    );
    _syncBellAudio();
    if (callId.startsWith('demo-')) return;

    var sentOverWs = false;
    if (_channel != null && state.isWsConnected) {
      try {
        _channel!.sink.add(
          jsonEncode({
            'type': 'RESOLVE',
            'call_id': callId,
          }),
        );
        sentOverWs = true;
      } catch (_) {}
    }

    try {
      await ref.read(waiterCallApiServiceProvider).resolveCall(callId);
      unawaited(refreshAll());
    } catch (_) {
      if (_disposed) return;
      if (!sentOverWs) {
        state = state.copyWith(
          activeCalls: previousCalls,
          errorMessage: 'Gagal menyelesaikan panggilan ke server.',
        );
        _syncBellAudio();
      }
    }
  }

  Future<bool> saveSettings(WaiterCallSettings next) async {
    state = state.copyWith(
      isSavingSettings: true,
      settings: next,
      clearError: true,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kStaffDisplayNamePref,
        next.staffDisplayName.trim(),
      );
    } catch (_) {}
    try {
      final saved =
          await ref.read(waiterCallApiServiceProvider).updateSettings(next);
      final merged = await _mergeLocalStaffName(
        saved.copyWith(
          staffDisplayName: saved.staffDisplayName.trim().isEmpty
              ? next.staffDisplayName
              : saved.staffDisplayName,
        ),
      );
      state = state.copyWith(
        isSavingSettings: false,
        settings: merged,
        lastNotice: 'Pengaturan QR Panggil Waiters tersimpan.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSavingSettings: false,
        lastNotice: 'Pengaturan disimpan lokal (mode offline).',
      );
      return false;
    }
  }

  void toggleShiftOnline(bool online) {
    state = state.copyWith(isShiftOnline: online);
    if (online && _businessAuthorized && !_isTestEnv) {
      unawaited(connectAndLoad());
    } else {
      _stopSyncPolling();
      _teardownWs();
      state = state.copyWith(isWsConnected: false);
      _syncBellAudio();
    }
  }

  void toggleLocalMute() {
    state = state.copyWith(isMutedLocally: !state.isMutedLocally);
    _syncBellAudio();
  }

  void simulateDemoCall({
    String seatLabel = 'Meja 04',
    String zoneArea = 'Outdoor',
    WaiterCallReason reason = WaiterCallReason.extraOrder,
    String? note = 'Minta tambah es batu & sedotan',
  }) {
    final demo = WaiterCallItem(
      id: 'demo-${DateTime.now().millisecondsSinceEpoch}',
      storeId: state.settings.storeId,
      seatId: 'demo-seat-04',
      seatLabel: seatLabel,
      zoneArea: zoneArea,
      reason: reason,
      guestNote: note,
      status: WaiterCallStatus.ringing,
      ringCount: 1,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(
      activeCalls: [demo, ...state.activeCalls],
      isMutedLocally: false,
      lastNotice: 'Simulasi bel $seatLabel berdering!',
    );
    unawaited(_audio.playSinglePreviewBell());
    _syncBellAudio();
  }

  Future<void> triggerTestBell({bool preferServer = true}) async {
    unawaited(_audio.playSinglePreviewBell());
    if (preferServer && !_isTestEnv && _businessAuthorized) {
      try {
        final created =
            await ref.read(waiterCallApiServiceProvider).triggerTestRing();
        final list = [created, ...state.activeCalls.where((c) => c.id != created.id)];
        state = state.copyWith(
          activeCalls: list,
          isMutedLocally: false,
          lastNotice: 'Uji bel server untuk ${created.seatLabel} berdering!',
        );
        _syncBellAudio();
        return;
      } catch (_) {}
    }
    simulateDemoCall();
  }

  void clearNotice() {
    state = state.copyWith(clearNotice: true);
  }

  void _teardownWs() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _wsSub?.cancel();
    _wsSub = null;
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }
}
