import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

enum BusinessGridPreset { compact5x2, balanced4x3, spacious3x4 }

enum BusinessCardStyle { minimalClean, softTint, outlinedPro }

enum BusinessIconStyle { duotoneWarm, monoEspresso, vibrantPro }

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
    'google_review',
    'seller_hub',
    'social_coffee',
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
      'google_review': 5,
      'seller_hub': 2,
      'social_coffee': 4,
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

/// Metadata modul yang dapat dipasang pada slot kustom Navbar Bawah Mobile
/// (`Kiri / Kasir`, `Tengah / Display`, `Kanan / Stock`). Slot 0 (`Home`)
/// dan slot 4 (`Setting`) tetap menjadi jangkar navigasi utama.
class BusinessNavSlotOption {
  final int tabIndex;
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const BusinessNavSlotOption({
    required this.tabIndex,
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  static const List<BusinessNavSlotOption> customizableModules = [
    BusinessNavSlotOption(
      tabIndex: 1,
      label: 'Kasir',
      icon: CupertinoIcons.cart,
      activeIcon: CupertinoIcons.cart_fill,
    ),
    BusinessNavSlotOption(
      tabIndex: 2,
      label: 'Display',
      icon: CupertinoIcons.tv,
      activeIcon: CupertinoIcons.tv_fill,
    ),
    BusinessNavSlotOption(
      tabIndex: 3,
      label: 'Stock',
      icon: CupertinoIcons.archivebox,
      activeIcon: CupertinoIcons.archivebox_fill,
    ),
    BusinessNavSlotOption(
      tabIndex: 5,
      label: 'Live Brew',
      icon: CupertinoIcons.flame,
      activeIcon: CupertinoIcons.flame_fill,
    ),
    BusinessNavSlotOption(
      tabIndex: 6,
      label: 'Waiters',
      icon: CupertinoIcons.bell,
      activeIcon: CupertinoIcons.bell_fill,
    ),
    BusinessNavSlotOption(
      tabIndex: 13,
      label: 'Review',
      icon: Icons.star_outline_rounded,
      activeIcon: Icons.star_rounded,
    ),
    BusinessNavSlotOption(
      tabIndex: 9,
      label: 'QR 3-in-1',
      icon: Icons.qr_code_2_outlined,
      activeIcon: Icons.qr_code_2_rounded,
    ),
    BusinessNavSlotOption(
      tabIndex: 7,
      label: 'Keuangan',
      icon: CupertinoIcons.chart_bar,
      activeIcon: CupertinoIcons.chart_bar_alt_fill,
    ),
    BusinessNavSlotOption(
      tabIndex: 8,
      label: 'Radar',
      icon: Icons.radar_outlined,
      activeIcon: Icons.radar_rounded,
    ),
    BusinessNavSlotOption(
      tabIndex: 10,
      label: 'Seller Hub',
      icon: Icons.storefront_outlined,
      activeIcon: Icons.storefront_rounded,
    ),
    BusinessNavSlotOption(
      tabIndex: 11,
      label: 'Menu',
      icon: CupertinoIcons.square_list,
      activeIcon: CupertinoIcons.square_list_fill,
    ),
    BusinessNavSlotOption(
      tabIndex: 12,
      label: 'Recipes',
      icon: CupertinoIcons.book,
      activeIcon: CupertinoIcons.book_fill,
    ),
    BusinessNavSlotOption(
      tabIndex: 14,
      label: 'Social',
      icon: CupertinoIcons.bubble_left_bubble_right,
      activeIcon: CupertinoIcons.bubble_left_bubble_right_fill,
    ),
  ];

  static BusinessNavSlotOption byTabIndex(
    int tabIndex, {
    int fallbackIndex = 2,
  }) {
    for (final opt in customizableModules) {
      if (opt.tabIndex == tabIndex) return opt;
    }
    for (final opt in customizableModules) {
      if (opt.tabIndex == fallbackIndex) return opt;
    }
    return customizableModules[1];
  }
}

/// Konfigurasi identitas terverifikasi & tampilan custom postingan Business Mode di Social Coffee.
class BusinessSocialProfileConfig {
  final bool verifiedEnabled;
  final String verifiedBadgeTier;
  final String customBadgeLabel;
  final String postCardTheme;
  final String customTagline;
  final String postCtaType;

  const BusinessSocialProfileConfig({
    this.verifiedEnabled = true,
    this.verifiedBadgeTier = 'official_cafe',
    this.customBadgeLabel = 'Official Cafe',
    this.postCardTheme = 'warm_gold',
    this.customTagline = 'Brewed Fresh Daily • Slow Bar & Specialty',
    this.postCtaType = 'cafe_profile',
  });

  String get effectiveBadgeLabel {
    final trimmed = customBadgeLabel.trim();
    if (trimmed.isNotEmpty) return trimmed;
    switch (verifiedBadgeTier) {
      case 'certified_roastery':
        return 'Verified Roastery';
      case 'slow_bar_partner':
        return 'Slow Bar Partner';
      case 'caffee_labs_verified':
      case 'coffee_labs_verified':
        return 'Caffee Labs Verified';
      case 'official_cafe':
      default:
        return 'Official Cafe';
    }
  }

  BusinessSocialProfileConfig copyWith({
    bool? verifiedEnabled,
    String? verifiedBadgeTier,
    String? customBadgeLabel,
    String? postCardTheme,
    String? customTagline,
    String? postCtaType,
  }) {
    return BusinessSocialProfileConfig(
      verifiedEnabled: verifiedEnabled ?? this.verifiedEnabled,
      verifiedBadgeTier: verifiedBadgeTier ?? this.verifiedBadgeTier,
      customBadgeLabel: customBadgeLabel ?? this.customBadgeLabel,
      postCardTheme: postCardTheme ?? this.postCardTheme,
      customTagline: customTagline ?? this.customTagline,
      postCtaType: postCtaType ?? this.postCtaType,
    );
  }

  Map<String, dynamic> toJson() => {
        'verifiedEnabled': verifiedEnabled,
        'verifiedBadgeTier': verifiedBadgeTier,
        'customBadgeLabel': customBadgeLabel,
        'postCardTheme': postCardTheme,
        'customTagline': customTagline,
        'postCtaType': postCtaType,
      };

  factory BusinessSocialProfileConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const BusinessSocialProfileConfig();
    return BusinessSocialProfileConfig(
      verifiedEnabled: json['verifiedEnabled'] != false,
      verifiedBadgeTier:
          json['verifiedBadgeTier']?.toString().trim().isNotEmpty == true
              ? json['verifiedBadgeTier'].toString().trim()
              : 'official_cafe',
      customBadgeLabel:
          json['customBadgeLabel']?.toString() ?? 'Official Cafe',
      postCardTheme:
          json['postCardTheme']?.toString().trim().isNotEmpty == true
              ? json['postCardTheme'].toString().trim()
              : 'warm_gold',
      customTagline: json['customTagline']?.toString() ??
          'Brewed Fresh Daily • Slow Bar & Specialty',
      postCtaType: json['postCtaType']?.toString().trim().isNotEmpty == true
          ? json['postCtaType'].toString().trim()
          : 'cafe_profile',
    );
  }
}

class BusinessEnterpriseSettings {
  static const List<String> allBuiltInMenuCategories = [
    'Coffee',
    'Espresso Based',
    'Manual Brew',
    'Milkbased',
    'Cold Brew',
    'Signature Coffee',
    'Non-Coffee',
    'Minuman',
    'Tea & Matcha',
    'Food',
    'Main Course',
    'Cemilan',
    'Pastry & Bakery',
    'Dessert',
    'Biji Kopi (Retail)',
    'Add-ons & Sirup',
  ];

