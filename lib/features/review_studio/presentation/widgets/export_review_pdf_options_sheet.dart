import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../data/services/review_card_pdf_exporter.dart';
import '../../domain/print_imposition_math.dart';
import '../../domain/review_studio_models.dart';

class ExportReviewPdfOptionsSheet extends StatefulWidget {
  final ReviewStudioCardConfig config;
  final bool directPrintOnSubmit;

  const ExportReviewPdfOptionsSheet({
    super.key,
    required this.config,
    this.directPrintOnSubmit = false,
  });

  static Future<void> show(
    BuildContext context, {
    required ReviewStudioCardConfig config,
    bool directPrintOnSubmit = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => ExportReviewPdfOptionsSheet(
        config: config,
        directPrintOnSubmit: directPrintOnSubmit,
      ),
    );
  }

  @override
  State<ExportReviewPdfOptionsSheet> createState() =>
      _ExportReviewPdfOptionsSheetState();
}

class _ExportReviewPdfOptionsSheetState
    extends State<ExportReviewPdfOptionsSheet> {
  bool _multiSheetMode = false;
  bool _includeBleedCrop = true;
  bool _includeTwoSidesNfc = true;
  SheetPaperFormat _paper = SheetPaperFormat.a4;
  ReviewCardSide _sheetSide = ReviewCardSide.front;
  bool _isWorking = false;

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    final plan = PrintImpositionMath.computeAutoImposition(
      itemWidthMm: cfg.widthMm,
      itemHeightMm: cfg.heightMm,
      sheetWidthMm: _paper.widthMm,
      sheetHeightMm: _paper.heightMm,
    );
    final isNfcCard =
        cfg.templateKind == ReviewCardTemplateKind.minimalistNfcCard;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: AppTheme.primaryBrown,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.directPrintOnSubmit
                          ? 'Cetak PDF Presisi (Wi-Fi / AirPrint)'
                          : 'Ekspor PDF Vektor Siap Cetak',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _ModeChoiceCard(
                key: const Key('pdf_mode_single_card'),
                selected: !_multiSheetMode,
                title:
                    'Ukuran Tunggal Presisi (${(cfg.widthMm / 10).toStringAsFixed(1)} × ${(cfg.heightMm / 10).toStringAsFixed(1)} cm)',
                subtitle:
                    'Untuk percetakan stiker vinyl/akrilik atau kartu PVC satuan.',
                icon: Icons.crop_free_rounded,
                onTap: () => setState(() => _multiSheetMode = false),
              ),
              const SizedBox(height: 8),
              _ModeChoiceCard(
                key: const Key('pdf_mode_multi_sheet_card'),
                selected: _multiSheetMode,
                title: 'Susun Otomatis Banyak Stiker (${_paper.label})',
                subtitle: plan.totalCount > 0
                    ? 'Muat ${plan.totalCount} stiker/lembar (${plan.columns}×${plan.rows}${plan.rotated ? ' • diputar 90° otomatis' : ''}) dengan garis potong.'
                    : 'Ukuran stiker terlalu besar untuk kertas ${_paper.id}.',
                icon: Icons.grid_on_rounded,
                onTap: () => setState(() => _multiSheetMode = true),
              ),
              const SizedBox(height: 10),
              if (!_multiSheetMode) ...[
                _ToggleRow(
                  label: 'Tambahkan Bleed 3mm & Garis Potong (Crop Marks)',
                  value: _includeBleedCrop,
                  onChanged: (v) => setState(() => _includeBleedCrop = v),
                ),
                if (isNfcCard) ...[
                  const SizedBox(height: 6),
                  _ToggleRow(
                    label: 'Ekspor 2 Halaman (Sisi Depan + Sisi Belakang NFC)',
                    value: _includeTwoSidesNfc,
                    onChanged: (v) => setState(() => _includeTwoSidesNfc = v),
                  ),
                ],
              ] else ...[
                Row(
                  children: [
                    for (final fmt in SheetPaperFormat.values) ...[
                      if (fmt != SheetPaperFormat.a4) const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: Text(
                            fmt.id == 'A4' ? 'Kertas A4' : 'Kertas A3+',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _paper == fmt
                                  ? Colors.white
                                  : AppTheme.textDark,
                            ),
                          ),
                          selected: _paper == fmt,
                          showCheckmark: false,
                          selectedColor: AppTheme.primaryBrown,
                          backgroundColor: const Color(0xFFF6F1EA),
                          onSelected: (_) => setState(() => _paper = fmt),
                        ),
                      ),
                    ],
                  ],
                ),
                if (isNfcCard) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text(
                            'Sisi Depan (NFC)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          selected: _sheetSide == ReviewCardSide.front,
                          onSelected: (_) => setState(
                              () => _sheetSide = ReviewCardSide.front),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text(
                            'Sisi Belakang (QR)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          selected: _sheetSide == ReviewCardSide.back,
                          onSelected: (_) =>
                              setState(() => _sheetSide = ReviewCardSide.back),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('pdf_share_save_btn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryBrown,
                        side: const BorderSide(color: AppTheme.primaryBrown),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed:
                          _isWorking ? null : () => _runPdfExport(print: false),
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: const Text(
                        'Simpan / Bagikan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('pdf_direct_print_btn'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryBrown,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed:
                          _isWorking ? null : () => _runPdfExport(print: true),
                      icon: const Icon(Icons.print_rounded, size: 18),
                      label: Text(
                        _isWorking ? 'Memproses...' : 'Cetak Printer',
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

  Future<void> _runPdfExport({required bool print}) async {
    setState(() => _isWorking = true);
    try {
      final cfg = widget.config;
      final bytes = _multiSheetMode
          ? await ReviewCardPdfExporter.buildAutoImpositionSheetPdf(
              cfg,
              paper: _paper,
              side: _sheetSide,
            )
          : await ReviewCardPdfExporter.buildSingleExactSizePdf(
              cfg,
              includeBleedAndCropMarks: _includeBleedCrop,
              includeBackSideIfNfc: _includeTwoSidesNfc,
            );
      final slug = cfg.cafeDisplayName
          .trim()
          .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
          .toLowerCase();
      final filename = _multiSheetMode
          ? 'GoogleReview_${slug}_${_paper.id}.pdf'
          : 'GoogleReview_${slug}_${cfg.sizePreset.code}.pdf';

      if (print) {
        await ReviewCardPdfExporter.printDirectPdf(bytes, filename);
      } else {
        await ReviewCardPdfExporter.sharePdfFile(bytes, filename);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }
}

class _ModeChoiceCard extends StatelessWidget {
  final bool selected;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _ModeChoiceCard({
    super.key,
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFAF3EC) : AppTheme.surfaceWhite,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppTheme.primaryBrown : AppTheme.borderWarm,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppTheme.primaryBrown, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppTheme.primaryBrown : AppTheme.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
        ),
        Switch.adaptive(
          value: value,
          activeTrackColor: AppTheme.primaryBrown,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
