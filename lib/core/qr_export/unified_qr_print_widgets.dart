import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import 'unified_qr_print_models.dart';

/// Unified physical size, orientation swap, custom cm input, bleed/crop toggle,
/// and live 300 DPI / A4 / A3+ imposition readout shared by all 4 QR studios.
class UnifiedQrSizePanel extends StatefulWidget {
  final UnifiedQrPrintConfig config;
  final ValueChanged<UnifiedQrSizePreset> onSelectPreset;
  final void Function(double widthCm, double heightCm) onApplyCustomCm;
  final VoidCallback onSwapOrientation;
  final ValueChanged<bool> onToggleBleedCrop;

  /// Optional test key prefix (e.g. `'size_'` for Google Review or
  /// `'table_qr_size_'` for 3-in-1 QR) so existing widget tests stay compatible.
  final String presetKeyPrefix;
  final String title;
  final String subtitle;

  const UnifiedQrSizePanel({
    super.key,
    required this.config,
    required this.onSelectPreset,
    required this.onApplyCustomCm,
    required this.onSwapOrientation,
    required this.onToggleBleedCrop,
    this.presetKeyPrefix = 'unified_qr_size_',
    this.title = 'Ukuran Cetak & Presisi Rasio',
    this.subtitle = 'Preview 1:1 terhadap output PNG 300 DPI & PDF',
  });

  @override
  State<UnifiedQrSizePanel> createState() => _UnifiedQrSizePanelState();
}

class _UnifiedQrSizePanelState extends State<UnifiedQrSizePanel> {
  late final TextEditingController _widthCmCtrl;
  late final TextEditingController _heightCmCtrl;
  late final FocusNode _widthFocus;
  late final FocusNode _heightFocus;

  @override
  void initState() {
    super.initState();
    _widthCmCtrl = TextEditingController(
      text: _formatCmText(widget.config.widthCm),
    );
    _heightCmCtrl = TextEditingController(
      text: _formatCmText(widget.config.heightCm),
    );
    _widthFocus = FocusNode();
    _heightFocus = FocusNode();
  }