  static const List<String> defaultEnabledMenuCategories = [
    'Coffee',
    'Espresso Based',
    'Manual Brew',
    'Milkbased',
    'Cold Brew',
    'Non-Coffee',
    'Food',
    'Cemilan',
    'Pastry & Bakery',
  ];

  final int dailyTargetRp;
  final double taxPercent;
  final double serviceChargePercent;
  final int openingCashRp;
  final String activeBaristaName;
  final List<String> baristaRoster;
  final String activeShiftName;
  final List<String> shiftOptions;
  final String cafeStaticQris;
  final bool autoDeductStock;
  final int waiterSlaSeconds;
  final bool showOperationalInsights;
  final bool compactCardGrid;
  final bool showKpiStrip;
  final bool showKpiOmset;
  final bool showKpiTransaksi;
  final bool showKpiCup;
  final bool showKpiRataRata;
  final bool showCardMetric;
  final BusinessGridPreset gridPreset;
  final BusinessCardStyle cardStyle;
  final BusinessIconStyle iconStyle;
  final String storeAddress;
  final String receiptFooter;
  final int posMenuColumns;
  final double posCartWidthPercent;
  final List<String> enabledMenuCategories;
  final List<String> customMenuCategories;
  final int navSlotLeftIndex;
  final int navSlotCenterIndex;
  final int navSlotRightIndex;
  final String financePasswordHash;
  final String financePasswordHint;
  final bool maskHomeKpiByDefault;
  final BusinessSocialProfileConfig socialProfile;

