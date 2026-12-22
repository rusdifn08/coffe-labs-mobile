import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/thermal_receipt_service.dart';
import 'business_svg_icons.dart';

class ReceiptPreviewModal extends StatelessWidget {
  final ThermalReceiptData data;
  final VoidCallback onNewTransaction;

  const ReceiptPreviewModal({
    super.key,
    required this.data,
    required this.onNewTransaction,
  });

  static void show(
    BuildContext context, {
    required ThermalReceiptData data,
    required VoidCallback onNewTransaction,
  }) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => ReceiptPreviewModal(
        data: data,
        onNewTransaction: onNewTransaction,
      ),
    );
  }

  String _formatPct(double pct) {
    return pct == pct.roundToDouble()
        ? pct.toStringAsFixed(0)
        : pct.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final receiptText = ThermalReceiptService.generate58mmPlainText(data);
    final timeStr = DateFormat('dd MMM yyyy, HH:mm').format(data.orderTime);
    final footerText = (data.footerNote?.trim().isNotEmpty ?? false)
        ? data.footerNote!.trim()
        : 'Terima kasih telah menikmati kopi kami!';

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400, maxHeight: 720),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFEFA),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            children: [
              // Header Action Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Color(0xFFF3EFE6),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                  border: Border(bottom: BorderSide(color: Color(0xFFE5DEC9))),
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.printer_fill,
                      color: Color(0xFF4A3426),
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Struk Transaksi (58mm)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF2C1E14),
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(
                        CupertinoIcons.xmark,
                        color: Colors.black54,
                        size: 18,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              // Structured Crisp Thermal Receipt Body
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: BusinessSvgIcon.storeLogo(
                          logoType: data.storeLogoType,
                          customLogoUrl: data.storeCustomLogoUrl,
                          size: 48,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        data.storeName.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF1F1610),
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                      if (data.storeAddress.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          data.storeAddress.trim(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF5D4D42),
                            fontSize: 11.5,
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 2),
                      const Text(
                        'Caffee Labs Artisan Certified',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF9C7B24),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),

                      const SizedBox(height: 14),
                      const _ThermalSeparator(doubleLine: true),
                      const SizedBox(height: 12),

                      // Transaction Metadata Table (Strictly Aligned)
                      _metaRow('No. Order', data.orderNumber, emphasizeValue: true),
                      const SizedBox(height: 5),
                      _metaRow('Waktu', timeStr),
                      const SizedBox(height: 5),
                      _metaRow('Barista', data.cashierName),
                      if (data.shiftName.trim().isNotEmpty) ...[
                        const SizedBox(height: 5),
                        _metaRow('Shift', data.shiftName.trim()),
                      ],
                      const SizedBox(height: 5),
                      _metaRow('Pelanggan', data.customerName),

                      const SizedBox(height: 12),
                      const _ThermalSeparator(),
                      const SizedBox(height: 12),

                      // Column Header
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'ITEM PESANAN',
                              style: TextStyle(
                                color: Color(0xFF7A6A5E),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          Text(
                            'SUBTOTAL',
                            style: TextStyle(
                              color: Color(0xFF7A6A5E),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Itemized List
                      ...data.items.map((item) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.menuItem.name,
                                style: const TextStyle(
                                  color: Color(0xFF1F1610),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      '${item.quantity} × ${ThermalReceiptService.formatCurrency(item.menuItem.priceCents)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF6E5E53),
                                        fontSize: 11.5,
                                        fontFeatures: [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    ThermalReceiptService.formatCurrency(
                                      item.totalPrice,
                                    ),
                                    style: const TextStyle(
                                      color: Color(0xFF1F1610),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ],
                              ),
                              if (item.modifiers.isNotEmpty)
                                ...item.modifiers.entries.map(
                                  (e) => Padding(
                                    padding: const EdgeInsets.only(top: 2, left: 6),
                                    child: Text(
                                      '+ ${e.key}: ${e.value}',
                                      style: const TextStyle(
                                        color: Color(0xFF7A6A5E),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      }),

                      const SizedBox(height: 4),
                      const _ThermalSeparator(),
                      const SizedBox(height: 10),

                      // Financial Summary
                      _amountRow(
                        'Subtotal',
                        ThermalReceiptService.formatCurrency(data.subtotal),
                      ),
                      if (data.discount > 0) ...[
                        const SizedBox(height: 5),
                        _amountRow(
                          'Diskon',
                          ThermalReceiptService.formatCurrency(-data.discount),
                          valueColor: const Color(0xFF15803D),
                        ),
                      ],
                      if (data.tax > 0) ...[
                        const SizedBox(height: 5),
                        _amountRow(
                          data.taxPercent > 0
                              ? 'PB1 (${_formatPct(data.taxPercent)}%)'
                              : 'PB1 / Pajak',
                          ThermalReceiptService.formatCurrency(data.tax),
                        ),
                      ],
                      if (data.serviceCharge > 0) ...[
                        const SizedBox(height: 5),
                        _amountRow(
                          data.servicePercent > 0
                              ? 'Service (${_formatPct(data.servicePercent)}%)'
                              : 'Service Charge',
                          ThermalReceiptService.formatCurrency(
                            data.serviceCharge,
                          ),
                        ),
                      ],

                      const SizedBox(height: 10),
                      const _ThermalSeparator(doubleLine: true),
                      const SizedBox(height: 10),

                      // Grand Total Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Flexible(
                            child: Text(
                              'TOTAL BAYAR',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFF1F1610),
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            ThermalReceiptService.formatCurrency(
                              data.grandTotal,
                            ),
                            style: const TextStyle(
                              color: Color(0xFF2C1E14),
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Flexible(
                            child: Text(
                              'Metode Pembayaran',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFF6E5E53),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEBE4D6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              data.paymentMethod,
                              style: const TextStyle(
                                color: Color(0xFF2C1E14),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),
                      const _ThermalSeparator(),
                      const SizedBox(height: 14),

                      // Clean Unclipped Footer
                      Text(
                        footerText,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF2C1E14),
                          fontSize: 12,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Diseduh dengan Rasio Presisi • Caffee Labs POS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF8C7B6E),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      if (data.liveBrewUrl != null &&
                          data.liveBrewUrl!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        const _ThermalSeparator(),
                        const SizedBox(height: 12),
                        const Text(
                          'SCAN QR UNTUK LIVE BREW',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF4A3426),
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: QrImageView(
                            data: data.liveBrewUrl!,
                            size: 116,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Bottom Printer & Share Actions
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFF0EEE9),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
                  border: Border(top: BorderSide(color: Colors.black12)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: receiptText));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Teks struk berhasil disalin ke clipboard!'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF3E2723),
                              side: const BorderSide(color: Color(0xFF8D6E63)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 16),
                            label: const Text('Salin Struk', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  backgroundColor: Color(0xFF2E7D32),
                                  content: Row(
                                    children: [
                                      Icon(CupertinoIcons.checkmark_alt, color: Colors.white),
                                      SizedBox(width: 8),
                                      Text('Perintah cetak dikirim ke printer thermal bluetooth.'),
                                    ],
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFD4AF37),
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            icon: const Icon(CupertinoIcons.printer_fill, size: 16),
                            label: const Text('Cetak Struk', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          onNewTransaction();
                        },
                        child: const Text('Mulai Transaksi Baru', style: TextStyle(color: Color(0xFF5D4037), fontWeight: FontWeight.bold)),
                      ),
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

  Widget _metaRow(String label, String value, {bool emphasizeValue = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 84,
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF7A6A5E),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const Text(
          ':',
          style: TextStyle(
            color: Color(0xFF7A6A5E),
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: const Color(0xFF1F1610),
              fontSize: 11.5,
              fontWeight: emphasizeValue ? FontWeight.w800 : FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _amountRow(
    String label,
    String value, {
    Color valueColor = const Color(0xFF1F1610),
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF5D4D42),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ThermalSeparator extends StatelessWidget {
  final bool doubleLine;
  const _ThermalSeparator({this.doubleLine = false});

  @override
  Widget build(BuildContext context) {
    if (doubleLine) {
      return Column(
        children: [
          Container(height: 1.4, color: const Color(0xFF3E2B1E)),
          const SizedBox(height: 2.5),
          Container(height: 1.0, color: const Color(0xFF3E2B1E)),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 7).floor().clamp(12, 80);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(
              width: 4,
              height: 1,
              color: const Color(0xFFBFB3A3),
            ),
          ),
        );
      },
    );
  }
}
