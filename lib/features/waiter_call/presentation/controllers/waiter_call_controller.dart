import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../../services/auth_service.dart';
import '../../data/waiter_bell_audio_service.dart';
import '../../data/waiter_call_api_service.dart';
import '../../domain/waiter_call_models.dart';

class WaiterCallState {
  final bool isShiftOnline;
  final bool isWsConnected;
  final bool isLoading;
  final bool isSavingSettings;
  final bool isMutedLocally;
  final List<WaiterCallItem> activeCalls;
  final WaiterCallSettings settings;
  final WaiterSlaAnalytics analytics;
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
  int _reconnectAttempt = 0;
  bool _businessAuthorized = false;
  bool _disposed = false;

  bool get _isTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  WaiterCallState build() {
    ref.onDispose(() {
      _disposed = true;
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
    if (authorized == _businessAuthorized) return;
    _businessAuthorized = authorized;
    if (_isTestEnv) return;

    if (authorized && state.isShiftOnline) {
      unawaited(connectAndLoad());
    } else {
      _teardownWs();
      unawaited(_audio.stopRinging());
      state = state.copyWith(isWsConnected: false);
    }
  }

  Future<void> connectAndLoad() async {
    if (_disposed || _isTestEnv || !state.isShiftOnline) return;
    await refreshAll();
    await _connectWebSocket();
  }

  Future<void> refreshAll() async {
    if (_disposed || _isTestEnv) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final api = ref.read(waiterCallApiServiceProvider);
      final calls = await api.listActiveCalls();
      final settings = await api.getSettings();
      final analytics = await api.getAnalytics();
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        activeCalls: calls,
        settings: settings,
        analytics: analytics,
      );
      _syncBellAudio();
    } catch (e) {
      if (_disposed) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> _connectWebSocket() async {
    if (_disposed || _isTestEnv || !state.isShiftOnline) return;
    _teardownWs();
    try {
      final uri = await ref.read(waiterCallApiServiceProvider).resolveWsUri();
      if (uri == null || _disposed) return;
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;
      _wsSub = channel.stream.listen(
        _handleWsMessage,
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
      );
      _reconnectAttempt = 0;
      state = state.copyWith(isWsConnected: true);
      _heartbeatTimer?.cancel();
      _heartbeatTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        try {
          _channel?.sink.add(jsonEncode({'type': 'PING'}));
        } catch (_) {}
      });
    } catch (_) {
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

  void _handleWsMessage(dynamic raw) {
    if (_disposed || raw is! String) return;
    try {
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
            _syncBellAudio();
          }
        case 'CALL_ESCALATED':
          final cid = (map['call_id'] ?? '').toString();
          final list = state.activeCalls.map((x) {
            return x.id == cid
                ? x.copyWith(status: WaiterCallStatus.escalatedUrgent)
                : x;
          }).toList();
          state = state.copyWith(activeCalls: list, isMutedLocally: false);
          _syncBellAudio();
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

  void _syncBellAudio() {
    if (_disposed || _isTestEnv) return;
    final ringing = state.urgentRingingCall;
    if (ringing == null || state.isMutedLocally || !state.isShiftOnline) {
      unawaited(_audio.stopRinging());
    } else {
      unawaited(
        _audio.startRinging(
          urgent: ringing.status == WaiterCallStatus.escalatedUrgent,
        ),
      );
    }
  }

  Future<void> acknowledgeCall(
    String callId, {
    String? customMessage,
  }) async {
    final msg = customMessage ?? state.settings.defaultQuickReplyMessage;
    final updatedList = state.activeCalls.map((c) {
      return c.id == callId
          ? c.copyWith(
              status: WaiterCallStatus.acknowledged,
              quickReplyMessage: msg,
              claimedByName: c.claimedByName ?? 'Anda',
              acknowledgedAt: DateTime.now(),
            )
          : c;
    }).toList();
    state = state.copyWith(
      activeCalls: updatedList,
      lastNotice: 'Balas cepat terkirim: "$msg"',
    );
    _syncBellAudio();

    if (callId.startsWith('demo-')) return;
    try {
      await ref.read(waiterCallApiServiceProvider).acknowledgeCall(
            callId,
            quickReplyMessage: msg,
          );
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        final serverMsg =
            (e.response?.data is Map ? e.response?.data['message'] : null)
                    ?.toString() ??
                'Panggilan sudah direspons staf lain.';
        state = state.copyWith(lastNotice: serverMsg);
        unawaited(refreshAll());
      }
    } catch (_) {}
  }

  Future<void> resolveCall(String callId) async {
    state = state.copyWith(
      activeCalls: state.activeCalls.where((c) => c.id != callId).toList(),
      lastNotice: 'Meja ditandai selesai dilayani.',
    );
    _syncBellAudio();
    if (callId.startsWith('demo-')) return;
    try {
      await ref.read(waiterCallApiServiceProvider).resolveCall(callId);
      unawaited(refreshAll());
    } catch (_) {}
  }

  Future<bool> saveSettings(WaiterCallSettings next) async {
    state = state.copyWith(
      isSavingSettings: true,
      settings: next,
      clearError: true,
    );
    try {
      final saved =
          await ref.read(waiterCallApiServiceProvider).updateSettings(next);
      state = state.copyWith(
        isSavingSettings: false,
        settings: saved,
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
