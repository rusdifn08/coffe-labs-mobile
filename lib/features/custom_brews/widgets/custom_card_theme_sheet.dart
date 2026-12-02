import 'package:flutter/material.dart';
import '../../../services/api_service.dart';
import '../../../services/recipe_sanitizer.dart';
import '../../../theme/app_theme.dart';
import '../models/custom_recipe_card_theme.dart';
import 'custom_recipe_pro_card.dart';

Future<bool?> showCustomCardThemeSheet(
  BuildContext context, {
  required Map<String, dynamic> recipe,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _CustomCardThemeSheet(recipe: recipe),
  );
}

class _CustomCardThemeSheet extends StatefulWidget {
  final Map<String, dynamic> recipe;

  const _CustomCardThemeSheet({required this.recipe});

  @override
  State<_CustomCardThemeSheet> createState() => _CustomCardThemeSheetState();
}

class _CustomCardThemeSheetState extends State<_CustomCardThemeSheet> {
  late String _selectedThemeId;
  late String _selectedPattern;
  late final TextEditingController _badgeCtrl;
  bool _saving = false;

  static const Map<String, String> _patternLabels = {
    'waves': 'Gelombang',
    'dots': 'Titik',
    'rings': 'Cincin',
    'minimal': 'Minimal',
  };

  @override
  void initState() {
    super.initState();
    final rawTheme = (widget.recipe['cardThemeId'] ?? '').toString().trim();
    _selectedThemeId = rawTheme.isEmpty ? 'auto' : rawTheme;
    final rawPattern = (widget.recipe['cardPattern'] ?? '').toString().trim();
    _selectedPattern = CustomCardThemePreset.patternOptions.contains(rawPattern)
        ? rawPattern
        : 'waves';
    _badgeCtrl = TextEditingController(
      text: (widget.recipe['cardBadgeText'] ?? '').toString().trim(),
    );
  }

  @override
  void dispose() {
    _badgeCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _previewRecipe => {
        ...widget.recipe,
        'cardThemeId': _selectedThemeId == 'auto' ? '' : _selectedThemeId,
        'cardPattern': _selectedPattern,
        'cardBadgeText': _badgeCtrl.text.trim(),
      };

  Future<void> _save() async {
    setState(() => _saving = true);
    final id = RecipeSanitizer.toInt(widget.recipe['id'], 0);
    await ApiService.updateRecipe(id, {
      ...widget.recipe,
      'cardThemeId': _selectedThemeId == 'auto' ? '' : _selectedThemeId,
      'cardPattern': _selectedPattern,
      'cardBadgeText': _badgeCtrl.text.trim(),
    });
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + bottomInset + MediaQuery.of(context).viewPadding.bottom,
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
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Kustomisasi Tema Kartu Resep',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: SizedBox(
                width: 190,
                height: 256,
                child: CustomRecipeProCard(
                  rawRecipe: _previewRecipe,
                  isPreview: true,
                  onTap: () {},
                  onBrewTap: () {},
                  onEditTap: () {},
                  onOpenActions: () {},
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pilih Tema Warna',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 62,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: CustomCardThemePreset.selectorPresets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, index) {
                  final preset = CustomCardThemePreset.selectorPresets[index];
                  final selected = _selectedThemeId == preset.id;
                  return GestureDetector(
                    key: Key('theme_swatch_${preset.id}'),
                    onTap: () => setState(() => _selectedThemeId = preset.id),
                    child: Column(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [preset.gradientStart, preset.gradientEnd],
                            ),
                            border: Border.all(
                              color: selected ? AppTheme.textDark : Colors.white,
                              width: selected ? 2.5 : 1.5,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: preset.gradientStart.withValues(alpha: 0.35),
                                      blurRadius: 8,
                                    ),
                                  ]
                                : null,
                          ),
                          child: selected
                              ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                              : null,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          preset.nameId,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                            color: selected ? AppTheme.textDark : AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Motif Header Kartu',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CustomCardThemePreset.patternOptions.map((pat) {
                final selected = _selectedPattern == pat;
                return ChoiceChip(
                  label: Text(_patternLabels[pat] ?? pat),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedPattern = pat),
                  selectedColor: AppTheme.primaryBrown.withValues(alpha: 0.16),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            const Text(
              'Badge Label Khusus',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: CustomCardThemePreset.badgePresets.map((badge) {
                final selected = _badgeCtrl.text.trim() == badge;
                return ChoiceChip(
                  label: Text(badge.isEmpty ? 'Tanpa Badge' : badge),
                  selected: selected,
                  onSelected: (_) => setState(() => _badgeCtrl.text = badge),
                  selectedColor: AppTheme.accentAmber.withValues(alpha: 0.22),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _badgeCtrl,
              maxLength: 16,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Tulis label badge custom (opsional)',
                isDense: true,
                filled: true,
                fillColor: AppTheme.bgCream,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                key: const Key('save_card_theme_btn'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBrown,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Simpan Tema Kartu',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