  @override
  void didUpdateWidget(covariant UnifiedQrSizePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.widthMm != widget.config.widthMm &&
        !_widthFocus.hasFocus) {
      _widthCmCtrl.text = _formatCmText(widget.config.widthCm);
    }
    if (oldWidget.config.heightMm != widget.config.heightMm &&
        !_heightFocus.hasFocus) {
      _heightCmCtrl.text = _formatCmText(widget.config.heightCm);
    }
  }

  @override
  void dispose() {
    _widthCmCtrl.dispose();
    _heightCmCtrl.dispose();
    _widthFocus.dispose();
    _heightFocus.dispose();
    super.dispose();
  }

  String _formatCmText(double cm) {
    if ((cm - cm.roundToDouble()).abs() < 0.01) {
      return cm.toStringAsFixed(0);
    }
    return cm.toStringAsFixed(1);
  }

  void _applyCustom() {
    final w = double.tryParse(_widthCmCtrl.text.replaceAll(',', '.').trim());
    final h = double.tryParse(_heightCmCtrl.text.replaceAll(',', '.').trim());
    if (w == null || h == null || w < 3.5 || h < 3.5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan ukuran valid (3.5 cm – 42.0 cm).'),
        ),
      );
      return;
    }
    HapticFeedback.selectionClick();
    widget.onApplyCustomCm(w.clamp(3.5, 42.0), h.clamp(3.5, 42.0));
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    final a4Plan = cfg.impositionPlan(SheetPaperFormat.a4);
    final a3Plan = cfg.impositionPlan(SheetPaperFormat.a3Plus);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5DCD3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.straighten_rounded,
                size: 16,
                color: AppTheme.primaryBrown,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                key: const Key('unified_qr_swap_orientation_btn'),
                onPressed: cfg.isSquare
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        widget.onSwapOrientation();
                      },
                icon: const Icon(Icons.screen_rotation_alt_rounded, size: 14),
                label: const Text('Putar', style: TextStyle(fontSize: 11)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryBrown,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 30),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: UnifiedQrSizePreset.values.map((preset) {
              final selected = cfg.sizePreset == preset;
              return InkWell(
                key: Key('${widget.presetKeyPrefix}${preset.code}'),
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onSelectPreset(preset);
                },
                borderRadius: BorderRadius.circular(9),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppTheme.primaryBrown
                        : const Color(0xFFF6F1EB),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: selected
                          ? AppTheme.primaryBrown
                          : const Color(0xFFDDD2C6),
                    ),
                  ),
                  child: Text(
                    preset.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : AppTheme.textDark,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFBF8F4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE7DDD2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ukuran Custom Presisi (3.5 cm – 42.0 cm)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('unified_qr_width_cm_input'),
                        controller: _widthCmCtrl,
                        focusNode: _widthFocus,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Lebar (cm)',
                          isDense: true,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        key: const Key('unified_qr_height_cm_input'),
                        controller: _heightCmCtrl,
                        focusNode: _heightFocus,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Tinggi (cm)',
                          isDense: true,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const Key('unified_qr_apply_custom_cm_btn'),
                      onPressed: _applyCustom,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryBrown,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      child: const Text(
                        'Pakai',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F4EE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.crop_free_rounded,
                  size: 16,
                  color: AppTheme.primaryBrown,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Bleed 3mm & Crop Marks (Percetakan)',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
                Switch.adaptive(
                  value: cfg.includeBleedAndCropMarks,
                  activeTrackColor: AppTheme.primaryBrown,
                  onChanged: widget.onToggleBleedCrop,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _SpecChip(icon: Icons.aspect_ratio_rounded, label: cfg.formattedDimensionsCm),
              _SpecChip(icon: Icons.high_quality_rounded, label: '300 DPI: ${cfg.formatted300DpiPx}'),
              _SpecChip(icon: Icons.grid_view_rounded, label: 'A4: ${a4Plan.totalCount} kartu'),
              _SpecChip(icon: Icons.print_rounded, label: 'A3+: ${a3Plan.totalCount} kartu'),
            ],
          ),
          if (cfg.isBelowSafeScanSize) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFFCD34D)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: Color(0xFFB45309),
                  ),
                  SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'QR fisik di bawah 1.5 cm dapat sulit dipindai di pencahayaan redup.',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpecChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SpecChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F1EB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5DCD3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppTheme.primaryBrown),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

/// Consistent export bar displayed across QR Studios with PNG 300 DPI +
/// integrated PDF / A4 / A3+ / Print sheet triggers + optional module action.
class UnifiedQrExportActionBar extends StatelessWidget {
  final bool busy;
  final VoidCallback onSavePng;
  final VoidCallback onOpenPdfExport;
  final VoidCallback? onSharePng;
  final VoidCallback? onDirectPrint;
  final Key? pngButtonKey;
  final Key? pdfButtonKey;
  final Key? printButtonKey;
  final Widget? extraAction;

  const UnifiedQrExportActionBar({
    super.key,
    required this.busy,
    required this.onSavePng,
    required this.onOpenPdfExport,
    this.onSharePng,
    this.onDirectPrint,
    this.pngButtonKey,
    this.pdfButtonKey,
    this.printButtonKey,
    this.extraAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: pngButtonKey,
            onPressed: busy ? null : onSavePng,
            icon: busy
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.photo_library_outlined, size: 16),
            label: const Text(
              'PNG 300 DPI',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textDark,
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFDCD1C5)),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ),
        if (onSharePng != null) ...[
          const SizedBox(width: 6),
          SizedBox(
            height: 40,
            child: OutlinedButton(
              onPressed: busy ? null : onSharePng,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryBrown,
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFDCD1C5)),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              child: const Icon(Icons.ios_share_rounded, size: 16),
            ),
          ),
        ],
        const SizedBox(width: 6),
        Expanded(
          child: FilledButton.icon(
            key: pdfButtonKey,
            onPressed: busy ? null : onOpenPdfExport,
            icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
            label: const Text(
              'Export PDF',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryBrown,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ),
        if (onDirectPrint != null) ...[
          const SizedBox(width: 6),
          SizedBox(
            height: 40,
            child: OutlinedButton(
              key: printButtonKey,
              onPressed: busy ? null : onDirectPrint,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryBrown,
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFDCD1C5)),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              child: const Icon(Icons.print_rounded, size: 16),
            ),
          ),
        ],
        if (extraAction != null) ...[
          const SizedBox(width: 6),
          extraAction!,
        ],
      ],
    );
  }
}

