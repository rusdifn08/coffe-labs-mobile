import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../services/business_pos_api_service.dart';
import '../../../theme/business_theme.dart';
import '../../business_security/models/business_security_models.dart';
import '../../business_security/services/business_security_service.dart';
import '../providers/business_enterprise_provider.dart';
import '../services/thermal_receipt_service.dart';

class ShiftSummaryScreen extends ConsumerWidget {
  final int totalSales;
  final int totalOrders;
  final int cashTotal;
  final int qrisTotal;
  final int cardTotal;
  final int discountTotal;
  final VoidCallback onResetShift;

  const ShiftSummaryScreen({
    super.key,
    required this.totalSales,
    required this.totalOrders,
    required this.cashTotal,
    required this.qrisTotal,
    required this.cardTotal,
    required this.discountTotal,
    required this.onResetShift,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final dateStr = DateFormat('dd/MM/yyyy • HH:mm').format(now);
    final entState = ref.watch(businessEnterpriseProvider);
    final openingCash = entState.settings.openingCashRp;
    final expectedDrawerCash = openingCash + cashTotal;

    return Scaffold(
      backgroundColor: BusinessTheme.bgDark,
      appBar: AppBar(
        backgroundColor: BusinessTheme.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Row(
          children: [
            Icon(
              CupertinoIcons.chart_bar_square_fill,
              color: BusinessTheme.goldAccent,
              size: 20,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Rekap Kasir & Tutup Shift Bar',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: BusinessTheme.textLight,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back, color: BusinessTheme.textLight),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Salin Laporan WA Owner',
            onPressed: () async {
              final storeCfg = await BusinessPosApiService.fetchStoreConfig();
              final resolvedName = (storeCfg?.storeName.trim().isNotEmpty ?? false)
                  ? storeCfg!.storeName.trim()
                  : 'Kedai Caffee Labs';
              final report = ref
                  .read(businessEnterpriseProvider.notifier)
                  .buildOwnerReportText(resolvedName);
              await Clipboard.setData(ClipboardData(text: report));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Laporan Rekap Shift disalin ke clipboard!'),
                    backgroundColor: BusinessTheme.statusSuccess,
                  ),
                );
              }
            },
            icon: const Icon(Icons.share_rounded, color: BusinessTheme.goldAccent),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bright Warm Executive Shift Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4E2710), Color(0xFF8D4925), Color(0xFFC26A1B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: BusinessTheme.espressoPrimary.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'SHIFT AKTIF',
                          style: TextStyle(
                            color: BusinessTheme.espressoPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        dateStr,
                        style: const TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Total Pendapatan Kotor (Gross Sales)',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ThermalReceiptService.formatCurrency(totalSales),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        CupertinoIcons.bag_fill,
                        color: Colors.white70,
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$totalOrders Transaksi Selesai • Barista: ${entState.settings.activeBaristaName}',
                        style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Cash Drawer Reconciliation Card (Enterprise Feature)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BusinessTheme.cardDecoration(hasGoldGlow: true),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.point_of_sale_rounded,
                        color: BusinessTheme.statusSuccess,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Rekonsiliasi Laci Kasir (Cash Drawer)',
                        style: TextStyle(
                          color: BusinessTheme.textLight,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Modal Awal Laci (Petty Cash)',
                        style: TextStyle(
                          color: BusinessTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        ThermalReceiptService.formatCurrency(openingCash),
                        style: const TextStyle(
                          color: BusinessTheme.textLight,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Penjualan Tunai Shift Ini',
                        style: TextStyle(
                          color: BusinessTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '+${ThermalReceiptService.formatCurrency(cashTotal)}',
                        style: const TextStyle(
                          color: BusinessTheme.statusSuccess,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 18, color: BusinessTheme.borderSubtle),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Ekspektasi Uang Fisik di Laci',
                        style: TextStyle(
                          color: BusinessTheme.textLight,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        ThermalReceiptService.formatCurrency(expectedDrawerCash),
                        style: const TextStyle(
                          color: BusinessTheme.statusSuccess,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Payment Breakdown Matrix
            const Text(
              'Rincian Berdasarkan Metode Bayar:',
              style: TextStyle(
                color: BusinessTheme.goldAccent,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),

            _buildPaymentRow(
              title: 'Uang Tunai (Cash in Drawer)',
              icon: CupertinoIcons.money_dollar_circle_fill,
              color: BusinessTheme.statusSuccess,
              amount: cashTotal,
            ),
            const SizedBox(height: 8),
            _buildPaymentRow(
              title: 'QRIS Statis / Dinamis',
              icon: CupertinoIcons.qrcode,
              color: BusinessTheme.statusInfo,
              amount: qrisTotal,
            ),
            const SizedBox(height: 8),
            _buildPaymentRow(
              title: 'Kartu Debit / EDC Card',
              icon: CupertinoIcons.creditcard_fill,
              color: BusinessTheme.goldAccent,
              amount: cardTotal,
            ),
            const SizedBox(height: 8),
            _buildPaymentRow(
              title: 'Diskon Promosi Bar Terpakai',
              icon: CupertinoIcons.tag_fill,
              color: BusinessTheme.statusDanger,
              amount: discountTotal,
              isNegative: true,
            ),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BusinessTheme.cardDecoration(borderRadius: 14),
              child: const Row(
                children: [
                  Icon(
                    CupertinoIcons.info_circle_fill,
                    color: BusinessTheme.goldAccent,
                    size: 18,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Pastikan uang fisik di laci kasir telah dihitung dan sesuai dengan nominal "Ekspektasi Uang Fisik" sebelum menutup shift.',
                      style: TextStyle(
                        color: BusinessTheme.textSecondary,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Mencetak rekap shift ke printer thermal...'),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BusinessTheme.espressoPrimary,
                      backgroundColor: BusinessTheme.cardBg,
                      side: const BorderSide(color: BusinessTheme.espressoPrimary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(CupertinoIcons.printer, size: 16),
                    label: const Text(
                      'Cetak Rekap Shift',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: BusinessTheme.modalBg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          title: const Text(
                            'Tutup Shift Sekarang?',
                            style: TextStyle(color: BusinessTheme.textLight),
                          ),
                          content: const Text(
                            'Transaksi saat ini akan diarsipkan dan register kasir akan di-reset untuk shift berikutnya.',
                            style: TextStyle(color: BusinessTheme.textSecondary),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text(
                                'Batal',
                                style: TextStyle(color: BusinessTheme.textMuted),
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: BusinessTheme.statusDanger,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Tutup Shift'),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true && context.mounted) {
                        final verified =
                            await BusinessSecurityService.guardScope(
                          context,
                          scope: SecurityScope.deleteData,
                          actionLabel: 'Tutup & Reset Shift Kasir',
                        );
                        if (!verified || !context.mounted) return;
                        onResetShift();
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: BusinessTheme.statusSuccess,
                              content: Text(
                                'Shift berhasil ditutup! Register kasir siap untuk shift baru.',
                              ),
                            ),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BusinessTheme.statusDanger,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(CupertinoIcons.lock_shield_fill, size: 16),
                    label: const Text(
                      'Tutup Shift',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentRow({
    required String title,
    required IconData icon,
    required Color color,
    required int amount,
    bool isNegative = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BusinessTheme.cardDecoration(borderRadius: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: BusinessTheme.textLight,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            isNegative
                ? '-${ThermalReceiptService.formatCurrency(amount)}'
                : ThermalReceiptService.formatCurrency(amount),
            style: TextStyle(
              color: isNegative ? BusinessTheme.statusDanger : color,
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}