  const BusinessEnterpriseSettings({
    this.dailyTargetRp = 2000000,
    this.taxPercent = 0.0,
    this.serviceChargePercent = 0.0,
    this.openingCashRp = 500000,
    this.activeBaristaName = 'Barista / Owner',
    this.baristaRoster = const ['Barista / Owner'],
    this.activeShiftName = 'Shift Pagi',
    this.shiftOptions = const ['Shift Pagi', 'Shift Siang', 'Shift Sore', 'Shift Malam'],
    this.cafeStaticQris = '',
    this.autoDeductStock = true,
    this.waiterSlaSeconds = 30,
    this.showOperationalInsights = false,
    this.compactCardGrid = true,
    this.showKpiStrip = true,
    this.showKpiOmset = true,
    this.showKpiTransaksi = true,
    this.showKpiCup = true,
    this.showKpiRataRata = true,
    this.showCardMetric = true,
    this.gridPreset = BusinessGridPreset.compact5x2,
    this.cardStyle = BusinessCardStyle.minimalClean,
    this.iconStyle = BusinessIconStyle.duotoneWarm,
    this.storeAddress = '',
    this.receiptFooter = 'Terima kasih telah menikmati kopi kami!',
    this.posMenuColumns = 4,
    this.posCartWidthPercent = 0.38,
    this.enabledMenuCategories = defaultEnabledMenuCategories,
    this.customMenuCategories = const [],
    this.navSlotLeftIndex = 1,
    this.navSlotCenterIndex = 2,
    this.navSlotRightIndex = 3,
    this.financePasswordHash = '',
    this.financePasswordHint = '',
    this.maskHomeKpiByDefault = true,
    this.socialProfile = const BusinessSocialProfileConfig(),
  });

  bool get hasFinancePassword => financePasswordHash.trim().isNotEmpty;

  static String hashFinancePassword(String rawPassword) {
    final normalized = 'coffeelabs_owner_fin_v1:${rawPassword.trim()}';
    return sha256.convert(utf8.encode(normalized)).toString();
  }

  bool verifyFinancePassword(String candidate) {
    if (!hasFinancePassword) return false;
    return hashFinancePassword(candidate) == financePasswordHash;
  }

  List<String> get availableMenuCategories {
    final seen = <String>{};
    final out = <String>[];
    for (final raw in [...enabledMenuCategories, ...customMenuCategories]) {
      final clean = raw.trim();
      if (clean.isEmpty) continue;
      if (seen.add(clean.toLowerCase())) {
        out.add(clean);
      }
    }
    return out.isEmpty ? defaultEnabledMenuCategories : out;
  }

  static int _sanitizeNavSlotIndex(int raw, int fallback) {
    for (final opt in BusinessNavSlotOption.customizableModules) {
      if (opt.tabIndex == raw) return raw;
    }
    return fallback;
  }

