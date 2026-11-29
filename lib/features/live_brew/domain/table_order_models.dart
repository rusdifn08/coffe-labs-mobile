import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'live_brew_mirror_models.dart';

enum OrderItemStationKind {
  kitchenFood('KITCHEN_FOOD', 'Makanan', '🍝', 10),
  pastryBakery('PASTRY_BAKERY', 'Pastry', '🥐', 3),
  barDrink('BAR_DRINK', 'Minuman Bar', '🥤', 5),
  manualBrewLive('MANUAL_BREW_LIVE', 'Manual Brew', '☕', 4);

  final String apiValue;
  final String labelId;
  final String emoji;
  final int defaultEtaMinutes;

  const OrderItemStationKind(
    this.apiValue,
    this.labelId,
    this.emoji,
    this.defaultEtaMinutes,
  );

  static OrderItemStationKind fromApi(String? raw) {
    final upper = (raw ?? '').trim().toUpperCase();
    for (final v in values) {
      if (v.apiValue == upper) return v;
    }
    return OrderItemStationKind.barDrink;
  }

  List<TableOrderItemStatus> get statusFlow {
    switch (this) {
      case OrderItemStationKind.kitchenFood:
        return const [
          TableOrderItemStatus.queued,
          TableOrderItemStatus.cooking,
          TableOrderItemStatus.plating,
          TableOrderItemStatus.readyToServe,
          TableOrderItemStatus.served,
        ];
      case OrderItemStationKind.pastryBakery:
      case OrderItemStationKind.barDrink:
        return const [
          TableOrderItemStatus.queued,
          TableOrderItemStatus.preparing,
          TableOrderItemStatus.readyToServe,
          TableOrderItemStatus.served,
        ];
      case OrderItemStationKind.manualBrewLive:
        return const [
          TableOrderItemStatus.queued,
          TableOrderItemStatus.brewingLive,
          TableOrderItemStatus.readyToServe,
          TableOrderItemStatus.served,
        ];
    }
  }
}

enum TableOrderItemStatus {
  queued('QUEUED', 'Antre', Color(0xFF6B7280), true, false),
  cooking('COOKING', 'Sedang Dimasak', Color(0xFFEA580C), true, false),
  preparing('PREPARING', 'Sedang Dibuatkan', Color(0xFFD97706), true, false),
  brewingLive('BREWING_LIVE', 'Sedang Diseduh Live', Color(0xFFDC2626), true, false),
  plating('PLATING', 'Sedang Disajikan', Color(0xFF7C3AED), true, false),
  readyToServe('READY_TO_SERVE', 'Siap Diantar', Color(0xFF16A34A), false, false),
  served('SERVED', 'Sudah Diterima', Color(0xFF15803D), false, true),
  cancelled('CANCELLED', 'Dibatalkan', Color(0xFF9CA3AF), false, true);

  final String apiValue;
  final String labelId;
  final Color badgeColor;
  final bool isProcessing;
  final bool isTerminal;

  const TableOrderItemStatus(
    this.apiValue,
    this.labelId,
    this.badgeColor,
    this.isProcessing,
    this.isTerminal,
  );

  static TableOrderItemStatus fromApi(String? raw) {
    final upper = (raw ?? '').trim().toUpperCase();
    for (final v in values) {
      if (v.apiValue == upper) return v;
    }
    return TableOrderItemStatus.queued;
  }
}

class TableOrderItemModel {
  final String id;
  final String orderId;
  final String seatId;
  final OrderItemStationKind stationKind;
  final String itemName;
  final int quantity;
  final String? variantNotes;
  final TableOrderItemStatus status;
  final String statusLabelId;
  final int estimatedMinutes;
  final int statusStartedServerMs;
  final int? etaTargetServerMs;
  final int? readyServerMs;
  final int? servedServerMs;
  final String? linkedLiveBrewSessionId;

  const TableOrderItemModel({
    required this.id,
    required this.orderId,
    required this.seatId,
    required this.stationKind,
    required this.itemName,
    this.quantity = 1,
    this.variantNotes,
    required this.status,
    required this.statusLabelId,
    this.estimatedMinutes = 5,
    required this.statusStartedServerMs,
    this.etaTargetServerMs,
    this.readyServerMs,
    this.servedServerMs,
    this.linkedLiveBrewSessionId,
  });

  bool get hasCountdown =>
      (status == TableOrderItemStatus.cooking ||
          status == TableOrderItemStatus.preparing ||
          status == TableOrderItemStatus.plating) &&
      etaTargetServerMs != null;

  int remainingEtaMs(int serverNowMs) {
    final target = etaTargetServerMs;
    if (target == null) return 0;
    return math.max(0, target - serverNowMs);
  }

  double cookingProgress(int serverNowMs) {
    final target = etaTargetServerMs;
    if (target == null) return status == TableOrderItemStatus.readyToServe || status == TableOrderItemStatus.served ? 1.0 : 0.0;
    final total = math.max(1000, target - statusStartedServerMs);
    final elapsed = math.max(0, serverNowMs - statusStartedServerMs);
    return (elapsed / total).clamp(0.0, 1.0);
  }

