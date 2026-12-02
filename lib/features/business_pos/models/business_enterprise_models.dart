class BusinessHomeCardPref {
  final String id;
  final bool isVisible;
  final bool isPinned;
  final int order;
  final String customSubtitle;
  final int accentIndex;

  const BusinessHomeCardPref({
    required this.id,
    this.isVisible = true,
    this.isPinned = false,
    required this.order,
    this.customSubtitle = '',
    this.accentIndex = 0,
  });

  static const List<String> defaultModuleOrder = [
    'pos_kasir',
    'live_brew',
    'waiter_call',
    'radar_system',
    'finance_report',
    'stock_opname',
    'display_kiosk',
    'table_qr_suite',
    'seller_hub',
    'settings_staff',
  ];

  static List<BusinessHomeCardPref> defaults() {
    const defaultAccents = <String, int>{
      'pos_kasir': 0,
      'live_brew': 1,
      'waiter_call': 2,
      'radar_system': 3,
      'finance_report': 4,
      'stock_opname': 5,
      'display_kiosk': 0,
      'table_qr_suite': 1,
      'seller_hub': 2,
      'settings_staff': 3,
    };
    return List<BusinessHomeCardPref>.generate(defaultModuleOrder.length, (i) {
      final id = defaultModuleOrder[i];
      return BusinessHomeCardPref(
        id: id,
        isVisible: true,
        isPinned: false,
        order: i,
        accentIndex: defaultAccents[id] ?? (i % 6),
      );
    });
  }

  BusinessHomeCardPref copyWith({
    bool? isVisible,
    bool? isPinned,
    int? order,
    String? customSubtitle,
    int? accentIndex,
  }) {
    return BusinessHomeCardPref(
      id: id,
      isVisible: isVisible ?? this.isVisible,
      isPinned: isPinned ?? this.isPinned,
      order: order ?? this.order,
      customSubtitle: customSubtitle ?? this.customSubtitle,
      accentIndex: accentIndex ?? this.accentIndex,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'isVisible': isVisible,
        'isPinned': isPinned,
        'order': order,
        'customSubtitle': customSubtitle,
        'accentIndex': accentIndex,
      };

  factory BusinessHomeCardPref.fromJson(Map<String, dynamic> json) {
    return BusinessHomeCardPref(
      id: json['id']?.toString() ?? 'pos_kasir',
      isVisible: json['isVisible'] != false,
      isPinned: json['isPinned'] == true,
      order: (json['order'] as num?)?.toInt() ?? 0,
      customSubtitle: json['customSubtitle']?.toString() ?? '',
      accentIndex: ((json['accentIndex'] as num?)?.toInt() ?? 0).clamp(0, 5),
    );
  }
}

class BusinessEnterpriseSettings {
  final int dailyTargetRp;
  final double taxPercent;
  final double serviceChargePercent;
  final int openingCashRp;
  final String activeBaristaName;
  final List<String> baristaRoster;
  final bool autoDeductStock;
  final int waiterSlaSeconds;
  final bool showOperationalInsights;
  final bool compactCardGrid;
  final String storeAddress;
  final String receiptFooter;

  const BusinessEnterpriseSettings({
    this.dailyTargetRp = 2000000,
    this.taxPercent = 0.0,
    this.serviceChargePercent = 0.0,
    this.openingCashRp = 500000,
    this.activeBaristaName = 'Labs Business Demo',
    this.baristaRoster = const [
      'Labs Business Demo',
      'Barista Shift Pagi',
      'Barista Shift Sore',
    ],
    this.autoDeductStock = true,
    this.waiterSlaSeconds = 30,
    this.showOperationalInsights = true,
    this.compactCardGrid = false,
    this.storeAddress = 'Coffee Labs Slow Bar & Roastery',
    this.receiptFooter = 'Terima kasih telah menikmati kopi kami!',
  });

  BusinessEnterpriseSettings copyWith({
    int? dailyTargetRp,
    double? taxPercent,
    double? serviceChargePercent,
    int? openingCashRp,
    String? activeBaristaName,
    List<String>? baristaRoster,
    bool? autoDeductStock,
    int? waiterSlaSeconds,
    bool? showOperationalInsights,
    bool? compactCardGrid,
    String? storeAddress,
    String? receiptFooter,
  }) {
    return BusinessEnterpriseSettings(
      dailyTargetRp: dailyTargetRp ?? this.dailyTargetRp,
      taxPercent: taxPercent ?? this.taxPercent,
      serviceChargePercent: serviceChargePercent ?? this.serviceChargePercent,
      openingCashRp: openingCashRp ?? this.openingCashRp,
      activeBaristaName: activeBaristaName ?? this.activeBaristaName,
      baristaRoster: baristaRoster ?? this.baristaRoster,
      autoDeductStock: autoDeductStock ?? this.autoDeductStock,
      waiterSlaSeconds: waiterSlaSeconds ?? this.waiterSlaSeconds,
      showOperationalInsights: showOperationalInsights ?? this.showOperationalInsights,
      compactCardGrid: compactCardGrid ?? this.compactCardGrid,
      storeAddress: storeAddress ?? this.storeAddress,
      receiptFooter: receiptFooter ?? this.receiptFooter,
    );
  }

  Map<String, dynamic> toJson() => {
        'dailyTargetRp': dailyTargetRp,
        'taxPercent': taxPercent,
        'serviceChargePercent': serviceChargePercent,
        'openingCashRp': openingCashRp,
        'activeBaristaName': activeBaristaName,
        'baristaRoster': baristaRoster,
        'autoDeductStock': autoDeductStock,
        'waiterSlaSeconds': waiterSlaSeconds,
        'showOperationalInsights': showOperationalInsights,
        'compactCardGrid': compactCardGrid,
        'storeAddress': storeAddress,
        'receiptFooter': receiptFooter,
      };

  factory BusinessEnterpriseSettings.fromJson(Map<String, dynamic> json) {
    final rosterRaw = json['baristaRoster'];
    final roster = rosterRaw is List && rosterRaw.isNotEmpty
        ? rosterRaw.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList()
        : const ['Labs Business Demo', 'Barista Shift Pagi', 'Barista Shift Sore'];

    return BusinessEnterpriseSettings(
      dailyTargetRp: (json['dailyTargetRp'] as num?)?.toInt() ?? 2000000,
      taxPercent: (json['taxPercent'] as num?)?.toDouble() ?? 0.0,
      serviceChargePercent: (json['serviceChargePercent'] as num?)?.toDouble() ?? 0.0,
      openingCashRp: (json['openingCashRp'] as num?)?.toInt() ?? 500000,
      activeBaristaName: json['activeBaristaName']?.toString() ?? 'Labs Business Demo',
      baristaRoster: roster,
      autoDeductStock: json['autoDeductStock'] != false,
      waiterSlaSeconds: (json['waiterSlaSeconds'] as num?)?.toInt() ?? 30,
      showOperationalInsights: json['showOperationalInsights'] != false,
      compactCardGrid: json['compactCardGrid'] == true,
      storeAddress: json['storeAddress']?.toString() ?? 'Coffee Labs Slow Bar & Roastery',
      receiptFooter:
          json['receiptFooter']?.toString() ?? 'Terima kasih telah menikmati kopi kami!',
    );
  }
}

class BusinessFinanceEntry {
  final String id;
  final String title;
  final String category;
  final int amountRp;
  final int cogsRp;
  final bool isIncome;
  final String paymentMethod;
  final String customerOrTable;
  final String orderNumber;
  final int cupsCount;
  final int discountRp;
  final DateTime timestamp;

  const BusinessFinanceEntry({
    required this.id,
    required this.title,
    required this.category,
    required this.amountRp,
    this.cogsRp = 0,
    required this.isIncome,
    this.paymentMethod = 'Cash',
    this.customerOrTable = '',
    this.orderNumber = '',
    this.cupsCount = 0,
    this.discountRp = 0,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'amountRp': amountRp,
        'cogsRp': cogsRp,
        'isIncome': isIncome,
        'paymentMethod': paymentMethod,
        'customerOrTable': customerOrTable,
        'orderNumber': orderNumber,
        'cupsCount': cupsCount,
        'discountRp': discountRp,
        'timestamp': timestamp.toIso8601String(),
      };

  factory BusinessFinanceEntry.fromJson(Map<String, dynamic> json) {
    return BusinessFinanceEntry(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Transaksi Kedai',
      category: json['category']?.toString() ?? 'Penjualan POS',
      amountRp: (json['amountRp'] as num?)?.toInt() ?? 0,
      cogsRp: (json['cogsRp'] as num?)?.toInt() ?? 0,
      isIncome: json['isIncome'] != false,
      paymentMethod: json['paymentMethod']?.toString() ?? 'Cash',
      customerOrTable: json['customerOrTable']?.toString() ?? '',
      orderNumber: json['orderNumber']?.toString() ?? '',
      cupsCount: (json['cupsCount'] as num?)?.toInt() ?? 0,
      discountRp: (json['discountRp'] as num?)?.toInt() ?? 0,
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class ParkedPosOrder {
  final String id;
  final String tableLabel;
  final String orderType;
  final String customerName;
  final List<Map<String, dynamic>> itemsJson;
  final int discountAmount;
  final int totalEstimateRp;
  final DateTime createdAt;

  const ParkedPosOrder({
    required this.id,
    required this.tableLabel,
    required this.orderType,
    required this.customerName,
    required this.itemsJson,
    this.discountAmount = 0,
    this.totalEstimateRp = 0,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'tableLabel': tableLabel,
        'orderType': orderType,
        'customerName': customerName,
        'itemsJson': itemsJson,
        'discountAmount': discountAmount,
        'totalEstimateRp': totalEstimateRp,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ParkedPosOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = json['itemsJson'];
    final items = rawItems is List
        ? rawItems.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
        : <Map<String, dynamic>>[];

    return ParkedPosOrder(
      id: json['id']?.toString() ?? '',
      tableLabel: json['tableLabel']?.toString() ?? 'Meja Bar',
      orderType: json['orderType']?.toString() ?? 'Dine-In',
      customerName: json['customerName']?.toString() ?? 'Tamu Meja',
      itemsJson: items,
      discountAmount: (json['discountAmount'] as num?)?.toInt() ?? 0,
      totalEstimateRp: (json['totalEstimateRp'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