  BusinessEnterpriseSettings copyWith({
    int? dailyTargetRp,
    double? taxPercent,
    double? serviceChargePercent,
    int? openingCashRp,
    String? activeBaristaName,
    List<String>? baristaRoster,
    String? activeShiftName,
    List<String>? shiftOptions,
    String? cafeStaticQris,
    bool? autoDeductStock,
    int? waiterSlaSeconds,
    bool? showOperationalInsights,
    bool? compactCardGrid,
    bool? showKpiStrip,
    bool? showKpiOmset,
    bool? showKpiTransaksi,
    bool? showKpiCup,
    bool? showKpiRataRata,
    bool? showCardMetric,
    BusinessGridPreset? gridPreset,
    BusinessCardStyle? cardStyle,
    BusinessIconStyle? iconStyle,
    String? storeAddress,
    String? receiptFooter,
    int? posMenuColumns,
    double? posCartWidthPercent,
    List<String>? enabledMenuCategories,
    List<String>? customMenuCategories,
    int? navSlotLeftIndex,
    int? navSlotCenterIndex,
    int? navSlotRightIndex,
    String? financePasswordHash,
    String? financePasswordHint,
    bool? maskHomeKpiByDefault,
    BusinessSocialProfileConfig? socialProfile,
  }) {
    return BusinessEnterpriseSettings(
      dailyTargetRp: dailyTargetRp ?? this.dailyTargetRp,
      taxPercent: taxPercent ?? this.taxPercent,
      serviceChargePercent: serviceChargePercent ?? this.serviceChargePercent,
      openingCashRp: openingCashRp ?? this.openingCashRp,
      activeBaristaName: activeBaristaName ?? this.activeBaristaName,
      baristaRoster: baristaRoster ?? this.baristaRoster,
      activeShiftName: activeShiftName ?? this.activeShiftName,
      shiftOptions: shiftOptions ?? this.shiftOptions,
      cafeStaticQris: cafeStaticQris ?? this.cafeStaticQris,
      autoDeductStock: autoDeductStock ?? this.autoDeductStock,
      waiterSlaSeconds: waiterSlaSeconds ?? this.waiterSlaSeconds,
      showOperationalInsights:
          showOperationalInsights ?? this.showOperationalInsights,
      compactCardGrid: compactCardGrid ?? this.compactCardGrid,
      showKpiStrip: showKpiStrip ?? this.showKpiStrip,
      showKpiOmset: showKpiOmset ?? this.showKpiOmset,
      showKpiTransaksi: showKpiTransaksi ?? this.showKpiTransaksi,
      showKpiCup: showKpiCup ?? this.showKpiCup,
      showKpiRataRata: showKpiRataRata ?? this.showKpiRataRata,
      showCardMetric: showCardMetric ?? this.showCardMetric,
      gridPreset: gridPreset ?? this.gridPreset,
      cardStyle: cardStyle ?? this.cardStyle,
      iconStyle: iconStyle ?? this.iconStyle,
      storeAddress: storeAddress ?? this.storeAddress,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      posMenuColumns: (posMenuColumns ?? this.posMenuColumns).clamp(2, 6),
      posCartWidthPercent:
          (posCartWidthPercent ?? this.posCartWidthPercent).clamp(0.28, 0.48),
      enabledMenuCategories: enabledMenuCategories ?? this.enabledMenuCategories,
      customMenuCategories: customMenuCategories ?? this.customMenuCategories,
      navSlotLeftIndex: _sanitizeNavSlotIndex(
        navSlotLeftIndex ?? this.navSlotLeftIndex,
        1,
      ),
      navSlotCenterIndex: _sanitizeNavSlotIndex(
        navSlotCenterIndex ?? this.navSlotCenterIndex,
        2,
      ),
      navSlotRightIndex: _sanitizeNavSlotIndex(
        navSlotRightIndex ?? this.navSlotRightIndex,
        3,
      ),
      financePasswordHash: financePasswordHash ?? this.financePasswordHash,
      financePasswordHint: financePasswordHint ?? this.financePasswordHint,
      maskHomeKpiByDefault: maskHomeKpiByDefault ?? this.maskHomeKpiByDefault,
      socialProfile: socialProfile ?? this.socialProfile,
    );
  }

  Map<String, dynamic> toJson() => {
        'dailyTargetRp': dailyTargetRp,
        'taxPercent': taxPercent,
        'serviceChargePercent': serviceChargePercent,
        'openingCashRp': openingCashRp,
        'activeBaristaName': activeBaristaName,
        'baristaRoster': baristaRoster,
        'activeShiftName': activeShiftName,
        'shiftOptions': shiftOptions,
        'cafeStaticQris': cafeStaticQris,
        'autoDeductStock': autoDeductStock,
        'waiterSlaSeconds': waiterSlaSeconds,
        'showOperationalInsights': showOperationalInsights,
        'compactCardGrid': compactCardGrid,
        'showKpiStrip': showKpiStrip,
        'showKpiOmset': showKpiOmset,
        'showKpiTransaksi': showKpiTransaksi,
        'showKpiCup': showKpiCup,
        'showKpiRataRata': showKpiRataRata,
        'showCardMetric': showCardMetric,
        'gridPreset': gridPreset.name,
        'cardStyle': cardStyle.name,
        'iconStyle': iconStyle.name,
        'storeAddress': storeAddress,
        'receiptFooter': receiptFooter,
        'posMenuColumns': posMenuColumns,
        'posCartWidthPercent': posCartWidthPercent,
        'enabledMenuCategories': enabledMenuCategories,
        'customMenuCategories': customMenuCategories,
        'navSlotLeftIndex': navSlotLeftIndex,
        'navSlotCenterIndex': navSlotCenterIndex,
        'navSlotRightIndex': navSlotRightIndex,
        'financePasswordHash': financePasswordHash,
        'financePasswordHint': financePasswordHint,
        'maskHomeKpiByDefault': maskHomeKpiByDefault,
        'socialProfile': socialProfile.toJson(),
      };

  static T _parseEnum<T extends Enum>(
    List<T> values,
    String? raw,
    T fallback,
  ) {
    if (raw == null || raw.isEmpty) return fallback;
    for (final v in values) {
      if (v.name == raw) return v;
    }
    return fallback;
  }

