import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../data/brew_visual_catalog.dart';
import '../../../../data/world_indonesia_beans_service.dart';
import '../../../../theme/app_theme.dart';

/// Section 2: Recipe metadata, visually highlighted Selected Bean card,
/// and high-contrast icon-only Tasting Notes (showing ONLY selected notes).
class EditorBeanNotesSection extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController authorController;
  final TextEditingController beanController;
  final TextEditingController tastingController;
  final bool customBeanManual;
  final String selectedBeanName;
  final String selectedVariety;
  final String selectedProcess;
  final String selectedRoast;
  final Set<String> selectedNoteLabels;
  final VoidCallback onShowBeanModal;
  final VoidCallback onShowNotesModal;
  final VoidCallback onToggleCustomBeanManual;
  final ValueChanged<String> onToggleNote;

  const EditorBeanNotesSection({
    super.key,
    required this.titleController,
    required this.authorController,
    required this.beanController,
    required this.tastingController,
    required this.customBeanManual,
    required this.selectedBeanName,
    this.selectedVariety = 'Single Origin',
    this.selectedProcess = 'Washed',
    this.selectedRoast = 'Light-Medium',
    required this.selectedNoteLabels,
    required this.onShowBeanModal,
    required this.onShowNotesModal,
    required this.onToggleCustomBeanManual,
    required this.onToggleNote,
  });

  BeanVisualItem? _resolveSelectedBeanVisual() {
    final target = selectedBeanName.trim().toLowerCase();
    if (target.isEmpty) return null;
    final all = WorldIndonesiaBeansService.instance.allMergedVisualBeans;
    for (final b in all) {
      if (b.name.trim().toLowerCase() == target) return b;
    }
    for (final b in BrewVisualCatalog.beans) {
      if (b.name.trim().toLowerCase() == target) return b;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final matchedBean = _resolveSelectedBeanVisual();
    final beanColor = matchedBean?.color ?? AppTheme.primaryBrown;
    final beanEmoji = matchedBean?.emoji ?? '☕';
    final displayBeanName = customBeanManual && beanController.text.trim().isNotEmpty
        ? beanController.text.trim()
        : (selectedBeanName.trim().isNotEmpty
            ? selectedBeanName.trim()
            : 'Pilih Biji Kopi');
    final regionText = matchedBean?.region ?? 'Single Origin / Custom';
    final metaLine = '$selectedVariety • $selectedProcess • $selectedRoast';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10.0),
          child: Text(
            '2. Biji Kopi, Varietas & Tasting Notes',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(
                titleController,
                'Judul Resep (contoh: Sweet Floral V60 Ryan)',
                CupertinoIcons.tag_fill,
              ),
              _field(
                authorController,
                'Nama Pembuat Resep (Barista)',
                CupertinoIcons.person_fill,
              ),
              const Divider(height: 20),

              // SELECTED BEAN VISUAL CARD
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Biji Kopi Digunakan:',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onShowBeanModal,
                    icon: const Icon(
                      CupertinoIcons.square_grid_2x2_fill,
                      size: 14,
                      color: AppTheme.primaryBrown,
                    ),
                    label: const Text(
                      'Pilih Biji',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryBrown,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              InkWell(
                key: const Key('editor_selected_bean_card'),
                borderRadius: BorderRadius.circular(16),
                onTap: onShowBeanModal,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: beanColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: beanColor.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Distinct visual bean icon badge with high-contrast white inner core
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: beanColor,
                                width: 2.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: beanColor.withValues(alpha: 0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              beanEmoji,
                              style: const TextStyle(fontSize: 26),
                            ),
                          ),
                          Positioned(
                            right: -4,
                            bottom: -4,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: beanColor,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 1.5),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.check,
                                size: 11,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              regionText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: beanColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              displayBeanName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              metaLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FilledButton(
                            key: const Key('editor_change_bean_btn'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.primaryBrown,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: onShowBeanModal,
                            child: const Text(
                              'Ganti',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          InkWell(
                            onTap: onToggleCustomBeanManual,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Text(
                                customBeanManual ? 'Tutup' : 'Edit Teks',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.accentAmber,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (customBeanManual) ...[
                const SizedBox(height: 10),
                _field(
                  beanController,
                  'Ketik Kustom Teks Biji Kopi / Origin',
                  CupertinoIcons.pencil,
                  isRequired: false,
                ),
              ],

              const Divider(height: 24),

              // TASTING NOTES HEADER (Selected Only, Icon-Only, High Contrast)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Tasting Notes Terpilih:',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onShowNotesModal,
                    icon: const Icon(
                      CupertinoIcons.sparkles,
                      size: 14,
                      color: AppTheme.primaryBrown,
                    ),
                    label: const Text(
                      'Pilih Notes',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryBrown,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // ONLY SELECTED TASTING NOTES — PURE HIGH-CONTRAST ICONS (NO TEXT INSIDE BADGE)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ...selectedNoteLabels.map((label) {
                    final item = BrewVisualCatalog.matchNote(label);
                    return Tooltip(
                      message: '$label (ketuk untuk hapus)',
                      child: InkWell(
                        key: Key('editor_selected_note_icon_$label'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => onToggleNote(label),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: item.color,
                                  width: 2.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: item.color.withValues(alpha: 0.22),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                item.emoji,
                                style: const TextStyle(fontSize: 22),
                              ),
                            ),
                            Positioned(
                              top: -4,
                              right: -4,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: item.color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.4,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.close,
                                  size: 10,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  InkWell(
                    key: const Key('editor_add_notes_btn'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: onShowNotesModal,
                    child: Container(
                      width: selectedNoteLabels.isEmpty ? null : 44,
                      height: 44,
                      padding: selectedNoteLabels.isEmpty
                          ? const EdgeInsets.symmetric(horizontal: 14)
                          : EdgeInsets.zero,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBrown.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.primaryBrown,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: selectedNoteLabels.isEmpty
                          ? const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  size: 18,
                                  color: AppTheme.primaryBrown,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Tambah Tasting Notes',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryBrown,
                                  ),
                                ),
                              ],
                            )
                          : const Icon(
                              Icons.add_rounded,
                              size: 22,
                              color: AppTheme.primaryBrown,
                            ),
                    ),
                  ),
                ],
              ),

              if (selectedNoteLabels.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Ringkasan Notes: ${tastingController.text}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      fontStyle: FontStyle.italic,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isRequired = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        controller: controller,
        validator: (value) {
          final trimmed = value?.trim() ?? '';
          if (!isRequired && trimmed.isEmpty) return null;
          if (trimmed.isEmpty) return 'Wajib diisi';
          return null;
        },
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 13),
          prefixIcon: Icon(icon, size: 18, color: AppTheme.primaryBrown),
          filled: true,
          fillColor: AppTheme.bgCream.withValues(alpha: 0.5),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                BorderSide(color: AppTheme.primaryBrown.withValues(alpha: 0.15)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                BorderSide(color: AppTheme.primaryBrown.withValues(alpha: 0.15)),
          ),
        ),
      ),
    );
  }
}
