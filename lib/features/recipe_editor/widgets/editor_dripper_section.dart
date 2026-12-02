import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/optimized_coffee_image.dart';
import '../../../../theme/app_theme.dart';
import '../../brew_methods/models/brew_method_item.dart';

/// Compact 3D Brew Method & Dripper selector matching HomeScreen 3D artwork.
/// Displays 3 quick 3D image slots + a "More" button opening all 18 3D methods
/// in a searchable modal grid (no horizontal scrolling list or text chip clutter).
class EditorDripperSection extends StatelessWidget {
  final bool customDripperManual;
  final String selectedMethodId;
  final String selectedMethodTitle;
  final TextEditingController methodController;
  final ValueChanged<BrewMethodItem> onSelectMethod;
  final VoidCallback onSelectManual;

  const EditorDripperSection({
    super.key,
    required this.customDripperManual,
    required this.selectedMethodId,
    required this.selectedMethodTitle,
    required this.methodController,
    required this.onSelectMethod,
    required this.onSelectManual,
  });

  static const List<String> _defaultTopIds = [
    'hario_v60',
    'japanese_drip',
    'kalita_wave',
  ];

  List<BrewMethodItem> _resolveQuickThreeMethods() {
    final all = BrewMethodItem.allMethods;
    final selectedItem = all.cast<BrewMethodItem?>().firstWhere(
          (m) => m?.id == selectedMethodId,
          orElse: () => null,
        );

    final ordered = <BrewMethodItem>[];
    if (selectedItem != null && !_defaultTopIds.contains(selectedItem.id)) {
      ordered.add(selectedItem);
    }
    for (final id in _defaultTopIds) {
      if (ordered.length >= 3) break;
      final found = all.cast<BrewMethodItem?>().firstWhere(
            (m) => m?.id == id,
            orElse: () => null,
          );
      if (found != null && !ordered.any((e) => e.id == found.id)) {
        ordered.add(found);
      }
    }
    return ordered.take(3).toList();
  }

