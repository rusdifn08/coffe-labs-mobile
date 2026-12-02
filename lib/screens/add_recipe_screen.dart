import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/brew_visual_catalog.dart';
import '../features/brew_methods/models/brew_method_item.dart';
import '../features/recipe_editor/data/method_brew_blueprint.dart';
import '../features/recipe_editor/data/recipe_editor_templates.dart';
import '../features/recipe_editor/models/recipe_editor_controllers.dart';
import '../features/recipe_editor/models/recipe_ingredient_draft.dart';
import '../features/recipe_editor/models/recipe_step_draft.dart';
import '../features/recipe_editor/services/recipe_submission_service.dart';
import '../features/recipe_editor/widgets/editor_bean_notes_section.dart';
import '../features/recipe_editor/widgets/editor_bean_selector_modal.dart';
import '../features/recipe_editor/widgets/editor_dripper_section.dart';
import '../features/recipe_editor/widgets/editor_grinder_picker_modal.dart';
import '../features/recipe_editor/widgets/editor_grinder_section.dart';
import '../features/recipe_editor/widgets/editor_live_summary_banner.dart';
import '../features/recipe_editor/widgets/editor_steps_section.dart';
import '../features/recipe_editor/widgets/editor_tasting_notes_modal.dart';
import '../features/recipe_editor/widgets/editor_tech_params_section.dart';
import '../features/voice_recipe/domain/voice_recipe_models.dart';
import '../features/voice_recipe/presentation/screens/voice_recipe_creator_sheet.dart';
import '../services/profile_service.dart';
import '../services/recipe_sanitizer.dart';
import '../theme/app_theme.dart';

class AddRecipeScreen extends StatefulWidget {
  final Map<String, dynamic>? initialRecipe;
  final bool isEditMode;

  const AddRecipeScreen({
    super.key,
    this.initialRecipe,
    this.isEditMode = false,
  });

  @override
  State<AddRecipeScreen> createState() => _AddRecipeScreenState();
}