enum UnifiedQrExportChoice {
  savePng300Dpi,
  sharePng300Dpi,
  singleExactPdf,
  batchAllPdf,
  sheetA4Pdf,
  sheetA3PlusPdf,
  directPrintPdf,
  thermalBluetooth,
}

/// Modal export sheet exposing identical 300 DPI PNG + vector PDF + A4/A3+
/// imposition + print options across Live Brew, Waiters Call, Google Review,
/// and 3-in-1 QR studios.
class UnifiedQrExportSheet extends StatelessWidget {
  final String studioTitle;
  final UnifiedQrPrintConfig config;
  final int batchItemCount;
  final bool showThermalOption;
  final VoidCallback? onOpenThermal;
  final ValueChanged<UnifiedQrExportChoice> onSelectChoice;

  const UnifiedQrExportSheet({
    super.key,
    required this.studioTitle,
    required this.config,
    this.batchItemCount = 1,
    this.showThermalOption = false,
    this.onOpenThermal,
    required this.onSelectChoice,
  });

  static Future<void> show(
    BuildContext context, {
    required String studioTitle,
    required UnifiedQrPrintConfig config,
    int batchItemCount = 1,
    bool showThermalOption = false,
    VoidCallback? onOpenThermal,
    required Future<void> Function(UnifiedQrExportChoice choice) onSelectChoice,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => UnifiedQrExportSheet(
        studioTitle: studioTitle,
        config: config,
        batchItemCount: batchItemCount,
        showThermalOption: showThermalOption,
        onOpenThermal: onOpenThermal,
        onSelectChoice: (choice) {
          Navigator.of(ctx).pop();
          onSelectChoice(choice);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a4Plan = config.impositionPlan(SheetPaperFormat.a4);
    final a3Plan = config.impositionPlan(SheetPaperFormat.a3Plus);
    final maxH = MediaQuery.of(context).size.height * 0.85;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD6CEC4),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Export & Cetak • $studioTitle',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${config.formattedDimensionsCm} • 300 DPI (${config.formatted300DpiPx})'
              '${config.includeBleedAndCropMarks ? ' • 3mm Bleed & Crop Marks' : ''}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            const _SectionLabel('GAMBAR RESOLUSI TINGGI (PNG 300 DPI)'),
            const SizedBox(height: 6),
            _ActionTile(
              icon: Icons.download_rounded,
              color: const Color(0xFF0F766E),
              title: 'Simpan PNG 300 DPI (Galeri / File)',
              subtitle:
                  'Simpan gambar presisi rasio ${config.formattedDimensionsCm} (${config.formatted300DpiPx})',
              onTap: () => onSelectChoice(UnifiedQrExportChoice.savePng300Dpi),
            ),
            _ActionTile(
              icon: Icons.share_rounded,
              color: const Color(0xFF0369A1),
              title: 'Bagikan PNG 300 DPI',
              subtitle: 'Kirim langsung ke WhatsApp, Canva, atau percetakan',
              onTap: () => onSelectChoice(UnifiedQrExportChoice.sharePng300Dpi),
            ),
            const SizedBox(height: 12),
            const _SectionLabel('DOKUMEN VEKTOR PRESISI (PDF ANTI-PECAH)'),
            const SizedBox(height: 6),
            _ActionTile(
              icon: Icons.crop_portrait_rounded,
              color: AppTheme.primaryBrown,
              title: 'PDF Ukuran Tepat (${config.formattedDimensionsCm})',
              subtitle: '1 halaman proporsional 1:1 sesuai preview',
              onTap: () => onSelectChoice(UnifiedQrExportChoice.singleExactPdf),
            ),
            if (batchItemCount > 1)
              _ActionTile(
                icon: Icons.library_books_rounded,
                color: const Color(0xFF7C3AED),
                title: 'PDF Batch Semua ($batchItemCount Kartu)',
                subtitle:
                    '1 halaman per meja/kursi di ukuran ${config.formattedDimensionsCm}',
                onTap: () => onSelectChoice(UnifiedQrExportChoice.batchAllPdf),
              ),
            _ActionTile(
              icon: Icons.grid_view_rounded,
              color: const Color(0xFFB45309),
              title: 'Lembar Cetak A4 (${a4Plan.totalCount} kartu/lembar)',
              subtitle:
                  'Susunan otomatis ${a4Plan.columns}×${a4Plan.rows}'
                  '${a4Plan.rotated ? ' (Rotasi 90°)' : ''} + garis potong',
              onTap: () => onSelectChoice(UnifiedQrExportChoice.sheetA4Pdf),
            ),
            _ActionTile(
              icon: Icons.view_module_rounded,
              color: const Color(0xFF4338CA),
              title: 'Lembar Cetak A3+ (${a3Plan.totalCount} kartu/lembar)',
              subtitle:
                  'Susunan cetak offset ${a3Plan.columns}×${a3Plan.rows}'
                  '${a3Plan.rotated ? ' (Rotasi 90°)' : ''} + garis potong',
              onTap: () => onSelectChoice(UnifiedQrExportChoice.sheetA3PlusPdf),
            ),
            const SizedBox(height: 12),
            const _SectionLabel('PRINT LANGSUNG'),
            const SizedBox(height: 6),
            _ActionTile(
              icon: Icons.print_rounded,
              color: AppTheme.textDark,
              title: 'Cetak Langsung (Printer / AirPrint / Windows)',
              subtitle: 'Buka dialog printer dengan ukuran PDF presisi',
              onTap: () => onSelectChoice(UnifiedQrExportChoice.directPrintPdf),
            ),
            if (showThermalOption && onOpenThermal != null)
              _ActionTile(
                icon: Icons.receipt_long_rounded,
                color: const Color(0xFF047857),
                title: 'Cetak Slip Thermal Bluetooth (58 / 80 mm)',
                subtitle: 'Kirim langsung ke printer struk Bluetooth kedai',
                onTap: () {
                  Navigator.of(context).pop();
                  onOpenThermal!();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
        color: AppTheme.textMuted,
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFBF8F4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5DCD3)),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppTheme.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact one-tap paper size bar (`A4`, `A5`, `A6` + optional extended table/sticker sizes + orientation swap)
/// shared across all 4 Caffee Labs QR studios so users can switch sizes rapidly.
class UnifiedQrQuickSizeStrip extends StatelessWidget {
  final UnifiedQrPrintConfig config;
  final ValueChanged<UnifiedQrSizePreset> onSelectPreset;
  final VoidCallback onSwapOrientation;
  final VoidCallback? onOpenCustomSize;
  final String keyPrefix;
  final bool compact;
  final bool showExtendedPresets;

  const UnifiedQrQuickSizeStrip({
    super.key,
    required this.config,
    required this.onSelectPreset,
    required this.onSwapOrientation,
    this.onOpenCustomSize,
    this.keyPrefix = 'unified_quick_',
    this.compact = false,
    this.showExtendedPresets = false,
  });

  static bool _matchesPaper(double wMm, double hMm, double targetW, double targetH) {
    final norm = (wMm - targetW).abs() < 1.2 && (hMm - targetH).abs() < 1.2;
    final rot = (wMm - targetH).abs() < 1.2 && (hMm - targetW).abs() < 1.2;
    return norm || rot;
  }

  @override
  Widget build(BuildContext context) {
    final isA4 = _matchesPaper(config.widthMm, config.heightMm, 210.0, 297.0);
    final isA5 = _matchesPaper(config.widthMm, config.heightMm, 148.0, 210.0);
    final isA6 = _matchesPaper(config.widthMm, config.heightMm, 105.0, 148.0);
    final isA6Card4PerA4 = _matchesPaper(config.widthMm, config.heightMm, 105.0, 148.0) &&
        config.sizePreset == UnifiedQrSizePreset.a6Card4PerA4;
    final isSticker70 = _matchesPaper(config.widthMm, config.heightMm, 70.0, 70.0);
    final isCashier80x120 =
        _matchesPaper(config.widthMm, config.heightMm, 80.0, 120.0);
    final isCr80 = _matchesPaper(config.widthMm, config.heightMm, 54.0, 85.6);
    final isCounterWide =
        _matchesPaper(config.widthMm, config.heightMm, 200.0, 90.0);
    final isCustomDim = config.sizePreset == UnifiedQrSizePreset.custom ||
        (!isA4 &&
            !isA5 &&
            !isA6 &&
            !isA6Card4PerA4 &&
            !isSticker70 &&
            !isCashier80x120 &&
            !isCr80 &&
            !isCounterWide);
    final landscape = config.isLandscape;

    Widget buildBtn({
      required Key key,
      required String label,
      required bool active,
      required VoidCallback onTap,
      IconData? icon,
    }) {
      return InkWell(
        key: key,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: compact ? 4 : 5,
          ),
          decoration: BoxDecoration(
            color: active ? AppTheme.primaryBrown : const Color(0xFFF6F1EB),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? AppTheme.primaryBrown : const Color(0xFFDDD2C6),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 12.5,
                  color: active ? Colors.white : AppTheme.primaryBrown,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: compact ? 10.5 : 11,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : AppTheme.textDark,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!compact) ...[
            const Icon(
              Icons.straighten_rounded,
              size: 14,
              color: AppTheme.primaryBrown,
            ),
            const SizedBox(width: 5),
            const Text(
              'Ukuran:',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(width: 6),
          ],
          buildBtn(
            key: Key('${keyPrefix}a4'),
            label: 'A4',
            active: isA4,
            onTap: () => onSelectPreset(
              landscape
                  ? UnifiedQrSizePreset.displayA4Landscape
                  : UnifiedQrSizePreset.displayA4,
            ),
          ),
          const SizedBox(width: 5),
          buildBtn(
            key: Key('${keyPrefix}a5'),
            label: 'A5',
            active: isA5,
            onTap: () => onSelectPreset(
              landscape
                  ? UnifiedQrSizePreset.displayA5Landscape
                  : UnifiedQrSizePreset.displayA5,
            ),
          ),
          const SizedBox(width: 5),
          buildBtn(
            key: Key('${keyPrefix}a6'),
            label: 'A6',
            active: isA6 && !isA6Card4PerA4,
            onTap: () => onSelectPreset(
              landscape
                  ? UnifiedQrSizePreset.tentA6Landscape
                  : UnifiedQrSizePreset.tentA6,
            ),
          ),
          const SizedBox(width: 5),
          buildBtn(
            key: Key('${keyPrefix}a6_4per_a4'),
            label: 'A6 4/A4',
            active: isA6Card4PerA4,
            onTap: () => onSelectPreset(UnifiedQrSizePreset.a6Card4PerA4),
          ),
          if (showExtendedPresets) ...[
            const SizedBox(width: 5),
            buildBtn(
              key: Key('${keyPrefix}sticker70'),
              label: '7×7 cm',
              active: isSticker70,
              onTap: () => onSelectPreset(UnifiedQrSizePreset.sticker70),
            ),
            const SizedBox(width: 5),
            buildBtn(
              key: Key('${keyPrefix}cashier80x120'),
              label: '8×12 cm',
              active: isCashier80x120,
              onTap: () => onSelectPreset(UnifiedQrSizePreset.cashier80x120),
            ),
            const SizedBox(width: 5),
            buildBtn(
              key: Key('${keyPrefix}cr80Nfc'),
              label: 'CR80 NFC',
              active: isCr80,
              onTap: () => onSelectPreset(UnifiedQrSizePreset.cr80Nfc),
            ),
            const SizedBox(width: 5),
            buildBtn(
              key: Key('${keyPrefix}counterWide'),
              label: '20×9 cm',
              active: isCounterWide,
              onTap: () => onSelectPreset(UnifiedQrSizePreset.counterWide),
            ),
          ],
          const SizedBox(width: 6),
          buildBtn(
            key: Key('${keyPrefix}rotate'),
            label: landscape ? 'Land' : 'Port',
            active: false,
            icon: Icons.screen_rotation_rounded,
            onTap: onSwapOrientation,
          ),
          if (onOpenCustomSize != null) ...[
            const SizedBox(width: 5),
            buildBtn(
              key: Key('${keyPrefix}custom'),
              label: isCustomDim
                  ? 'Custom (${config.formattedDimensionsCm})'
                  : 'Custom cm',
              active: isCustomDim,
              icon: Icons.tune_rounded,
              onTap: onOpenCustomSize!,
            ),
          ],
        ],
      ),
    );
  }
}
