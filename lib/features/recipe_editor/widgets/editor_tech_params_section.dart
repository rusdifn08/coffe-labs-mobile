import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../data/method_brew_blueprint.dart';
import '../models/recipe_ingredient_draft.dart';
import '../models/recipe_step_draft.dart';
import 'editor_param_stepper.dart';

class EditorTechParamsSection extends StatelessWidget {
  final TextEditingController coffeeController;
  final TextEditingController tempController;
  final TextEditingController waterController;
  final TextEditingController iceController;
  final bool isIcedMethod;
  final VoidCallback onParamChanged;

  final MethodBrewBlueprint? blueprint;
  final String? selectedEspressoSubPresetId;
  final ValueChanged<String>? onSelectEspressoSubPreset;
  final int coldBrewHours;
  final ValueChanged<int>? onColdBrewHoursChanged;

  final List<RecipeIngredientDraft> extraIngredients;
  final ValueChanged<RecipeIngredientDraft>? onAddIngredient;
  final ValueChanged<int>? onRemoveIngredient;
  final void Function(int index, int delta)? onStepIngredientAmount;

  const EditorTechParamsSection({
    super.key,
    required this.coffeeController,
    required this.tempController,
    required this.waterController,
    required this.iceController,
    required this.isIcedMethod,
    required this.onParamChanged,
    this.blueprint,
    this.selectedEspressoSubPresetId,
    this.onSelectEspressoSubPreset,
    this.coldBrewHours = 16,
    this.onColdBrewHoursChanged,
    this.extraIngredients = const [],
    this.onAddIngredient,
    this.onRemoveIngredient,
    this.onStepIngredientAmount,
  });

