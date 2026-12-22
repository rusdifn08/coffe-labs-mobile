import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../theme/business_theme.dart';
import '../models/business_enterprise_models.dart';
import 'business_module_custom_icons.dart';

class BusinessModuleMeta {
  final String id;
  final String title;
  final String defaultSubtitle;
  final IconData icon;
  final int targetTabIndex;

  const BusinessModuleMeta({
    required this.id,
    required this.title,
    required this.defaultSubtitle,
    required this.icon,
    required this.targetTabIndex,
  });

  static const List<BusinessModuleMeta> catalog = [
    BusinessModuleMeta(
      id: 'pos_kasir',
      title: 'POS Kasir',
      defaultSubtitle: 'Transaksi cepat, hold meja & struk',
      icon: CupertinoIcons.cart_fill,
      targetTabIndex: 1,
    ),
    BusinessModuleMeta(
      id: 'live_brew',
      title: 'Live Brew',
      defaultSubtitle: 'Mirroring seduh tamu & KDS Barista',
      icon: CupertinoIcons.flame_fill,
      targetTabIndex: 5,
    ),
    BusinessModuleMeta(
      id: 'waiter_call',
      title: 'Waiters Call',
      defaultSubtitle: 'Bel meja realtime & alarm staff',
      icon: CupertinoIcons.bell_fill,
      targetTabIndex: 6,
    ),
    BusinessModuleMeta(
      id: 'radar_system',
      title: 'Radar System',
      defaultSubtitle: 'Prioritas Cafe & Beans radius 1–10 km',
      icon: Icons.radar_rounded,
      targetTabIndex: 8,
    ),
    BusinessModuleMeta(
      id: 'finance_report',
      title: 'Laporan Keuangan',
      defaultSubtitle: 'P&L, HPP, OpEx & analitik jam sibuk',
      icon: CupertinoIcons.chart_bar_alt_fill,
      targetTabIndex: 7,
    ),
    BusinessModuleMeta(
      id: 'stock_opname',
      title: 'Stock Opname',
      defaultSubtitle: 'Pantau stok bahan & kapasitas cup',
      icon: CupertinoIcons.cube_box_fill,
      targetTabIndex: 3,
    ),
    BusinessModuleMeta(
      id: 'display_kiosk',
      title: 'Display Kiosk',
      defaultSubtitle: 'Pajangan menu OLED meja & kasir',
      icon: CupertinoIcons.tv_fill,
      targetTabIndex: 2,
    ),
    BusinessModuleMeta(
      id: 'table_qr_suite',
      title: 'QR Meja 3-in-1',
      defaultSubtitle: 'Cetak Live Brew, Waiter & Review',
      icon: Icons.qr_code_2_rounded,
      targetTabIndex: 9,
    ),
    BusinessModuleMeta(
      id: 'seller_hub',
      title: 'Seller Hub',
      defaultSubtitle: 'Produk roastery, voucher & order online',
      icon: Icons.storefront_rounded,
      targetTabIndex: 10,
    ),
    BusinessModuleMeta(
      id: 'google_review',
      title: 'Google Review',
      defaultSubtitle: 'QR Review & Rating bintang 5 Google Maps',
      icon: Icons.star_rounded,
      targetTabIndex: 13,
    ),
    BusinessModuleMeta(
      id: 'social_coffee',
      title: 'Social Coffee',
      defaultSubtitle: 'Posting feed terverifikasi, branding kafe & cari barista',
      icon: CupertinoIcons.bubble_left_bubble_right_fill,
      targetTabIndex: 14,
    ),
    BusinessModuleMeta(
      id: 'settings_staff',
      title: 'Pengaturan & Staff',
      defaultSubtitle: 'Target omset, pajak PB1 & roster barista',
      icon: CupertinoIcons.gear_alt_fill,
      targetTabIndex: 4,
    ),
  ];

  static BusinessModuleMeta byId(String id) {
    return catalog.firstWhere(
      (m) => m.id == id,
      orElse: () => catalog.first,
    );
  }
}

