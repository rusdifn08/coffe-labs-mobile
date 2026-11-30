import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../../theme/app_theme.dart';
import '../../data/services/review_nfc_writer_service.dart';
import '../../data/services/review_thermal_printer_service.dart';
import '../../domain/review_studio_models.dart';

class ReviewNfcWriterSheet extends StatefulWidget {
  final ReviewStudioCardConfig config;

  const ReviewNfcWriterSheet({super.key, required this.config});

  static Future<void> show(
    BuildContext context, {
    required ReviewStudioCardConfig config,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => ReviewNfcWriterSheet(config: config),
    );
  }

  @override
  State<ReviewNfcWriterSheet> createState() => _ReviewNfcWriterSheetState();
}

class _ReviewNfcWriterSheetState extends State<ReviewNfcWriterSheet> {
  NfcWriteOutcome? _outcome;
  bool _writing = false;

  @override
  Widget build(BuildContext context) {
    final targetUrl = widget.config.activeQrUrl;
    final ndefBytes = ReviewNfcWriterService.encodeNdefUriRecord(
      Uri.parse(targetUrl),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.nfc_rounded,
                      color: Color(0xFF1565C0),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '1-Tap NFC Card Writer',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textDark,
                          ),
                        ),
                        Text(
                          'NTAG213 / NTAG215 / NTAG216 (NDEF URI)',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6F0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Target URI Direct Review:',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryBrown,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      targetUrl,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Payload NDEF: ${ndefBytes.length} byte (RTD URI)',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (_outcome != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFFD54F)),
                  ),
                  child: Text(
                    _outcome!.message,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF8D4E00),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await Clipboard.setData(ClipboardData(text: targetUrl));
                        if (!mounted) return;
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Link Google Review disalin untuk NFC Writer.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: const Text(
                        'Salin Link URI',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryBrown,
                      ),
                      onPressed: _writing
                          ? null
                          : () async {
                              setState(() => _writing = true);
                              final res = await ReviewNfcWriterService
                                  .writeReviewUrlToTag(targetUrl);
                              if (!mounted) return;
                              setState(() {
                                _writing = false;
                                _outcome = res;
                              });
                            },
                      icon: const Icon(Icons.contactless_rounded, size: 18),
                      label: Text(
                        _writing ? 'Menunggu Tag...' : 'Tulis ke NFC',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReviewThermalPrintSheet extends StatefulWidget {
  final ReviewStudioCardConfig config;

  const ReviewThermalPrintSheet({super.key, required this.config});

  static Future<void> show(
    BuildContext context, {
    required ReviewStudioCardConfig config,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => ReviewThermalPrintSheet(config: config),
    );
  }

  @override
  State<ReviewThermalPrintSheet> createState() =>
      _ReviewThermalPrintSheetState();
}

class _ReviewThermalPrintSheetState extends State<ReviewThermalPrintSheet> {
  List<BluetoothInfo> _printers = const [];
  bool _loading = true;
  bool _paper80 = false;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    _refreshPrinters();
  }

  Future<void> _refreshPrinters() async {
    setState(() => _loading = true);
    try {
      final list = await ReviewThermalPrinterService.loadPairedPrinters();
      if (mounted) setState(() => _printers = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.bluetooth_rounded,
                    color: AppTheme.primaryBrown),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Cetak Thermal Bluetooth (58mm / 80mm)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _refreshPrinters,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              ],
            ),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Kertas 58mm'),
                  selected: !_paper80,
                  onSelected: (_) => setState(() => _paper80 = false),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Kertas 80mm'),
                  selected: _paper80,
                  onSelected: (_) => setState(() => _paper80 = true),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_printers.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Belum ada printer Bluetooth yang terpasang. Pasangkan printer POS Anda di Pengaturan Bluetooth HP lalu muat ulang.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _printers.length,
                  itemBuilder: (_, idx) {
                    final printer = _printers[idx];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: const Color(0xFFFAF6F0),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _printing
                              ? null
                              : () async {
                                  final messenger = ScaffoldMessenger.of(context);
                                  final navigator = Navigator.of(context);
                                  setState(() => _printing = true);
                                  final ok = await ReviewThermalPrinterService
                                      .printReviewQrSlip(
                                    macAddress: printer.macAdress,
                                    config: widget.config,
                                    paper80mm: _paper80,
                                  );
                                  if (!mounted) return;
                                  setState(() => _printing = false);
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        ok
                                            ? 'Stiker QR dikirim ke ${printer.name}!'
                                            : 'Gagal terhubung ke ${printer.name}.',
                                      ),
                                    ),
                                  );
                                  if (ok) navigator.pop();
                                },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.print_rounded,
                                    color: AppTheme.primaryBrown),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        printer.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                      Text(
                                        printer.macAdress,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