  factory BusinessEnterpriseSettings.fromJson(Map<String, dynamic> json) {
    final rosterRaw = json['baristaRoster'];
    final roster = rosterRaw is List && rosterRaw.isNotEmpty
        ? rosterRaw.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList()
        : const ['Barista / Owner'];
    final shiftsRaw = json['shiftOptions'];
    final shifts = shiftsRaw is List && shiftsRaw.isNotEmpty
        ? shiftsRaw.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList()
        : const ['Shift Pagi', 'Shift Siang', 'Shift Sore', 'Shift Malam'];
    final enabledCatsRaw = json['enabledMenuCategories'];
    final enabledCats = enabledCatsRaw is List && enabledCatsRaw.isNotEmpty
        ? enabledCatsRaw
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : defaultEnabledMenuCategories;
    final customCatsRaw = json['customMenuCategories'];
    final customCats = customCatsRaw is List
        ? customCatsRaw
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>[];

    return BusinessEnterpriseSettings(
      dailyTargetRp: (json['dailyTargetRp'] as num?)?.toInt() ?? 2000000,
      taxPercent: (json['taxPercent'] as num?)?.toDouble() ?? 0.0,
      serviceChargePercent: (json['serviceChargePercent'] as num?)?.toDouble() ?? 0.0,
      openingCashRp: (json['openingCashRp'] as num?)?.toInt() ?? 500000,
      activeBaristaName: json['activeBaristaName']?.toString() ?? 'Barista / Owner',
      baristaRoster: roster,
      activeShiftName: json['activeShiftName']?.toString().trim().isNotEmpty == true
          ? json['activeShiftName'].toString()
          : 'Shift Pagi',
      shiftOptions: shifts,
      cafeStaticQris: json['cafeStaticQris']?.toString() ?? '',
      autoDeductStock: json['autoDeductStock'] != false,
      waiterSlaSeconds: (json['waiterSlaSeconds'] as num?)?.toInt() ?? 30,
      showOperationalInsights: json['showOperationalInsights'] == true,
      compactCardGrid: json['compactCardGrid'] != false,
      showKpiStrip: json['showKpiStrip'] != false,
      showKpiOmset: json['showKpiOmset'] != false,
      showKpiTransaksi: json['showKpiTransaksi'] != false,
      showKpiCup: json['showKpiCup'] != false,
      showKpiRataRata: json['showKpiRataRata'] != false,
      showCardMetric: json['showCardMetric'] != false,
      gridPreset: _parseEnum(
        BusinessGridPreset.values,
        json['gridPreset']?.toString(),
        BusinessGridPreset.compact5x2,
      ),
      cardStyle: _parseEnum(
        BusinessCardStyle.values,
        json['cardStyle']?.toString(),
        BusinessCardStyle.minimalClean,
      ),
      iconStyle: _parseEnum(
        BusinessIconStyle.values,
        json['iconStyle']?.toString(),
        BusinessIconStyle.duotoneWarm,
      ),
      storeAddress: json['storeAddress']?.toString() ?? '',
      receiptFooter:
          json['receiptFooter']?.toString() ?? 'Terima kasih telah menikmati kopi kami!',
      posMenuColumns: ((json['posMenuColumns'] as num?)?.toInt() ?? 4).clamp(2, 6),
      posCartWidthPercent:
          ((json['posCartWidthPercent'] as num?)?.toDouble() ?? 0.38).clamp(0.28, 0.48),
      enabledMenuCategories: enabledCats,
      customMenuCategories: customCats,
      navSlotLeftIndex: _sanitizeNavSlotIndex(
        (json['navSlotLeftIndex'] as num?)?.toInt() ?? 1,
        1,
      ),
      navSlotCenterIndex: _sanitizeNavSlotIndex(
        (json['navSlotCenterIndex'] as num?)?.toInt() ?? 2,
        2,
      ),
      navSlotRightIndex: _sanitizeNavSlotIndex(
        (json['navSlotRightIndex'] as num?)?.toInt() ?? 3,
        3,
      ),
      financePasswordHash: json['financePasswordHash']?.toString() ?? '',
      financePasswordHint: json['financePasswordHint']?.toString() ?? '',
      maskHomeKpiByDefault: json['maskHomeKpiByDefault'] != false,
      socialProfile: json['socialProfile'] is Map
          ? BusinessSocialProfileConfig.fromJson(
              Map<String, dynamic>.from(json['socialProfile'] as Map),
            )
          : const BusinessSocialProfileConfig(),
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
