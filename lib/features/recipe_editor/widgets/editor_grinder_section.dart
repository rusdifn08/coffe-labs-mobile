import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../data/brew_visual_catalog.dart';
import '../../../../theme/app_theme.dart';
import 'grinder_thumbnail_image.dart';

/// Section 4: Professional 6-card Grind Size selector (Fine..Coarse+)
/// plus an optional collapsible Grinder & Click dial-in panel hidden behind an arrow toggle.
class EditorGrinderSection extends StatefulWidget {
  final GrinderModel selectedGrinder;
  final String selectedGrindPreset;
  final int currentClicks;
  final List<Map<String, String>> grindPresets;
  final TextEditingController descController;
  final VoidCallback onOpenGrinderPicker;
  final ValueChanged<String> onPresetSelected;
  final ValueChanged<int> onClicksChanged;
  final bool initiallyExpanded;
  final ValueChanged<bool>? onGrinderExpandedChanged;

  const EditorGrinderSection({
    super.key,
    required this.selectedGrinder,
    required this.selectedGrindPreset,
    required this.currentClicks,
    required this.grindPresets,
    required this.descController,
    required this.onOpenGrinderPicker,
    required this.onPresetSelected,
    required this.onClicksChanged,
    this.initiallyExpanded = false,
    this.onGrinderExpandedChanged,
  });

  @override
  State<EditorGrinderSection> createState() => _EditorGrinderSectionState();
}

class _EditorGrinderSectionState extends State<EditorGrinderSection> {
  late bool _grinderExpanded;

  @override
  void initState() {
    super.initState();
    _grinderExpanded = widget.initiallyExpanded;
  }

