import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/utils/external_url_launcher.dart';
import '../../../../theme/app_theme.dart';
import '../../data/live_brew_v2_api_service.dart';
import '../../domain/live_brew_mirror_models.dart';
import '../services/live_brew_qr_card_exporter.dart';

/// Interactive Per-Table Control Hub opened when tapping any Table Card in QR Meja.
class TableQrControlSheet extends StatelessWidget {
  final BusinessBrandingModel branding;
  final CafeSeatModel seat;
  final VoidCallback onAddOrManageOrder;
  final VoidCallback onStartLiveBrew;
  final VoidCallback onPrintQr;
  final VoidCallback onClearTable;
  final VoidCallback onDeleteTable;
  final ValueChanged<CafeSeatOccupancy?>? onChangeOccupancy;

  const TableQrControlSheet({
    super.key,
    required this.branding,
    required this.seat,
    required this.onAddOrManageOrder,
    required this.onStartLiveBrew,
    required this.onPrintQr,
    required this.onClearTable,
    required this.onDeleteTable,
    this.onChangeOccupancy,
  });

  static Future<void> show(
    BuildContext context, {
    required BusinessBrandingModel branding,
    required CafeSeatModel seat,
    required VoidCallback onAddOrManageOrder,
    required VoidCallback onStartLiveBrew,
    required VoidCallback onPrintQr,
    required VoidCallback onClearTable,
    required VoidCallback onDeleteTable,
    ValueChanged<CafeSeatOccupancy?>? onChangeOccupancy,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TableQrControlSheet(
        branding: branding,
        seat: seat,
        onAddOrManageOrder: onAddOrManageOrder,
        onStartLiveBrew: onStartLiveBrew,
        onPrintQr: onPrintQr,
        onClearTable: onClearTable,
        onDeleteTable: onDeleteTable,
        onChangeOccupancy: onChangeOccupancy,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final seatUrl = LiveBrewV2ApiService.normalizePublicShareUrl(seat.brandedUrl);
    final isLive = seat.isLiveBrewingActive;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      decoration: const BoxDecoration(
        color: AppTheme.bgCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.borderWarm,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.borderWarm),
                  ),
                  child: QrImageView(
                    data: seatUrl,
                    size: 76,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        seat.seatLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textDark,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${seat.zoneArea} · Kapasitas ${seat.capacityPersons} orang',
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isLive
                            ? '🔴 Sedang Live Brewing'
                            : (seat.activeItemsCount > 0
                                ? '🍽️ ${seat.activeItemsCount} Item Aktif (${seat.activeProcessingCount} diproses)'
                                : (seat.effectiveOccupancy ==
                                        CafeSeatOccupancy.dipesan
                                    ? '📅 Meja Dipesan / Reservasi'
                                    : (seat.effectiveOccupancy ==
                                            CafeSeatOccupancy.terisi
                                        ? '👥 Meja Terisi Tamu'
                                        : '🟢 Meja Tersedia / Siap Tamu'))),
                        style: TextStyle(
                          color: isLive
                              ? const Color(0xFFDC2626)
                              : AppTheme.primaryBrown,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (onChangeOccupancy != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'STATUS OKUPANSI MEJA',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: CafeSeatOccupancy.values.map((occ) {
                        final selected = seat.effectiveOccupancy == occ;
                        final color = occ == CafeSeatOccupancy.tersedia
                            ? const Color(0xFF16A34A)
                            : (occ == CafeSeatOccupancy.dipesan
                                ? const Color(0xFFD97706)
                                : const Color(0xFF2563EB));
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () {
                                onChangeOccupancy?.call(
                                  occ == CafeSeatOccupancy.tersedia ? null : occ,
                                );
                                Navigator.pop(context);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? color.withValues(alpha: 0.14)
                                      : AppTheme.bgCream,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected ? color : AppTheme.borderWarm,
                                    width: selected ? 1.5 : 1,
                                  ),
                                ),
                                child: Text(
                                  occ.labelId,
                                  style: TextStyle(
                                    color: selected ? color : AppTheme.textDark,
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            _actionTile(
              icon: Icons.restaurant_menu_rounded,
              iconColor: const Color(0xFFEA580C),
              title: 'Atur & Tambah Pesanan Meja Ini',
              subtitle: 'Makanan dapur, minuman bar, & estimasi menit',
              onTap: () {
                Navigator.pop(context);
                onAddOrManageOrder();
              },
            ),
            const SizedBox(height: 8),
            _actionTile(
              icon: CupertinoIcons.dot_radiowaves_left_right,
              iconColor: AppTheme.primaryBrown,
              title: 'Mulai Live Brew untuk Meja Ini',
              subtitle: 'Langsung pilih biji OCR, resep & tampil di QR meja ini',
              onTap: () {
                Navigator.pop(context);
                onStartLiveBrew();
              },
            ),
            const SizedBox(height: 8),
            _actionTile(
              icon: Icons.qr_code_2_rounded,
              iconColor: const Color(0xFF2563EB),
              title: 'Kirim QR via WhatsApp / Salin Link',
              subtitle: seatUrl.replaceFirst('https://', ''),
              trailing: IconButton(
                icon: const Icon(Icons.copy_rounded, size: 17),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: seatUrl));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text('Tautan ${seat.seatLabel} disalin!'),
                    ),
                  );
                },
              ),
              onTap: () {
                Navigator.pop(context);
                LiveBrewQrCardExporter.shareQrCardWithCaption(
                  liveUrl: seatUrl,
                  title: branding.cafeDisplayName,
                  subtitle: seat.zoneArea,
                  seatLabel: seat.seatLabel,
                );
              },
            ),
            const SizedBox(height: 8),
            _actionTile(
              icon: Icons.print_rounded,
              iconColor: const Color(0xFF16A34A),
              title: 'Cetak Barcode Meja (PDF / Thermal)',
              subtitle: 'Table tent A6, stiker A4, atau printer Bluetooth 58/80mm',
              onTap: () {
                Navigator.pop(context);
                onPrintQr();
              },
            ),
            const SizedBox(height: 8),
            _actionTile(
              icon: Icons.open_in_browser_rounded,
              iconColor: AppTheme.textDark,
              title: 'Pratinjau Halaman Pelanggan (Web)',
              subtitle: 'Lihat tampilan seperti saat pelanggan scan QR',
              onTap: () {
                Navigator.pop(context);
                launchExternalUri(Uri.parse(seatUrl));
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onClearTable();
                    },
                    icon: const Icon(Icons.cleaning_services_rounded, size: 16),
                    label: const Text('Kosongkan Meja'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryBrown,
                      side: const BorderSide(color: AppTheme.borderWarm),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    onDeleteTable();
                  },
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Hapus'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFFECACA)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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

  Widget _actionTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderWarm),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textDark,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing else const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }
}
