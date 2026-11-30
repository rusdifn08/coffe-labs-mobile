import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/dio_client.dart';

class WaiterCallPushHandler {
  WaiterCallPushHandler._();

  static const String channelId = 'waiter_call_urgent_bell';
  static const String iosCategoryId = 'WAITER_CALL_BELL';
  static const String actionAckOnTheWay = 'ACK_ON_THE_WAY';
  static const String actionAckWait2Min = 'ACK_WAIT_2MIN';

  static const AndroidNotificationChannel androidChannel =
      AndroidNotificationChannel(
    channelId,
    'Panggilan Waiters Meja (Prioritas Tinggi)',
    description: 'Bel panggilan pelanggan dari QR meja kafe dengan balas cepat 1-tap.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
    enableLights: true,
    showBadge: true,
  );

  static DarwinNotificationCategory buildIosCategory() {
    return DarwinNotificationCategory(
      iosCategoryId,
      actions: <DarwinNotificationAction>[
        DarwinNotificationAction.plain(
          actionAckOnTheWay,
          'Baik, Ditunggu!',
        ),
        DarwinNotificationAction.plain(
          actionAckWait2Min,
          'Tunggu 2 Mnt',
        ),
      ],
    );
  }

  static Future<void> showUrgentWaiterNotification(
    FlutterLocalNotificationsPlugin plugin,
    Map<String, dynamic> data,
  ) async {
    final callId = (data['call_id'] ?? '').toString().trim();
    if (callId.isEmpty) return;

    final seatLabel = (data['seat_label'] ?? 'Meja Kafe').toString();
    final reasonLabel = (data['reason_label'] ?? 'Bantuan Umum').toString();
    final guestNote = (data['guest_note'] ?? '').toString().trim();
    final isEscalated = data['is_escalated']?.toString() == 'true';
    final quickDefault =
        (data['quick_reply_default'] ?? 'Baik, Ditunggu!').toString();
    final quickSecondary = (data['quick_reply_secondary'] ??
            'Mohon tunggu 2 menit, kami segera datang!')
        .toString();

    final title = (data['title']?.toString().trim().isNotEmpty ?? false)
        ? data['title'].toString()
        : (isEscalated ? 'PRIORITAS! $seatLabel Memanggil' : 'PANGGILAN $seatLabel!');
    final body = (data['body']?.toString().trim().isNotEmpty ?? false)
        ? data['body'].toString()
        : (guestNote.isNotEmpty ? '$reasonLabel • "$guestNote"' : reasonLabel);

    final notifId = _notifIdForCall(callId);
    final payloadJson = jsonEncode({
      'type': 'WAITER_CALL_RING',
      'call_id': callId,
      'seat_label': seatLabel,
      'quick_reply_default': quickDefault,
      'quick_reply_secondary': quickSecondary,
      'deep_link_path': '/waiter-call',
    });

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        androidChannel.name,
        channelDescription: androidChannel.description,
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        fullScreenIntent: true,
        playSound: true,
        enableVibration: true,
        autoCancel: false,
        ongoing: true,
        tag: 'waiter_$callId',
        ticker: '$title: $body',
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            actionAckOnTheWay,
            quickDefault,
            showsUserInterface: false,
            cancelNotification: true,
          ),
          const AndroidNotificationAction(
            actionAckWait2Min,
            'Tunggu 2 Mnt',
            showsUserInterface: false,
            cancelNotification: true,
          ),
        ],
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
        categoryIdentifier: iosCategoryId,
      ),
    );

    await plugin.show(
      id: notifId,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payloadJson,
    );
  }

  static Future<void> cancelCallNotification(
    FlutterLocalNotificationsPlugin plugin,
    String callId,
  ) async {
    final trimmed = callId.trim();
    if (trimmed.isEmpty) return;
    await plugin
        .cancel(id: _notifIdForCall(trimmed), tag: 'waiter_$trimmed')
        .catchError((_) {});
  }

  static Future<bool> handleActionResponse(
    String actionId,
    String? rawPayload,
  ) async {
    if (actionId != actionAckOnTheWay && actionId != actionAckWait2Min) {
      return false;
    }
    if (rawPayload == null || rawPayload.trim().isEmpty) return false;
    try {
      final decoded = jsonDecode(rawPayload) as Map<String, dynamic>;
      final callId = (decoded['call_id'] ?? '').toString().trim();
      if (callId.isEmpty) return false;

      final reply = actionId == actionAckWait2Min
          ? (decoded['quick_reply_secondary'] ??
                  'Mohon tunggu 2 menit, kami segera datang!')
              .toString()
          : (decoded['quick_reply_default'] ?? 'Baik, Ditunggu!').toString();

      await executeBackgroundAck(callId: callId, quickReplyMessage: reply);
      return true;
    } catch (e) {
      debugPrint('⚠️ WaiterCall background action gagal: $e');
      return false;
    }
  }

  static Future<void> executeBackgroundAck({
    required String callId,
    required String quickReplyMessage,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('coffeehub_auth_token_v1') ??
        prefs.getString('coffeehub_auth_jwt_token');
    if (token == null || token.trim().isEmpty) return;

    final baseUrl = await AuthAndRefreshInterceptor.resolveActiveBaseUrl();
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
    await dio.post<dynamic>(
      '/api/v1/waiter-call/$callId/ack',
      data: {'quick_reply_message': quickReplyMessage},
    );
  }

  static int _notifIdForCall(String callId) =>
      ('WAITER_BELL:$callId'.hashCode) & 0x7fffffff;
}
