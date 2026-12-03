import 'package:flutter/material.dart';

String buildPublicWaiterCallUrl(String cafeSlug, String seatSlug) {
  final c = cafeSlug.trim().isEmpty ? 'coffee-labs' : cafeSlug.trim().toLowerCase();
  final s = seatSlug.trim().isEmpty ? 'meja-01' : seatSlug.trim().toLowerCase();
  return 'https://brewingcoffee.vercel.app/call/$c/$s';
}

enum WaiterCallReason {
  generalAssistance('GENERAL_ASSISTANCE', 'Bantuan Umum', Icons.notifications_active_rounded),
  extraOrder('EXTRA_ORDER', 'Pesan Tambahan', Icons.add_shopping_cart_rounded),
  requestBill('REQUEST_BILL', 'Minta Bill', Icons.receipt_long_rounded),
  waterOrTissue('WATER_OR_TISSUE', 'Air / Tisu', Icons.water_drop_rounded),
  cleanTable('CLEAN_TABLE', 'Bersihkan Meja', Icons.cleaning_services_rounded);

  final String apiValue;
  final String labelId;
  final IconData icon;
  const WaiterCallReason(this.apiValue, this.labelId, this.icon);

  static WaiterCallReason fromApi(String? raw) {
    final up = (raw ?? '').trim().toUpperCase();
    for (final v in values) {
      if (v.apiValue == up) return v;
    }
    return WaiterCallReason.generalAssistance;
  }
}

enum WaiterCallStatus {
  ringing('RINGING'),
  escalatedUrgent('ESCALATED_URGENT'),
  acknowledged('ACKNOWLEDGED'),
  resolved('RESOLVED'),
  cancelledByGuest('CANCELLED_BY_GUEST'),
  expired('EXPIRED');

  final String apiValue;
  const WaiterCallStatus(this.apiValue);

  bool get isRinging =>
      this == WaiterCallStatus.ringing || this == WaiterCallStatus.escalatedUrgent;

  static WaiterCallStatus fromApi(String? raw) {
    final up = (raw ?? '').trim().toUpperCase();
    for (final v in values) {
      if (v.apiValue == up) return v;
    }
    return WaiterCallStatus.ringing;
  }
}

enum WaiterStickerTemplate {
  darkAcrylic(
    'DARK_ACRYLIC',
    'Akrilik Gelap',
    Color(0xFF16120F),
    Color(0xFFFFFFFF),
    Color(0xFFD4A373),
  ),
  warmCream(
    'WARM_CREAM',
    'Krem Spesialti',
    Color(0xFFFAF3E8),
    Color(0xFF2C1810),
    Color(0xFF5D3A1A),
  ),
  emeraldConcierge(
    'EMERALD_CONCIERGE',
    'Emerald Bell',
    Color(0xFF064E3B),
    Color(0xFFFFFFFF),
    Color(0xFF6EE7B7),
  ),
  matchaEditorial(
    'MATCHA_EDITORIAL',
    'Matcha Soft',
    Color(0xFFF1F7F2),
    Color(0xFF1B3B2B),
    Color(0xFF2D6A4F),
  ),
  terracottaRoast(
    'TERRACOTTA_ROAST',
    'Terracotta',
    Color(0xFFFCF3EC),
    Color(0xFF3E1F13),
    Color(0xFFC2410C),
  ),
  midnightBrass(
    'MIDNIGHT_BRASS',
    'Midnight Navy',
    Color(0xFF0F172A),
    Color(0xFFF8FAFC),
    Color(0xFFF59E0B),
  ),
  berryVelvet(
    'BERRY_VELVET',
    'Berry Rose',
    Color(0xFFFDF2F8),
    Color(0xFF4A1942),
    Color(0xFFBE185D),
  ),
  porcelainNoir(
    'PORCELAIN_NOIR',
    'Minimalist Mono',
    Color(0xFFFFFFFF),
    Color(0xFF111827),
    Color(0xFF111827),
  );