  void _openAllMethodsModal(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _BrewMethodPickerSheet(
        selectedMethodId: customDripperManual ? '' : selectedMethodId,
        customDripperManual: customDripperManual,
        onSelectMethod: (item) {
          Navigator.pop(ctx);
          onSelectMethod(item);
        },
        onSelectManual: () {
          Navigator.pop(ctx);
          onSelectManual();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final quickThree = _resolveQuickThreeMethods();
    final activeDisplayTitle = customDripperManual
        ? (methodController.text.trim().isEmpty
            ? 'Alat Custom'
            : methodController.text.trim())
        : selectedMethodTitle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '1. Pilih Alat Dripper & Metode Seduh',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(
              CupertinoIcons.checkmark_seal_fill,
              size: 14,
              color: AppTheme.primaryBrown,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Terpilih: $activeDisplayTitle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryBrown,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < quickThree.length; i++) ...[
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _Compact3DMethodSlot(
                    key: Key('editor_method_slot_${quickThree[i].id}'),
                    item: quickThree[i],
                    selected:
                        !customDripperManual && selectedMethodId == quickThree[i].id,
                    onTap: () => onSelectMethod(quickThree[i]),
                  ),
                ),
              ),
            ],
            Expanded(
              child: Tooltip(
                message: 'Lihat semua metode & dripper',
                child: InkWell(
                  key: const Key('editor_method_more_btn'),
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _openAllMethodsModal(context),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: customDripperManual
                            ? AppTheme.primaryBrown.withValues(alpha: 0.12)
                            : AppTheme.surfaceWhite,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: customDripperManual
                              ? AppTheme.primaryBrown
                              : AppTheme.primaryBrown.withValues(alpha: 0.25),
                          width: customDripperManual ? 2.0 : 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            CupertinoIcons.square_grid_2x2_fill,
                            size: 24,
                            color: AppTheme.primaryBrown,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'More',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryBrown,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (customDripperManual) ...[
          const SizedBox(height: 12),
          TextFormField(
            controller: methodController,
            decoration: InputDecoration(
              labelText: 'Ketik Nama Alat Dripper Manual',
              labelStyle: const TextStyle(fontSize: 13),
              prefixIcon: const Icon(
                CupertinoIcons.wrench_fill,
                size: 18,
                color: AppTheme.primaryBrown,
              ),
              filled: true,
              fillColor: AppTheme.surfaceWhite,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: AppTheme.primaryBrown.withValues(alpha: 0.2),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Compact3DMethodSlot extends StatelessWidget {
  final BrewMethodItem item;
  final bool selected;
  final VoidCallback onTap;

  const _Compact3DMethodSlot({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: item.titleId,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFFFF8EE) : AppTheme.surfaceWhite,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? AppTheme.primaryBrown
                    : Colors.black.withValues(alpha: 0.06),
                width: selected ? 2.2 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: selected
                      ? AppTheme.primaryBrown.withValues(alpha: 0.14)
                      : Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(
                  child: OptimizedCoffeeImage(
                    imageUrlOrAsset: item.imageAsset,
                    width: 58,
                    height: 58,
                    fit: BoxFit.contain,
                    errorWidget: Icon(
                      Icons.coffee_rounded,
                      size: 32,
                      color: Colors.brown.shade400,
                    ),
                  ),
                ),
                if (selected)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBrown,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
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
          ),
        ),
      ),
    );
  }
}

class _BrewMethodPickerSheet extends StatefulWidget {
  final String selectedMethodId;
  final bool customDripperManual;
  final ValueChanged<BrewMethodItem> onSelectMethod;
  final VoidCallback onSelectManual;

  const _BrewMethodPickerSheet({
    required this.selectedMethodId,
    required this.customDripperManual,
    required this.onSelectMethod,
    required this.onSelectManual,
  });

  @override
  State<_BrewMethodPickerSheet> createState() => _BrewMethodPickerSheetState();
}

class _BrewMethodPickerSheetState extends State<_BrewMethodPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = BrewMethodItem.allMethods.where((m) {
      if (q.isEmpty) return true;
      return m.title.toLowerCase().contains(q) ||
          m.titleId.toLowerCase().contains(q) ||
          m.subtitle.toLowerCase().contains(q) ||
          m.category.toLowerCase().contains(q);
    }).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: const BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Semua Metode Seduh & Dripper',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textDark,
                        ),
                      ),
                      Text(
                        'Pilih gambar alat 3D untuk resep Anda',
                        style:
                            TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(CupertinoIcons.xmark_circle_fill,
                      color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Cari alat seduh (V60, Origami, Aeropress...)',
                prefixIcon: const Icon(CupertinoIcons.search,
                    size: 18, color: AppTheme.primaryBrown),
                filled: true,
                fillColor: AppTheme.bgCream.withValues(alpha: 0.7),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.84,
              ),
              itemCount: filtered.length,
              itemBuilder: (ctx, idx) {
                final item = filtered[idx];
                final isSel =
                    !widget.customDripperManual && widget.selectedMethodId == item.id;
                return InkWell(
                  key: Key('editor_modal_method_${item.id}'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => widget.onSelectMethod(item),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSel
                          ? const Color(0xFFFFF8EE)
                          : AppTheme.bgCream.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSel
                            ? AppTheme.primaryBrown
                            : const Color(0xFFE7DDD1),
                        width: isSel ? 2.0 : 1.0,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: OptimizedCoffeeImage(
                            imageUrlOrAsset: item.imageAsset,
                            width: 62,
                            height: 62,
                            fit: BoxFit.contain,
                            errorWidget: Icon(
                              Icons.coffee_rounded,
                              size: 32,
                              color: Colors.brown.shade400,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.titleId,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight:
                                isSel ? FontWeight.w800 : FontWeight.w700,
                            color: isSel
                                ? AppTheme.primaryBrown
                                : AppTheme.textDark,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: OutlinedButton.icon(
                key: const Key('editor_method_manual_option'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
                  foregroundColor: AppTheme.primaryBrown,
                  side: const BorderSide(color: AppTheme.primaryBrown),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: widget.onSelectManual,
                icon: const Icon(CupertinoIcons.pencil, size: 17),
                label: const Text(
                  'Alat Custom / Ketik Manual',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
