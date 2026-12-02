import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../theme/business_theme.dart';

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
      defaultSubtitle: 'Transaksi cepat, Hold Order meja, QRIS & cetak struk',
      icon: CupertinoIcons.cart_fill,
      targetTabIndex: 1,
    ),
    BusinessModuleMeta(
      id: 'live_brew',
      title: 'Live Brew',
      defaultSubtitle: 'Mirroring seduh realtime ke meja tamu & KDS Barista',
      icon: CupertinoIcons.flame_fill,
      targetTabIndex: 5,
    ),
    BusinessModuleMeta(
      id: 'waiter_call',
      title: 'Customer Call',
      defaultSubtitle: 'Bel panggilan meja realtime, SLA timer & suara alarm',
      icon: CupertinoIcons.bell_fill,
      targetTabIndex: 6,
    ),
    BusinessModuleMeta(
      id: 'radar_system',
      title: 'Radar System',
      defaultSubtitle: 'Atur prioritas Cafe & Beans Radar radius 1–10 km',
      icon: Icons.radar_rounded,
      targetTabIndex: 8,
    ),
    BusinessModuleMeta(
      id: 'finance_report',
      title: 'Laporan Keuangan',
      defaultSubtitle: 'P&L laba bersih, HPP, biaya OpEx & laporan owner WA',
      icon: CupertinoIcons.chart_bar_alt_fill,
      targetTabIndex: 7,
    ),
    BusinessModuleMeta(
      id: 'stock_opname',
      title: 'Stock Opname',
      defaultSubtitle: 'Pantau bahan menipis, kapasitas cup & restock otomatis',
      icon: CupertinoIcons.cube_box_fill,
      targetTabIndex: 3,
    ),
    BusinessModuleMeta(
      id: 'display_kiosk',
      title: 'Display Kiosk',
      defaultSubtitle: 'Pajangan menu pelanggan OLED & kontrol kecerahan',
      icon: CupertinoIcons.tv_fill,
      targetTabIndex: 2,
    ),
    BusinessModuleMeta(
      id: 'table_qr_suite',
      title: 'QR Meja 3-in-1',
      defaultSubtitle: 'Cetak Live Brew, Waiters & Google Review dalam 1 kartu',
      icon: Icons.qr_code_2_rounded,
      targetTabIndex: 9,
    ),
    BusinessModuleMeta(
      id: 'seller_hub',
      title: 'Seller Hub',
      defaultSubtitle: 'Kelola produk biji kopi, voucher toko & pesanan online',
      icon: Icons.storefront_rounded,
      targetTabIndex: 10,
    ),
    BusinessModuleMeta(
      id: 'settings_staff',
      title: 'Pengaturan & Staff',
      defaultSubtitle: 'Target harian, pajak PB1, roster barista & printer',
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
    required this.onTap,
    required this.onConfigure,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('biz_feature_card_$cardId'),
      decoration: BusinessTheme.featureCardDecoration(
        accentColor: accentColor,
        borderRadius: 22,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Subtle bright colored top accent bar
              Container(
                height: 5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accentColor,
                      accentColor.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row: Medallion Icon + Title/Status + Gear Config Button
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                accentColor,
                                accentColor.withValues(alpha: 0.78),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: accentColor.withValues(alpha: 0.25),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(icon, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (isPinned) ...[
                                    Icon(
                                      CupertinoIcons.pin_fill,
                                      size: 12,
                                      color: accentColor,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Expanded(
                                    child: Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: BusinessTheme.textLight,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: statusColor.withValues(alpha: 0.35),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  statusBadge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Tooltip(
                          message: 'Atur Kartu Ini',
                          child: Material(
                            color: BusinessTheme.bgSurface,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              key: Key('biz_card_cfg_$cardId'),
                              borderRadius: BorderRadius.circular(10),
                              onTap: onConfigure,
                              child: const SizedBox(
                                width: 34,
                                height: 34,
                                child: Icon(
                                  Icons.tune_rounded,
                                  size: 17,
                                  color: BusinessTheme.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),

                    // Clear Benefit Subtitle
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: BusinessTheme.textSecondary,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Live 2-Metric Tinted Strip
                    Row(
                      children: [
                        Expanded(
                          child: _MetricTile(
                            label: metric1Label,
                            value: metric1Value,
                            accentColor: accentColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MetricTile(
                            label: metric2Label,
                            value: metric2Value,
                            accentColor: accentColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Action Footer
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            actionLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: accentColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accentColor;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.16),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: BusinessTheme.textMuted,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: BusinessTheme.textLight,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