  final String id;
  final String label;
  final Color bgColor;
  final Color fgColor;
  final Color accentColor;
  const WaiterStickerTemplate(
    this.id,
    this.label,
    this.bgColor,
    this.fgColor,
    this.accentColor,
  );
}

class WaiterCallItem {
  final String id;
  final String storeId;
  final String seatId;
  final String seatLabel;
  final String zoneArea;
  final WaiterCallReason reason;
  final String? guestNote;
  final WaiterCallStatus status;
  final int ringCount;
  final String? quickReplyMessage;
  final String? claimedByName;
  final DateTime createdAt;
  final DateTime? escalatedAt;
  final DateTime? acknowledgedAt;
  final int? ackLatencyMs;

  const WaiterCallItem({
    required this.id,
    required this.storeId,
    required this.seatId,
    required this.seatLabel,
    required this.zoneArea,
    required this.reason,
    this.guestNote,
    required this.status,
    this.ringCount = 1,
    this.quickReplyMessage,
    this.claimedByName,
    required this.createdAt,
    this.escalatedAt,
    this.acknowledgedAt,
    this.ackLatencyMs,
  });

  bool get isRinging => status.isRinging;

  WaiterCallItem copyWith({
    WaiterCallStatus? status,
    int? ringCount,
    String? quickReplyMessage,
    String? claimedByName,
    DateTime? escalatedAt,
    DateTime? acknowledgedAt,
    int? ackLatencyMs,
  }) {
    return WaiterCallItem(
      id: id,
      storeId: storeId,
      seatId: seatId,
      seatLabel: seatLabel,
      zoneArea: zoneArea,
      reason: reason,
      guestNote: guestNote,
      status: status ?? this.status,
      ringCount: ringCount ?? this.ringCount,
      quickReplyMessage: quickReplyMessage ?? this.quickReplyMessage,
      claimedByName: claimedByName ?? this.claimedByName,
      createdAt: createdAt,
      escalatedAt: escalatedAt ?? this.escalatedAt,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      ackLatencyMs: ackLatencyMs ?? this.ackLatencyMs,
    );
  }