  String etaDisplayLabel(int serverNowMs) {
    if (status == TableOrderItemStatus.readyToServe) {
      return 'Siap diantar ke meja!';
    }
    if (status == TableOrderItemStatus.served) {
      return 'Sudah diterima tamu';
    }
    if (status == TableOrderItemStatus.brewingLive) {
      return 'Seduhan Live 1:1 berlangsung';
    }
    if (status == TableOrderItemStatus.queued) {
      return estimatedMinutes > 0 ? 'Antrean · Est. $estimatedMinutes mnt' : 'Masuk antrean';
    }
    final remMs = remainingEtaMs(serverNowMs);
    if (remMs <= 0) {
      return 'Hampir selesai • Sebentar lagi siap!';
    }
    final remSec = (remMs / 1000).ceil();
    if (remSec < 60) {
      return 'Est. $remSec dtk lagi';
    }
    final mins = remSec ~/ 60;
    final secs = remSec % 60;
    return secs > 0 ? 'Est. $mins mnt $secs dtk lagi' : 'Est. $mins mnt lagi';
  }

  factory TableOrderItemModel.fromJson(Map<String, dynamic> j) {
    final st = TableOrderItemStatus.fromApi(j['status']?.toString());
    return TableOrderItemModel(
      id: (j['id'] ?? '').toString(),
      orderId: (j['order_id'] ?? '').toString(),
      seatId: (j['seat_id'] ?? '').toString(),
      stationKind: OrderItemStationKind.fromApi(j['station_kind']?.toString()),
      itemName: (j['item_name'] ?? '').toString(),
      quantity: ((j['quantity'] as num?) ?? 1).toInt(),
      variantNotes: j['variant_notes']?.toString(),
      status: st,
      statusLabelId: (j['status_label_id'] ?? st.labelId).toString(),
      estimatedMinutes: ((j['estimated_minutes'] as num?) ?? 5).toInt(),
      statusStartedServerMs: ((j['status_started_server_ms'] as num?) ?? DateTime.now().millisecondsSinceEpoch).toInt(),
      etaTargetServerMs: (j['eta_target_server_ms'] as num?)?.toInt(),
      readyServerMs: (j['ready_server_ms'] as num?)?.toInt(),
      servedServerMs: (j['served_server_ms'] as num?)?.toInt(),
      linkedLiveBrewSessionId: j['linked_live_brew_session_id']?.toString(),
    );
  }
}

class TableLiveOrderModel {
  final String id;
  final String storeId;
  final String seatId;
  final String? seatLabel;
  final String? zoneArea;
  final String orderNumber;
  final String customerName;
  final String? customerNotes;
  final String overallStatus;
  final int aggregateVersion;
  final List<TableOrderItemModel> items;

  const TableLiveOrderModel({
    required this.id,
    required this.storeId,
    required this.seatId,
    this.seatLabel,
    this.zoneArea,
    required this.orderNumber,
    required this.customerName,
    this.customerNotes,
    this.overallStatus = 'ACTIVE',
    this.aggregateVersion = 1,
    this.items = const [],
  });

  int get processingCount => items.where((i) => i.status.isProcessing).length;
  int get readyCount => items.where((i) => i.status == TableOrderItemStatus.readyToServe).length;

  int? minEtaTargetServerMs(int serverNowMs) {
    int? best;
    for (final it in items) {
      if (it.hasCountdown && it.etaTargetServerMs != null) {
        if (best == null || it.etaTargetServerMs! < best) {
          best = it.etaTargetServerMs!;
        }
      }
    }
    return best;
  }

  factory TableLiveOrderModel.fromJson(Map<String, dynamic> j) {
    final rawItems = j['items'] as List? ?? const [];
    return TableLiveOrderModel(
      id: (j['id'] ?? '').toString(),
      storeId: (j['store_id'] ?? '').toString(),
      seatId: (j['seat_id'] ?? '').toString(),
      seatLabel: j['seat_label']?.toString(),
      zoneArea: j['zone_area']?.toString(),
      orderNumber: (j['order_number'] ?? 'ORD-001').toString(),
      customerName: (j['customer_name'] ?? 'Tamu').toString(),
      customerNotes: j['customer_notes']?.toString(),
      overallStatus: (j['overall_status'] ?? 'ACTIVE').toString(),
      aggregateVersion: ((j['aggregate_version'] as num?) ?? 1).toInt(),
      items: rawItems
          .whereType<Map>()
          .map((e) => TableOrderItemModel.fromJson(e.cast<String, dynamic>()))
          .toList(),
    );
  }
}

class BusinessWorkspaceModel {
  final BusinessBrandingModel branding;
  final List<CafeSeatModel> seats;
  final List<TableLiveOrderModel> activeOrders;
  final int serverEpochMs;

  const BusinessWorkspaceModel({
    required this.branding,
    required this.seats,
    required this.activeOrders,
    required this.serverEpochMs,
  });
}