  Future<void> _openAddIngredientDialog(BuildContext context) async {
    if (onAddIngredient == null) return;
    final picked = await showDialog<RecipeIngredientDraft>(
      context: context,
      builder: (_) => const _AddIngredientDialog(),
    );
    if (picked != null) {
      onAddIngredient!(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bp = blueprint ?? MethodBrewBlueprint.forMethodId('hario_v60');
    final coffeeVal =
        double.tryParse(coffeeController.text.trim()) ?? bp.defaultCoffeeG;
    final liquidVal =
        double.tryParse(waterController.text.trim()) ?? bp.defaultLiquid;
    final tempVal =
        double.tryParse(tempController.text.trim()) ?? bp.defaultTempC;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10.0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '3. Parameter & Bahan Seduh',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBrown.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    bp.architectureBadge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryBrown,
                    ),
                  ),
                ),
              ),
            ],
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
              // ESPRESSO DRINK SUB-PRESETS (Latte, Cappuccino, Aren, Mocha, etc.)
              if (bp.style == EditorBrewStyle.espresso &&
                  onSelectEspressoSubPreset != null) ...[
                const Text(
                  'Jenis Minuman Espresso:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: MethodBrewBlueprint.espressoPresets.map((p) {
                      final isSel =
                          (selectedEspressoSubPresetId ?? 'double_espresso') ==
                              p.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: Key('espresso_preset_${p.id}'),
                          label: Text(p.label),
                          selected: isSel,
                          selectedColor: AppTheme.primaryBrown,
                          backgroundColor: AppTheme.bgCream,
                          labelStyle: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isSel ? Colors.white : AppTheme.textDark,
                          ),
                          onSelected: (_) => onSelectEspressoSubPreset!(p.id),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              Row(
                children: [
                  Expanded(
                    child: EditorParamStepper(
                      title: bp.coffeeLabel,
                      unit: 'g',
                      icon: CupertinoIcons.cube_box,
                      value: coffeeVal.clamp(bp.minCoffeeG, bp.maxCoffeeG),
                      min: bp.minCoffeeG,
                      max: bp.maxCoffeeG,
                      step: bp.coffeeStep,
                      onChanged: (val) {
                        coffeeController.text = val % 1 == 0
                            ? val.toInt().toString()
                            : val.toString();
                        onParamChanged();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: EditorParamStepper(
                      title: bp.tempLabel,
                      unit: '°C',
                      icon: CupertinoIcons.thermometer,
                      value: tempVal.clamp(bp.minTempC, bp.maxTempC),
                      min: bp.minTempC,
                      max: bp.maxTempC,
                      step: 1.0,
                      onChanged: (val) {
                        tempController.text = val.toInt().toString();
                        onParamChanged();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: EditorParamStepper(
                      title: bp.liquidLabel,
                      unit: bp.liquidUnit,
                      icon: bp.style == EditorBrewStyle.espresso
                          ? CupertinoIcons.bolt_fill
                          : CupertinoIcons.drop,
                      value: liquidVal.clamp(bp.minLiquid, bp.maxLiquid),
                      min: bp.minLiquid,
                      max: bp.maxLiquid,
                      step: bp.liquidStep,
                      onChanged: (val) {
                        waterController.text = val.toInt().toString();
                        onParamChanged();
                      },
                    ),
                  ),
                  if (isIcedMethod) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: EditorParamStepper(
                        title: 'Es Batu',
                        unit: 'g',
                        subtitle: 'di Server',
                        icon: CupertinoIcons.snow,
                        value: (double.tryParse(iceController.text.trim()) ??
                                90.0)
                            .clamp(10.0, 500.0),
                        min: 10.0,
                        max: 500.0,
                        step: 5.0,
                        onChanged: (val) {
                          iceController.text = val.toInt().toString();
                          onParamChanged();
                        },
                      ),
                    ),
                  ] else if (bp.style == EditorBrewStyle.coldBrew &&
                      onColdBrewHoursChanged != null) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: EditorParamStepper(
                        title: 'Durasi Rendam',
                        unit: 'Jam',
                        icon: CupertinoIcons.moon_stars_fill,
                        value: coldBrewHours.toDouble().clamp(6.0, 36.0),
                        min: 6.0,
                        max: 36.0,
                        step: 1.0,
                        onChanged: (val) =>
                            onColdBrewHoursChanged!(val.toInt()),
                      ),
                    ),
                  ],
                ],
              ),
              if (isIcedMethod)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          CupertinoIcons.snow,
                          size: 16,
                          color: Colors.blueAccent,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Mode Flash-Chill Aktif: Total cairan otomatis = Air Panas + Es Batu.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.blueAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // KOMPOSISI & BAHAN TAMBAHAN (Susu, Sirup, Es Batu, SKM, dll.)
              if (onAddIngredient != null) ...[
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Komposisi & Bahan Resep',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textDark,
                            ),
                          ),
                          Text(
                            'Susu, sirup, es batu, air dingin atau garnish',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      key: const Key('editor_add_ingredient_btn'),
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
                      onPressed: () => _openAddIngredientDialog(context),
                      icon: const Icon(Icons.add_rounded, size: 15),
                      label: const Text(
                        'Tambah Bahan',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Core synced base summary pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.bgCream.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.coffee_rounded,
                        size: 17,
                        color: AppTheme.primaryBrown,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${bp.coffeeLabel}: ${coffeeVal % 1 == 0 ? coffeeVal.toInt() : coffeeVal} g • ${bp.liquidLabel}: ${liquidVal.toInt()} ${bp.liquidUnit}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ),
                      const Text(
                        'Inti',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (extraIngredients.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...List.generate(extraIngredients.length, (i) {
                    final ing = extraIngredients[i];
                    final iconData =
                        RecipeIngredientDraft.iconForKey(ing.iconKey);
                    final color =
                        RecipeIngredientDraft.colorForKey(ing.iconKey);
                    return Container(
                      key: Key('editor_ingredient_row_$i'),
                      margin: const EdgeInsets.only(bottom: 7),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: color.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: Icon(iconData, size: 16, color: color),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ing.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                                Text(
                                  ing.formattedAmount,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (ing.amount > 0 && onStepIngredientAmount != null) ...[
                            InkWell(
                              key: Key('editor_ing_${i}_minus5'),
                              borderRadius: BorderRadius.circular(7),
                              onTap: () => onStepIngredientAmount!(i, -5),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(
                                    color: AppTheme.primaryBrown
                                        .withValues(alpha: 0.3),
                                  ),
                                ),
                                child: const Text(
                                  '-5',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primaryBrown,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            InkWell(
                              key: Key('editor_ing_${i}_plus5'),
                              borderRadius: BorderRadius.circular(7),
                              onTap: () => onStepIngredientAmount!(i, 5),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryBrown,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: const Text(
                                  '+5',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (onRemoveIngredient != null) ...[
                            const SizedBox(width: 4),
                            InkWell(
                              key: Key('editor_ing_${i}_remove'),
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => onRemoveIngredient!(i),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  CupertinoIcons.trash,
                                  size: 15,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AddIngredientDialog extends StatefulWidget {
  const _AddIngredientDialog();

  @override
  State<_AddIngredientDialog> createState() => _AddIngredientDialogState();
}

class _AddIngredientDialogState extends State<_AddIngredientDialog> {
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController(text: '100');
  String _unit = 'ml';
  String _iconKey = 'milk';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Bahan Resep'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pilih Cepat:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: RecipeIngredientDraft.quickAddPresets.map((p) {
                return ActionChip(
                  label: Text(
                    p.amount > 0 ? '${p.name} (${p.formattedAmount})' : p.name,
                    style: const TextStyle(fontSize: 10.5),
                  ),
                  onPressed: () {
                    Navigator.pop(
                      context,
                      p.copyWith(
                        id: 'ing_${DateTime.now().microsecondsSinceEpoch}',
                      ),
                    );
                  },
                );
              }).toList(),
            ),
            const Divider(height: 20),
            const Text(
              'Atau Ketik Bahan Custom:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Bahan (contoh: Oat Milk)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Takaran',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _unit,
                  items: const ['ml', 'g', 'sdm', 'Secukupnya']
                      .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _unit = v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: const [
                ('milk', 'Susu'),
                ('syrup', 'Sirup'),
                ('ice', 'Es'),
                ('chocolate', 'Cokelat'),
                ('citrus', 'Buah'),
                ('water', 'Air'),
              ].map((pair) {
                final selected = _iconKey == pair.$1;
                return ChoiceChip(
                  label: Text(pair.$2, style: const TextStyle(fontSize: 11)),
                  selected: selected,
                  onSelected: (_) => setState(() => _iconKey = pair.$1),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final cleanName = _nameCtrl.text.trim();
            if (cleanName.isEmpty) return;
            final amt =
                _unit == 'Secukupnya' ? 0 : (int.tryParse(_amountCtrl.text) ?? 50);
            Navigator.pop(
              context,
              RecipeIngredientDraft(
                id: 'ing_${DateTime.now().microsecondsSinceEpoch}',
                name: cleanName,
                amount: amt,
                unit: _unit,
                iconKey: _iconKey,
                role: 'Bahan Tambahan',
              ),
            );
          },
          child: const Text('Tambahkan'),
        ),
      ],
    );
  }
}