class BusinessEnterpriseFeatureCard extends StatelessWidget {
  final String cardId;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final String statusBadge;
  final Color statusColor;
  final String metric1Label;
  final String metric1Value;
  final String metric2Label;
  final String metric2Value;
  final String actionLabel;
  final bool isPinned;
  final BusinessCardStyle cardStyle;
  final BusinessIconStyle iconStyle;
  final bool showMetric;
  final bool isCompact;
  final VoidCallback onTap;
  final VoidCallback onConfigure;

  const BusinessEnterpriseFeatureCard({
    super.key,
    required this.cardId,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.statusBadge,
    required this.statusColor,
    required this.metric1Label,
    required this.metric1Value,
    required this.metric2Label,
    required this.metric2Value,
    required this.actionLabel,
    this.isPinned = false,
    this.cardStyle = BusinessCardStyle.minimalClean,
    this.iconStyle = BusinessIconStyle.duotoneWarm,
    this.showMetric = true,
    this.isCompact = true,
    required this.onTap,
    required this.onConfigure,
  });

  BoxDecoration _resolveCardDecoration() {
    switch (cardStyle) {
      case BusinessCardStyle.minimalClean:
        return BoxDecoration(
          color: BusinessTheme.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: BusinessTheme.borderSubtle,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF231710).withValues(alpha: 0.045),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        );
      case BusinessCardStyle.softTint:
        return BoxDecoration(
          color: Color.alphaBlend(
            accentColor.withValues(alpha: 0.055),
            BusinessTheme.cardBg,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.24),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        );
      case BusinessCardStyle.outlinedPro:
        return BoxDecoration(
          color: BusinessTheme.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.42),
            width: 1.4,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double iconBoxSize = isCompact ? 38 : 44;
    final EdgeInsets cardPadding = isCompact
        ? const EdgeInsets.fromLTRB(13, 12, 12, 11)
        : const EdgeInsets.fromLTRB(15, 14, 14, 13);

    return Container(
      key: Key('biz_feature_card_$cardId'),
      decoration: _resolveCardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Bespoke Custom Icon + Snug Non-Truncated Status Pill + Customize Button
                Row(
                  children: [
                    BusinessModuleCustomIcon(
                      moduleId: cardId,
                      accentColor: accentColor,
                      style: iconStyle,
                      size: iconBoxSize,
                      badgeRadius: 11,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.11),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  statusBadge,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 9.8,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Tooltip(
                      message: 'Atur Kartu Ini',
                      child: InkWell(
                        key: Key('biz_card_cfg_$cardId'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: onConfigure,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: BusinessTheme.bgSurface.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.tune_rounded,
                            size: 13.5,
                            color: BusinessTheme.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isCompact ? 10 : 12),

                // Title Row with optional Pin marker
                Row(
                  children: [
                    if (isPinned) ...[
                      Icon(
                        CupertinoIcons.pin_fill,
                        size: 11,
                        color: accentColor,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: BusinessTheme.textLight,
                          fontSize: isCompact ? 13.5 : 14.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),

                // Concise 2-line Subtitle
                Expanded(
                  child: Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: BusinessTheme.textMuted,
                      fontSize: isCompact ? 10.8 : 11.5,
                      height: 1.32,
                    ),
                  ),
                ),

                // Compact Bottom Metric Strip + Subtle Action Chevron
                if (showMetric) ...[
                  Container(
                    padding: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: BusinessTheme.borderSubtle.withValues(alpha: 0.7),
                          width: 0.8,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: RichText(
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: metric1Value,
                                  style: const TextStyle(
                                    color: BusinessTheme.textLight,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                TextSpan(
                                  text: ' · $metric1Label',
                                  style: const TextStyle(
                                    color: BusinessTheme.textMuted,
                                    fontSize: 10.2,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 11,
                          color: accentColor,
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        'Buka',
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 10,
                        color: accentColor,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