  void _toggleExpanded() {
    setState(() => _grinderExpanded = !_grinderExpanded);
    widget.onGrinderExpandedChanged?.call(_grinderExpanded);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10.0),
          child: Text(
            '4. Grind Size Coffee',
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
              const Text(
                'Pilih Ukuran Gilingan Kopi:',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 10),

              // 6 GRIND SIZE CARDS (3 COLUMNS x 2 ROWS)
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = 8.0;
                  final cardW =
                      ((constraints.maxWidth - spacing * 2) / 3).clamp(72.0, 220.0);
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: List.generate(widget.grindPresets.length, (i) {
                      final g = widget.grindPresets[i];
                      final label = g['label'] ?? 'Medium';
                      final microns = g['microns'] ?? '';
                      final level = int.tryParse(g['level'] ?? '') ?? (i + 1);
                      final selected = widget.selectedGrindPreset == label;

                      return SizedBox(
                        width: cardW,
                        child: InkWell(
                          key: Key('editor_grind_card_$label'),
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => widget.onPresetSelected(label),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.primaryBrown
                                  : AppTheme.bgCream.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected
                                    ? AppTheme.primaryBrown
                                    : const Color(0xFFE4D8CA),
                                width: selected ? 1.8 : 1.0,
                              ),
                              boxShadow: selected
                                  ? [
                                      BoxShadow(
                                        color: AppTheme.primaryBrown
                                            .withValues(alpha: 0.2),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _CoffeeGrainPreview(
                                  level: level.clamp(1, 6),
                                  selected: selected,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: selected
                                        ? Colors.white
                                        : AppTheme.textDark,
                                  ),
                                ),
                                if (microns.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    microns,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.white.withValues(alpha: 0.85)
                                          : AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),

              const SizedBox(height: 14),

              // OPTIONAL COLLAPSIBLE GRINDER SELECTOR (HIDDEN BY DEFAULT WITH ARROW)
              Material(
                color: AppTheme.bgCream.withValues(alpha: 0.55),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: AppTheme.primaryBrown.withValues(alpha: 0.16),
                  ),
                ),
                child: Column(
                  children: [
                    InkWell(
                      key: const Key('editor_grinder_expand_toggle'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: _toggleExpanded,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBrown
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                CupertinoIcons.slider_horizontal_3,
                                size: 17,
                                color: AppTheme.primaryBrown,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Detail Grinder & Klik (Opsional)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.textDark,
                                    ),
                                  ),
                                  Text(
                                    _grinderExpanded
                                        ? '${widget.selectedGrinder.name} • ${widget.currentClicks} Klik'
                                        : 'Ketuk panah untuk atur merk grinder & klik',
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
                            const SizedBox(width: 6),
                            Icon(
                              _grinderExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 22,
                              color: AppTheme.primaryBrown,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_grinderExpanded) ...[
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            // VISUAL SELECTED GRINDER CARD
                            GestureDetector(
                              onTap: widget.onOpenGrinderPicker,
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceWhite,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppTheme.primaryBrown
                                        .withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    GrinderThumbnailImage(
                                      imagePath:
                                          widget.selectedGrinder.imagePath,
                                      isElectric:
                                          widget.selectedGrinder.isElectric,
                                      size: 52,
                                      borderRadius: 10,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 1.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: widget.selectedGrinder
                                                          .isElectric
                                                      ? AppTheme.accentAmber
                                                      : AppTheme.primaryBrown,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  widget.selectedGrinder
                                                          .isElectric
                                                      ? 'ELEKTRIK'
                                                      : 'MANUAL',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 8.5,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Flexible(
                                                child: Text(
                                                  '${widget.selectedGrinder.minClicks} - ${widget.selectedGrinder.maxClicks} Klik',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    color: AppTheme.textMuted,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            widget.selectedGrinder.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: AppTheme.textDark,
                                            ),
                                          ),
                                          Text(
                                            widget
                                                .selectedGrinder.typeDescription,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: AppTheme.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppTheme.primaryBrown,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      icon: const Icon(
                                        CupertinoIcons.square_grid_2x2,
                                        size: 14,
                                      ),
                                      label: const Text(
                                        'Pilih',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      onPressed: widget.onOpenGrinderPicker,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // INTERACTIVE STEPPER & CLICK DISPLAY
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceWhite,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppTheme.primaryBrown
                                      .withValues(alpha: 0.16),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Material(
                                        color: widget.currentClicks >
                                                widget.selectedGrinder.minClicks
                                            ? AppTheme.primaryBrown
                                            : Colors.grey.shade400,
                                        shape: const CircleBorder(),
                                        child: InkWell(
                                          customBorder: const CircleBorder(),
                                          onTap: widget.currentClicks >
                                                  widget
                                                      .selectedGrinder.minClicks
                                              ? () => widget.onClicksChanged(
                                                    widget.currentClicks - 1,
                                                  )
                                              : null,
                                          child: const Padding(
                                            padding: EdgeInsets.all(10),
                                            child: Icon(
                                              CupertinoIcons.minus,
                                              color: Colors.white,
                                              size: 18,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          child: Column(
                                            children: [
                                              Text(
                                                '${widget.currentClicks} Klik',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppTheme.primaryBrown,
                                                ),
                                              ),
                                              Text(
                                                '${widget.selectedGrinder.estimateMicrons(widget.currentClicks)} • ${widget.selectedGrindPreset}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: AppTheme.textDark,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Material(
                                        color: widget.currentClicks <
                                                widget.selectedGrinder.maxClicks
                                            ? AppTheme.primaryBrown
                                            : Colors.grey.shade400,
                                        shape: const CircleBorder(),
                                        child: InkWell(
                                          customBorder: const CircleBorder(),
                                          onTap: widget.currentClicks <
                                                  widget
                                                      .selectedGrinder.maxClicks
                                              ? () => widget.onClicksChanged(
                                                    widget.currentClicks + 1,
                                                  )
                                              : null,
                                          child: const Padding(
                                            padding: EdgeInsets.all(10),
                                            child: Icon(
                                              CupertinoIcons.plus,
                                              color: Colors.white,
                                              size: 18,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SliderTheme(
                                    data: SliderTheme.of(context).copyWith(
                                      activeTrackColor: AppTheme.primaryBrown,
                                      inactiveTrackColor: Colors.grey.shade300,
                                      thumbColor: AppTheme.accentAmber,
                                      trackHeight: 4,
                                    ),
                                    child: Slider(
                                      value: widget.currentClicks
                                          .toDouble()
                                          .clamp(
                                            widget.selectedGrinder.minClicks
                                                .toDouble(),
                                            widget.selectedGrinder.maxClicks
                                                .toDouble(),
                                          ),
                                      min: widget.selectedGrinder.minClicks
                                          .toDouble(),
                                      max: widget.selectedGrinder.maxClicks
                                          .toDouble(),
                                      divisions:
                                          widget.selectedGrinder.maxClicks -
                                              widget.selectedGrinder.minClicks,
                                      onChanged: (val) =>
                                          widget.onClicksChanged(val.round()),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),
              TextFormField(
                controller: widget.descController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Catatan Filosofi & Teknik Seduh (Opsional)',
                  labelStyle: const TextStyle(fontSize: 13),
                  prefixIcon: const Icon(
                    CupertinoIcons.text_quote,
                    size: 18,
                    color: AppTheme.primaryBrown,
                  ),
                  filled: true,
                  fillColor: AppTheme.bgCream.withValues(alpha: 0.5),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: AppTheme.primaryBrown.withValues(alpha: 0.15),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Visual coffee particle coarseness indicator from 1 (Fine) to 6 (Coarse+).
class _CoffeeGrainPreview extends StatelessWidget {
  final int level;
  final bool selected;

  const _CoffeeGrainPreview({
    required this.level,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final dotColor = selected ? Colors.white : AppTheme.primaryBrown;
    final dotSize = (2.2 + level * 0.95).clamp(2.5, 7.8);
    final dotCount = (8 - level).clamp(3, 6);

    return Container(
      width: 44,
      height: 28,
      decoration: BoxDecoration(
        color: selected
            ? Colors.white.withValues(alpha: 0.16)
            : AppTheme.primaryBrown.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
      ),
      alignment: Alignment.center,
      child: Wrap(
        spacing: 2.5,
        runSpacing: 2.5,
        alignment: WrapAlignment.center,
        children: List.generate(
          dotCount,
          (_) => Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}