class _AddRecipeScreenState extends State<AddRecipeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _c = RecipeEditorControllers();

  String _selectedCategory = 'V60';
  String _selectedMethodId = 'hario_v60';
  String _selectedMethodTitle = 'Hario V60';
  bool _customDripperManual = false;

  late MethodBrewBlueprint _blueprint;
  String _espressoSubPresetId = 'double_espresso';
  int _coldBrewHours = 16;
  final List<RecipeIngredientDraft> _extraIngredients = [];

  String _selectedGrindPreset = 'Medium';
  GrinderModel _selectedGrinder = BrewVisualCatalog.grinderModels.first;
  int _currentClicks = 23;
  bool _useSpecificGrinder = false;

  String _selectedBeanName = 'Aceh Gayo Wine';
  String _selectedVariety = 'Bourbon / Ateng';
  String _selectedRoast = 'Light-Medium';
  String _selectedProcess = 'Natural Anaerobic';
  bool _customBeanManual = false;

  final Set<String> _selectedNoteLabels = {
    'Jasmine',
    'Sweet Orange',
    'Dark Chocolate',
  };

  final List<RecipeStepDraft> _steps = [];
  bool _isSubmitting = false;
  bool _autoSyncWater = true;
  bool _isSyncingSteps = false;

  int? _editingRecipeId;
  String _cardThemeId = '';
  String _cardBadgeText = '';
  String _cardPattern = 'waves';
  String? _originalCreatedAt;

  bool get _isIcedMethod =>
      _selectedMethodId == 'japanese_drip' ||
      _blueprint.style == EditorBrewStyle.japaneseIced ||
      _selectedCategory.toLowerCase().contains('japanese') ||
      _selectedCategory.toLowerCase().contains('iced pour over');

  @override
  void initState() {
    super.initState();
    _blueprint = MethodBrewBlueprint.forMethodId(_selectedMethodId);
    _currentClicks = _selectedGrinder.getClicksForPreset(_selectedGrindPreset);

    if (widget.initialRecipe != null) {
      _populateFromInitial(widget.initialRecipe!);
    } else {
      _loadAuthorName();
      _c.coffee.text = _formatNum(_blueprint.defaultCoffeeG);
      _c.water.text = _formatNum(_blueprint.defaultLiquid);
      _c.ice.text = _formatNum(_blueprint.defaultIceG);
      _c.temp.text = _formatNum(_blueprint.defaultTempC);
      _c.method.text = _selectedMethodTitle;
      _autoSyncWater = _blueprint.autoSyncWaterFromSteps;
      _syncBeanText();
      _syncGrindText();
      _syncTastingFromSelectedIds();
      _replaceSteps(_blueprint.buildDefaultSteps());
    }

    _c.coffee.addListener(_onCoreParamChanged);
    _c.water.addListener(_onParamChanged);
    _c.ice.addListener(_onParamChanged);
    _c.temp.addListener(_onCoreParamChanged);
  }

  @override
  void dispose() {
    _c.dispose();
    for (final s in _steps) {
      s.dispose();
    }
    super.dispose();
  }

  String _formatNum(double val) =>
      val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(1);

  void _syncBeanText() {
    _c.bean.text =
        '$_selectedBeanName ($_selectedVariety • $_selectedProcess • $_selectedRoast)';
  }

  void _syncGrindText() {
    final presetInfo =
        RecipeEditorTemplates.grindPresets.cast<Map<String, String>?>().firstWhere(
              (g) => g?['label'] == _selectedGrindPreset,
              orElse: () => null,
            );
    final micronsHint = presetInfo?['microns'] ?? '';
    if (!_useSpecificGrinder) {
      _c.grind.text = micronsHint.isNotEmpty
          ? '$_selectedGrindPreset ($micronsHint)'
          : _selectedGrindPreset;
      return;
    }
    final unit = _selectedGrinder.isElectric ? 'Setting' : 'Klik';
    _c.grind.text =
        '$_selectedGrindPreset ($_currentClicks $unit ${_selectedGrinder.name} • ${_selectedGrinder.estimateMicrons(_currentClicks)})';
  }

  void _syncTastingFromSelectedIds() {
    _c.tasting.text = _selectedNoteLabels.join(', ');
  }

  BrewMethodItem? _matchBrewMethodFromRaw(String rawMethod, String rawCategory) {
    final needle = '${rawMethod.toLowerCase()} ${rawCategory.toLowerCase()}';
    for (final m in BrewMethodItem.allMethods) {
      if (needle.contains(m.title.toLowerCase()) ||
          needle.contains(m.titleId.toLowerCase()) ||
          needle.contains(m.filterKey.toLowerCase())) {
        return m;
      }
    }
    return null;
  }

  void _populateFromInitial(Map<String, dynamic> r) {
    final rawTitle = (r['title'] ?? '').toString().trim();
    if (widget.isEditMode) {
      final parsedId = RecipeSanitizer.toInt(r['id'], 0);
      _editingRecipeId = parsedId > 0 ? parsedId : null;
      _c.title.text = rawTitle;
      _cardThemeId = (r['cardThemeId'] ?? '').toString();
      _cardBadgeText = (r['cardBadgeText'] ?? '').toString();
      final pat = (r['cardPattern'] ?? '').toString().trim();
      _cardPattern = pat.isNotEmpty ? pat : 'waves';
      final created = (r['createdAt'] ?? '').toString().trim();
      _originalCreatedAt = created.isNotEmpty ? created : null;
    } else {
      _c.title.text = rawTitle.isEmpty ? '' : '$rawTitle (Kloning)';
    }
    _c.author.text = r['author'] ?? 'Barista';
    _c.coffee.text = (r['coffeeWeightGrams'] ?? 15).toString();
    _c.water.text = (r['totalWaterWeightGrams'] ?? 225).toString();
    _c.ice.text = (r['iceWeightGrams'] ?? 0).toString();
    _c.temp.text = (r['waterTempCelsius'] ?? 92).toString();
    _c.grind.text = r['grindSize'] ?? 'Medium';
    final rawGrindLower = _c.grind.text.toLowerCase();
    final sortedGrindLabels = RecipeEditorTemplates.grindPresets
        .map((g) => g['label'] ?? '')
        .where((l) => l.isNotEmpty)
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final label in sortedGrindLabels) {
      if (rawGrindLower.contains(label.toLowerCase())) {
        _selectedGrindPreset = label;
        break;
      }
    }
    _c.method.text = r['method'] ?? 'Hario V60';
    _selectedCategory = r['category'] ?? 'V60';

    final matchedMethod = _matchBrewMethodFromRaw(
      _c.method.text,
      _selectedCategory,
    );
    if (matchedMethod != null) {
      _selectedMethodId = matchedMethod.id;
      _selectedMethodTitle = matchedMethod.titleId;
      _blueprint = MethodBrewBlueprint.forMethodId(matchedMethod.id);
    } else if (_c.method.text.trim().isNotEmpty) {
      _customDripperManual = true;
      _selectedMethodTitle = _c.method.text.trim();
    }
    _autoSyncWater = _blueprint.autoSyncWaterFromSteps;

    final rawBean = (r['beanName'] ?? 'Arabika Single Origin').toString();
    _c.bean.text = rawBean;
    _selectedBeanName = rawBean.split('(').first.trim();

    final rawNotes = (r['tastingNotes'] ?? '').toString();
    _c.tasting.text = rawNotes;
    if (rawNotes.trim().isNotEmpty) {
      _selectedNoteLabels
        ..clear()
        ..addAll(
          rawNotes
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty),
        );
    }

    final rawIng = r['ingredients'];
    if (rawIng is List) {
      for (var i = 0; i < rawIng.length; i++) {
        final item = rawIng[i];
        if (item is Map) {
          final role = (item['role'] ?? '').toString().toLowerCase();
          final name = (item['name'] ?? '').toString().toLowerCase();
          final isCore = role.contains('inti') ||
              name.startsWith('biji kopi') ||
              name.startsWith('air seduh');
          if (!isCore) {
            _extraIngredients.add(
              RecipeIngredientDraft.fromRawMap(item, index: i),
            );
          }
        }
      }
    }

    _c.desc.text = r['description'] ?? '';

    final rawSteps = r['steps'];
    if (rawSteps is List && rawSteps.isNotEmpty) {
      for (final st in rawSteps) {
        if (st is Map) {
          final instr = st['instruction']?.toString() ?? '';
          final rawSec =
              (st['timeSeconds'] ?? st['durationSeconds'] ?? 30) as num;
          final isHourStep = _blueprint.style == EditorBrewStyle.coldBrew &&
              rawSec >= 3600;
          final durStr = isHourStep
              ? (rawSec / 3600).round().toString()
              : rawSec.toInt().toString();
          if (isHourStep) {
            _coldBrewHours = (rawSec / 3600).round().clamp(6, 36);
          }
          final d = RecipeStepDraft(
            title: st['title']?.toString() ?? '',
            duration: durStr,
            water:
                (st['waterGrams'] ?? st['waterAddedGrams'] ?? 50).toString(),
            instruction: instr,
            durationInHours: isHourStep,
            isInstructionCustomized: instr.trim().isNotEmpty,
          );
          _attachStepListeners(d);
          _steps.add(d);
        }
      }
    }
    if (_steps.isEmpty) {
      _replaceSteps(_blueprint.buildDefaultSteps());
    }
  }

  Future<void> _loadAuthorName() async {
    final name = await ProfileService.getUserName();
    if (mounted && name.isNotEmpty) {
      _c.author.text = name;
    }
  }

  void _onParamChanged() {
    if (mounted) setState(() {});
  }

  void _onCoreParamChanged() {
    if (_isSyncingSteps) return;
    _resyncAllSmartStepInstructions(syncTotalWater: false);
  }

  int _sumStepWater() => _steps.fold<int>(
        0,
        (sum, s) => sum + (int.tryParse(s.waterCtrl.text.trim()) ?? 0),
      );

  int _sumStepEffectiveSeconds() =>
      _steps.fold<int>(0, (sum, s) => sum + s.effectiveDurationSeconds);

  void _resyncAllSmartStepInstructions({bool syncTotalWater = true}) {
    if (_isSyncingSteps) return;
    _isSyncingSteps = true;
    try {
      final doseG = double.tryParse(_c.coffee.text.trim()) ??
          _blueprint.defaultCoffeeG;
      final tempC = double.tryParse(_c.temp.text.trim()) ??
          _blueprint.defaultTempC;
      final fallbackWater = int.tryParse(_c.water.text.trim()) ??
          _blueprint.defaultLiquid.round();

      var runningWater = 0;
      for (var i = 0; i < _steps.length; i++) {
        final step = _steps[i];
        final stepWater =
            (int.tryParse(step.waterCtrl.text.trim()) ?? 0).clamp(0, 5000);
        runningWater += stepWater;
        if (step.durationInHours) {
          final parsedH =
              (int.tryParse(step.durationCtrl.text.trim()) ?? _coldBrewHours)
                  .clamp(1, 72);
          _coldBrewHours = parsedH;
        }
        step.syncSmartInstruction(
          cumulativeWaterMl: runningWater > 0 ? runningWater : fallbackWater,
          stepIndex: i,
          isLastStep: i == _steps.length - 1,
          style: _blueprint.style,
          coffeeDoseG: doseG,
          waterTempC: tempC,
        );
      }
      if (syncTotalWater && _autoSyncWater && runningWater > 0) {
        final totalStr = runningWater.toString();
        if (_c.water.text != totalStr) {
          _c.water.text = totalStr;
        }
      }
    } finally {
      _isSyncingSteps = false;
    }
    if (mounted) setState(() {});
  }

  void _attachStepListeners(RecipeStepDraft draft) {
    void onWaterOrDurationUpdate() {
      if (_isSyncingSteps) return;
      _resyncAllSmartStepInstructions();
    }

    draft.waterCtrl.addListener(onWaterOrDurationUpdate);
    draft.durationCtrl.addListener(onWaterOrDurationUpdate);
    draft.titleCtrl.addListener(onWaterOrDurationUpdate);
  }

  void _replaceSteps(List<RecipeStepDraft> nextSteps) {
    _isSyncingSteps = true;
    try {
      for (final s in _steps) {
        s.dispose();
      }
      _steps.clear();
      for (final st in nextSteps) {
        _attachStepListeners(st);
        _steps.add(st);
      }
    } finally {
      _isSyncingSteps = false;
    }
    _resyncAllSmartStepInstructions(syncTotalWater: _autoSyncWater);
  }

  void _applyBrewMethodSelection(BrewMethodItem item) {
    final bp = MethodBrewBlueprint.forMethodId(
      item.id,
      espressoSubPresetId: _espressoSubPresetId,
    );

    _isSyncingSteps = true;
    setState(() {
      _customDripperManual = false;
      _selectedMethodId = item.id;
      _selectedMethodTitle = item.titleId;
      _selectedCategory = item.category;
      _blueprint = bp;
      _c.method.text = item.titleId;
      _c.coffee.text = _formatNum(bp.defaultCoffeeG);
      _c.water.text = _formatNum(bp.defaultLiquid);
      _c.ice.text = _formatNum(bp.defaultIceG);
      _c.temp.text = _formatNum(bp.defaultTempC);
      _coldBrewHours = bp.defaultColdBrewHours ?? 16;
      _autoSyncWater = bp.autoSyncWaterFromSteps;
      _selectedGrindPreset = bp.recommendedGrindPreset;
      _currentClicks = _selectedGrinder.getClicksForPreset(_selectedGrindPreset);
      _syncGrindText();
      _extraIngredients
        ..clear()
        ..addAll(bp.defaultExtraIngredients);
    });
    _isSyncingSteps = false;

    _replaceSteps(
      bp.buildDefaultSteps(
        coldBrewHours: _coldBrewHours,
        espressoSubPresetId: _espressoSubPresetId,
      ),
    );
  }

  void _applyEspressoSubPreset(String presetId) {
    final preset = MethodBrewBlueprint.findEspressoPreset(presetId);
    final bp = MethodBrewBlueprint.forMethodId(
      'espresso',
      espressoSubPresetId: preset.id,
    );

    _isSyncingSteps = true;
    setState(() {
      _espressoSubPresetId = preset.id;
      _blueprint = bp;
      _c.method.text = preset.id == 'double_espresso'
          ? 'Mesin Espresso'
          : 'Mesin Espresso (${preset.label})';
      _c.coffee.text = _formatNum(preset.doseG);
      _c.water.text = _formatNum(preset.yieldG);
      _extraIngredients
        ..clear()
        ..addAll(preset.extras);
    });
    _isSyncingSteps = false;

    _replaceSteps(bp.buildDefaultSteps(espressoSubPresetId: preset.id));
  }

  void _updateColdBrewHours(int hours) {
    final safeHours = hours.clamp(6, 36);
    setState(() => _coldBrewHours = safeHours);
    for (final s in _steps) {
      if (s.durationInHours) {
        s.durationCtrl.text = safeHours.toString();
      }
    }
    _resyncAllSmartStepInstructions(syncTotalWater: false);
  }

  void _addStep() {
    final idx = _steps.length;
    final defaultTitle = switch (_blueprint.style) {
      EditorBrewStyle.espresso => 'Langkah Barista ${idx + 1}',
      EditorBrewStyle.coldBrew => 'Tahap Cold Brew ${idx + 1}',
      EditorBrewStyle.syphon => 'Fase Syphon ${idx + 1}',
      EditorBrewStyle.mokaPot => 'Fase Moka Pot ${idx + 1}',
      EditorBrewStyle.turkish => 'Fase Cezve ${idx + 1}',
      _ => 'Tuangan ${idx + 1}',
    };
    final defaultPhase = switch (_blueprint.style) {
      EditorBrewStyle.espresso => 'assemble',
      EditorBrewStyle.coldBrew => 'filter',
      EditorBrewStyle.syphon ||
      EditorBrewStyle.frenchPress ||
      EditorBrewStyle.aeropress ||
      EditorBrewStyle.clever =>
        'immersion_steep',
      _ => 'pour',
    };
    final defaultWater = _blueprint.autoSyncWaterFromSteps ? '50' : '0';

    final newStep = RecipeStepDraft(
      title: defaultTitle,
      duration: '30',
      water: defaultWater,
      phaseType: defaultPhase,
    );
    _attachStepListeners(newStep);
    _steps.add(newStep);
    _resyncAllSmartStepInstructions();
  }

  void _removeStep(int index) {
    if (_steps.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimal harus ada 1 step!')),
      );
      return;
    }
    _steps[index].dispose();
    _steps.removeAt(index);
    _resyncAllSmartStepInstructions();
  }

  void _markStepInstructionManual(int index) {
    if (index < 0 || index >= _steps.length) return;
    setState(() {
      _steps[index].isInstructionCustomized = true;
    });
  }

  void _resetStepInstructionToSmart(int index) {
    if (index < 0 || index >= _steps.length) return;
    _steps[index].isInstructionCustomized = false;
    _resyncAllSmartStepInstructions(syncTotalWater: false);
  }

  void _showBeanSelectionModal() {
    EditorBeanSelectorModal.show(
      context: context,
      initialBeanName: _selectedBeanName,
      initialVariety: _selectedVariety,
      initialRoast: _selectedRoast,
      initialProcess: _selectedProcess,
      onSelected: (name, variety, roast, process) {
        setState(() {
          _customBeanManual = false;
          _selectedBeanName = name;
          _selectedVariety = variety;
          _selectedRoast = roast;
          _selectedProcess = process;
          _syncBeanText();
        });
      },
    );
  }

  void _showTastingNotesModal() {
    EditorTastingNotesModal.show(
      context: context,
      initialSelectedNotes: _selectedNoteLabels,
      onApplied: (newNotes) {
        setState(() {
          _selectedNoteLabels.clear();
          _selectedNoteLabels.addAll(newNotes);
          _syncTastingFromSelectedIds();
        });
      },
    );
  }

  void _showGrinderPickerModal() {
    EditorGrinderPickerModal.show(
      context: context,
      selectedGrinder: _selectedGrinder,
      onSelected: (g) {
        setState(() {
          _selectedGrinder = g;
          _currentClicks = g.getClicksForPreset(_selectedGrindPreset);
          _syncGrindText();
        });
      },
    );
  }

  @visibleForTesting
  void applyVoiceDraftForTest(VoiceRecipeDraft draft) =>
      _applyVoiceRecipeDraft(draft);

  void _applyVoiceRecipeDraft(VoiceRecipeDraft draft) {
    final matched = _matchBrewMethodFromRaw(
      draft.methodDisplayName,
      draft.methodId,
    );
    if (matched != null) {
      _applyBrewMethodSelection(matched);
    }
    _isSyncingSteps = true;
    setState(() {
      _c.title.text = draft.title;
      _c.coffee.text = _formatNum(draft.coffeeDoseG);
      _c.water.text = draft.waterTotalMl.round().toString();
      _c.ice.text = draft.iceGrams.round().toString();
      _c.temp.text = draft.primaryTempC.toString();
      _c.desc.text = draft.notes;
      _selectedBeanName = draft.beanName;
      _selectedProcess = draft.beanProcess;
      if (draft.tastingNotes.isNotEmpty) {
        _selectedNoteLabels
          ..clear()
          ..addAll(draft.tastingNotes.take(5));
        _syncTastingFromSelectedIds();
      }
      _selectedGrindPreset = draft.grindLabel;
      _currentClicks =
          _selectedGrinder.getClicksForPreset(_selectedGrindPreset);
      _syncBeanText();
      _syncGrindText();
    });
    _isSyncingSteps = false;

    if (draft.pourSteps.isNotEmpty) {
      final mapped = draft.pourSteps
          .map(
            (st) => RecipeStepDraft(
              title: st.title,
              duration: st.durationSec.toString(),
              water: st.pourMl.round().toString(),
              instruction: st.instructionId,
              isInstructionCustomized: st.instructionId.trim().isNotEmpty,
            ),
          )
          .toList();
      _replaceSteps(mapped);
    }
  }

  void _openVoiceCreator() {
    unawaited(
      showVoiceRecipeCreatorSheet(
        context,
        initialMode: VoiceCommandMode.createRecipe,
        onApplyDraftToEditor: _applyVoiceRecipeDraft,
      ),
    );
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    await RecipeSubmissionService.submitRecipe(
      context: context,
      steps: _steps,
      selectedCategory: _selectedCategory,
      isIcedMethod: _isIcedMethod,
      controllers: _c,
      blueprint: _blueprint,
      extraIngredients: _extraIngredients,
      editingRecipeId: widget.isEditMode ? _editingRecipeId : null,
      cardThemeId: _cardThemeId,
      cardBadgeText: _cardBadgeText,
      cardPattern: _cardPattern,
      originalCreatedAt: _originalCreatedAt,
    );
    if (mounted) {
      setState(() => _isSubmitting = false);
    }
  }

  String _formatTime(int totalSeconds) {
    if (totalSeconds >= 3600) {
      final hours = totalSeconds ~/ 3600;
      final remMin = (totalSeconds % 3600) ~/ 60;
      return remMin > 0 ? '${hours}j ${remMin}m' : '$hours Jam';
    }
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final coffee = num.tryParse(_c.coffee.text.trim()) ?? _blueprint.defaultCoffeeG;
    final water = int.tryParse(_c.water.text.trim()) ?? _sumStepWater();
    final ice = _isIcedMethod ? (int.tryParse(_c.ice.text.trim()) ?? 90) : 0;
    final totalLiquid = water + ice;
    final ratio =
        coffee > 0 ? (totalLiquid / coffee).toStringAsFixed(1) : '15.0';
    final totalTime = _sumStepEffectiveSeconds();

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Update Resep' : 'Buat Resep Brew Baru'),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton.icon(
              key: const Key('editor_voice_ai_appbar_btn'),
              style: TextButton.styleFrom(
                backgroundColor: AppTheme.primaryBrown.withValues(alpha: 0.12),
                foregroundColor: AppTheme.primaryBrown,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _openVoiceCreator,
              icon: const Icon(CupertinoIcons.mic_fill, size: 15),
              label: const Text(
                'Voice',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            // LIVE SUMMARY BANNER
            EditorLiveSummaryBanner(
              selectedCategory: _selectedCategory,
              coffee: coffee,
              water: water,
              ice: ice,
              isIcedMethod: _isIcedMethod,
              ratio: ratio,
              totalTimeFormatted: _formatTime(totalTime),
              brewStyle: _blueprint.style,
              liquidLabelOverride: _blueprint.liquidLabel,
              liquidUnitOverride: _blueprint.liquidUnit,
            ),
            const SizedBox(height: 12),
            InkWell(
              key: const Key('editor_voice_ai_banner_btn'),
              onTap: _openVoiceCreator,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.accentAmber.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.accentAmber.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        CupertinoIcons.mic_fill,
                        color: AppTheme.primaryBrown,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Buat Resep Otomatis dengan Suara AI',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDark,
                            ),
                          ),
                          Text(
                            'Ucapkan metode, biji, dosis & langkah — form terisi otomatis',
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
                    const Icon(
                      CupertinoIcons.chevron_right,
                      size: 16,
                      color: AppTheme.primaryBrown,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // SECTION 1: COMPACT 3D METHOD & DRIPPER PICKER
            EditorDripperSection(
              customDripperManual: _customDripperManual,
              selectedMethodId: _selectedMethodId,
              selectedMethodTitle: _selectedMethodTitle,
              methodController: _c.method,
              onSelectMethod: _applyBrewMethodSelection,
              onSelectManual: () => setState(() => _customDripperManual = true),
            ),
            const SizedBox(height: 22),

            // SECTION 2: BEAN VISUAL CARD & ICON-ONLY TASTING NOTES
            EditorBeanNotesSection(
              titleController: _c.title,
              authorController: _c.author,
              beanController: _c.bean,
              tastingController: _c.tasting,
              customBeanManual: _customBeanManual,
              selectedBeanName: _selectedBeanName,
              selectedVariety: _selectedVariety,
              selectedProcess: _selectedProcess,
              selectedRoast: _selectedRoast,
              selectedNoteLabels: _selectedNoteLabels,
              onShowBeanModal: _showBeanSelectionModal,
              onShowNotesModal: _showTastingNotesModal,
              onToggleCustomBeanManual: () =>
                  setState(() => _customBeanManual = !_customBeanManual),
              onToggleNote: (label) {
                setState(() {
                  if (_selectedNoteLabels.contains(label)) {
                    _selectedNoteLabels.remove(label);
                  } else {
                    _selectedNoteLabels.add(label);
                  }
                  _syncTastingFromSelectedIds();
                });
              },
            ),
            const SizedBox(height: 22),

            // SECTION 3: METHOD-ADAPTIVE PARAMETERS & EXTRA INGREDIENTS
            EditorTechParamsSection(
              coffeeController: _c.coffee,
              tempController: _c.temp,
              waterController: _c.water,
              iceController: _c.ice,
              isIcedMethod: _isIcedMethod,
              onParamChanged: () => setState(() {}),
              blueprint: _blueprint,
              selectedEspressoSubPresetId: _espressoSubPresetId,
              onSelectEspressoSubPreset: _applyEspressoSubPreset,
              coldBrewHours: _coldBrewHours,
              onColdBrewHoursChanged: _updateColdBrewHours,
              extraIngredients: _extraIngredients,
              onAddIngredient: (ing) {
                setState(() => _extraIngredients.add(ing));
              },
              onRemoveIngredient: (idx) {
                setState(() => _extraIngredients.removeAt(idx));
              },
              onStepIngredientAmount: (idx, delta) {
                setState(() {
                  final cur = _extraIngredients[idx];
                  final nextAmt = (cur.amount + delta).clamp(5, 2000);
                  _extraIngredients[idx] = cur.copyWith(amount: nextAmt);
                });
              },
            ),
            const SizedBox(height: 22),

            // SECTION 4: GRIND SIZE COFFEE CARDS + OPTIONAL COLLAPSIBLE GRINDER
            EditorGrinderSection(
              selectedGrinder: _selectedGrinder,
              selectedGrindPreset: _selectedGrindPreset,
              currentClicks: _currentClicks,
              grindPresets: RecipeEditorTemplates.grindPresets,
              descController: _c.desc,
              initiallyExpanded: _useSpecificGrinder,
              onGrinderExpandedChanged: (expanded) {
                setState(() {
                  _useSpecificGrinder = expanded;
                  _syncGrindText();
                });
              },
              onOpenGrinderPicker: _showGrinderPickerModal,
              onPresetSelected: (label) {
                setState(() {
                  _selectedGrindPreset = label;
                  _currentClicks = _selectedGrinder.getClicksForPreset(label);
                  _syncGrindText();
                });
              },
              onClicksChanged: (clicks) {
                setState(() {
                  _currentClicks = clicks;
                  _syncGrindText();
                });
              },
            ),
            const SizedBox(height: 22),

            // SECTION 5: SMART METHOD-ADAPTIVE STEPS (+/-5 ml & sec or +/-1 Jam)
            EditorStepsSection(
              steps: _steps,
              autoSyncWater: _autoSyncWater,
              blueprint: _blueprint,
              onAddStep: _addStep,
              onRemoveStep: _removeStep,
              onAutoSyncChanged: (v) {
                setState(() {
                  _autoSyncWater = v ?? true;
                  if (_autoSyncWater) {
                    final sum = _sumStepWater();
                    if (sum > 0) _c.water.text = sum.toString();
                  }
                });
              },
              onStepsDataChanged: () => _resyncAllSmartStepInstructions(),
              onStepInstructionManualEdit: _markStepInstructionManual,
              onStepResetSmartInstruction: _resetStepInstructionToSmart,
            ),

            const SizedBox(height: 20),
            SizedBox(
              height: 56,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBrown,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _isSubmitting ? null : _submit,
                icon: _isSubmitting
                    ? const SizedBox.shrink()
                    : const Icon(
                        CupertinoIcons.checkmark_seal_fill,
                        color: Colors.white,
                      ),
                label: _isSubmitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        widget.isEditMode ? 'Simpan Perubahan Resep' : 'Simpan Resep Saya',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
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