  factory WaiterCallItem.fromJson(Map<String, dynamic> j) {
    return WaiterCallItem(
      id: (j['id'] ?? '').toString(),
      storeId: (j['store_id'] ?? '').toString(),
      seatId: (j['seat_id'] ?? '').toString(),
      seatLabel: (j['seat_label'] ?? j['seat_label_snapshot'] ?? 'Meja 01').toString(),
      zoneArea: (j['zone_area'] ?? j['zone_area_snapshot'] ?? 'Indoor').toString(),
      reason: WaiterCallReason.fromApi(j['reason_kind']?.toString()),
      guestNote: j['guest_note']?.toString(),
      status: WaiterCallStatus.fromApi(j['status']?.toString()),
      ringCount: ((j['ring_count'] as num?) ?? 1).toInt(),
      quickReplyMessage: j['quick_reply_message']?.toString(),
      claimedByName: j['claimed_by_name']?.toString(),
      createdAt: DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
      escalatedAt: DateTime.tryParse(j['escalated_at']?.toString() ?? ''),
      acknowledgedAt: DateTime.tryParse(j['acknowledged_at']?.toString() ?? ''),
      ackLatencyMs: (j['ack_latency_ms'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'store_id': storeId,
        'seat_id': seatId,
        'seat_label': seatLabel,
        'zone_area': zoneArea,
        'reason_kind': reason.apiValue,
        'guest_note': guestNote,
        'status': status.apiValue,
        'ring_count': ringCount,
        'quick_reply_message': quickReplyMessage,
        'claimed_by_name': claimedByName,
        'created_at': createdAt.toUtc().toIso8601String(),
        'escalated_at': escalatedAt?.toUtc().toIso8601String(),
        'acknowledged_at': acknowledgedAt?.toUtc().toIso8601String(),
        'ack_latency_ms': ackLatencyMs,
      };
}

class WaiterCallSettings {
  final String storeId;
  final bool isEnabled;
  final String defaultQuickReplyMessage;
  final String secondaryQuickReplyMessage;
  /// Custom name shown to guests as "Direspons oleh …" (not account username).
  final String staffDisplayName;
  final int escalationTimeoutSec;
  final int cooldownAfterResolveSec;
  final bool enforceOperatingHours;
  final String openTimeLocal;
  final String closeTimeLocal;
  final String timezoneIana;
  final bool requireGeofenceCheck;
  final double? storeLat;
  final double? storeLng;
  final int maxGeofenceMeters;
  final String ringtoneProfile;
  final bool muteWhenAodKioskActive;

  const WaiterCallSettings({
    this.storeId = '',
    this.isEnabled = true,
    this.defaultQuickReplyMessage = 'Baik, Ditunggu!',
    this.secondaryQuickReplyMessage = 'Mohon tunggu 2 menit, kami segera datang!',
    this.staffDisplayName = '',
    this.escalationTimeoutSec = 45,
    this.cooldownAfterResolveSec = 90,
    this.enforceOperatingHours = false,
    this.openTimeLocal = '08:00',
    this.closeTimeLocal = '23:00',
    this.timezoneIana = 'Asia/Jakarta',
    this.requireGeofenceCheck = false,
    this.storeLat,
    this.storeLng,
    this.maxGeofenceMeters = 150,
    this.ringtoneProfile = 'CAFE_BELL_CHIME',
    this.muteWhenAodKioskActive = false,
  });

  String resolvedStaffDisplayName({String? fallback}) {
    final custom = staffDisplayName.trim();
    if (custom.isNotEmpty) return custom;
    final fb = (fallback ?? '').trim();
    if (fb.isNotEmpty) return fb;
    return 'Barista';
  }

  WaiterCallSettings copyWith({
    bool? isEnabled,
    String? defaultQuickReplyMessage,
    String? secondaryQuickReplyMessage,
    String? staffDisplayName,
    int? escalationTimeoutSec,
    int? cooldownAfterResolveSec,
    bool? enforceOperatingHours,
    String? openTimeLocal,
    String? closeTimeLocal,
    bool? requireGeofenceCheck,
    double? storeLat,
    double? storeLng,
    int? maxGeofenceMeters,
    bool? muteWhenAodKioskActive,
  }) {
    return WaiterCallSettings(
      storeId: storeId,
      isEnabled: isEnabled ?? this.isEnabled,
      defaultQuickReplyMessage:
          defaultQuickReplyMessage ?? this.defaultQuickReplyMessage,
      secondaryQuickReplyMessage:
          secondaryQuickReplyMessage ?? this.secondaryQuickReplyMessage,
      staffDisplayName: staffDisplayName ?? this.staffDisplayName,
      escalationTimeoutSec: escalationTimeoutSec ?? this.escalationTimeoutSec,
      cooldownAfterResolveSec:
          cooldownAfterResolveSec ?? this.cooldownAfterResolveSec,
      enforceOperatingHours: enforceOperatingHours ?? this.enforceOperatingHours,
      openTimeLocal: openTimeLocal ?? this.openTimeLocal,
      closeTimeLocal: closeTimeLocal ?? this.closeTimeLocal,
      timezoneIana: timezoneIana,
      requireGeofenceCheck: requireGeofenceCheck ?? this.requireGeofenceCheck,
      storeLat: storeLat ?? this.storeLat,
      storeLng: storeLng ?? this.storeLng,
      maxGeofenceMeters: maxGeofenceMeters ?? this.maxGeofenceMeters,
      ringtoneProfile: ringtoneProfile,
      muteWhenAodKioskActive:
          muteWhenAodKioskActive ?? this.muteWhenAodKioskActive,
    );
  }

  factory WaiterCallSettings.fromJson(Map<String, dynamic> j) {
    return WaiterCallSettings(
      storeId: (j['store_id'] ?? '').toString(),
      isEnabled: j['is_enabled'] != false,
      defaultQuickReplyMessage:
          (j['default_quick_reply_message'] ?? 'Baik, Ditunggu!').toString(),
      secondaryQuickReplyMessage: (j['secondary_quick_reply_message'] ??
              'Mohon tunggu 2 menit, kami segera datang!')
          .toString(),
      staffDisplayName: (j['staff_display_name'] ??
              j['responder_display_name'] ??
              j['staff_name'] ??
              '')
          .toString(),
      escalationTimeoutSec:
          ((j['escalation_timeout_sec'] as num?) ?? 45).toInt(),
      cooldownAfterResolveSec:
          ((j['cooldown_after_resolve_sec'] as num?) ?? 90).toInt(),
      enforceOperatingHours: j['enforce_operating_hours'] == true,
      openTimeLocal: (j['open_time_local'] ?? '08:00').toString(),
      closeTimeLocal: (j['close_time_local'] ?? '23:00').toString(),
      timezoneIana: (j['timezone_iana'] ?? 'Asia/Jakarta').toString(),
      requireGeofenceCheck: j['require_geofence_check'] == true,
      storeLat: (j['store_lat'] as num?)?.toDouble(),
      storeLng: (j['store_lng'] as num?)?.toDouble(),
      maxGeofenceMeters: ((j['max_geofence_meters'] as num?) ?? 150).toInt(),
      ringtoneProfile: (j['ringtone_profile'] ?? 'CAFE_BELL_CHIME').toString(),
      muteWhenAodKioskActive: j['mute_when_aod_kiosk_active'] == true,
    );
  }

  Map<String, dynamic> toUpdateJson() => {
        'is_enabled': isEnabled,
        'default_quick_reply_message': defaultQuickReplyMessage,
        'secondary_quick_reply_message': secondaryQuickReplyMessage,
        'staff_display_name': staffDisplayName,
        'escalation_timeout_sec': escalationTimeoutSec,
        'cooldown_after_resolve_sec': cooldownAfterResolveSec,
        'enforce_operating_hours': enforceOperatingHours,
        'open_time_local': openTimeLocal,
        'close_time_local': closeTimeLocal,
        'timezone_iana': timezoneIana,
        'require_geofence_check': requireGeofenceCheck,
        'store_lat': storeLat,
        'store_lng': storeLng,
        'max_geofence_meters': maxGeofenceMeters,
        'ringtone_profile': ringtoneProfile,
        'mute_when_aod_kiosk_active': muteWhenAodKioskActive,
      };
}

class WaiterSlaAnalytics {
  final int totalCallsToday;
  final int activeCallsNow;
  final int escalatedCallsToday;
  final int resolvedCallsToday;
  final int avgAckLatencyMs;
  final int avgResolutionMs;
  final int? fastestAckMs;

  const WaiterSlaAnalytics({
    this.totalCallsToday = 0,
    this.activeCallsNow = 0,
    this.escalatedCallsToday = 0,
    this.resolvedCallsToday = 0,
    this.avgAckLatencyMs = 0,
    this.avgResolutionMs = 0,
    this.fastestAckMs,
  });

  factory WaiterSlaAnalytics.fromJson(Map<String, dynamic> j) {
    return WaiterSlaAnalytics(
      totalCallsToday: ((j['total_calls_today'] as num?) ?? 0).toInt(),
      activeCallsNow: ((j['active_calls_now'] as num?) ?? 0).toInt(),
      escalatedCallsToday: ((j['escalated_calls_today'] as num?) ?? 0).toInt(),
      resolvedCallsToday: ((j['resolved_calls_today'] as num?) ?? 0).toInt(),
      avgAckLatencyMs: ((j['avg_ack_latency_ms'] as num?) ?? 0).toInt(),
      avgResolutionMs: ((j['avg_resolution_ms'] as num?) ?? 0).toInt(),
      fastestAckMs: (j['fastest_ack_ms'] as num?)?.toInt(),
    );
  }
}

class WaiterStickerPrintSpec {
  final String seatLabel;
  final String zoneArea;
  final String callUrl;

  const WaiterStickerPrintSpec({
    required this.seatLabel,
    required this.zoneArea,
    required this.callUrl,
  });
}
