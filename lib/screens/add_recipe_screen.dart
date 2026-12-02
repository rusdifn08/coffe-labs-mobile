import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/brew_visual_catalog.dart';
import '../features/brew_methods/models/brew_method_item.dart';
import '../features/recipe_editor/data/recipe_editor_templates.dart';
import '../features/recipe_editor/models/recipe_editor_controllers.dart';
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
import '../services/profile_service.dart';
import '../theme/app_theme.dart';

class AddRecipeScreen extends StatefulWidget {
  final Map<String, dynamic>? initialRecipe;

  const AddRecipeScreen({super.key, this.initialRecipe});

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

  bool get _isIcedMethod =>
      _selectedMethodId == 'japanese_drip' ||
      _selectedCategory == 'Japanese' ||
      _selectedCategory == 'Japanese Iced' ||
      _selectedCategory == 'Iced Pour Over' ||
      _c.method.text.toLowerCase().contains('es') ||
      _c.method.text.toLowerCase().contains('iced');

  @override
  void initState() {
    super.initState();
    _currentClicks = _selectedGrinder.getClicksForPreset(_selectedGrindPreset);

    if (widget.initialRecipe != null) {
      _populateFromInitial(widget.initialRecipe!);
    } else {
      _loadAuthorName();
      _c.coffee.text = '15';
      _c.water.text = '225';
      _c.ice.text = '0';
      _c.temp.text = '92';
      _c.method.text = _selectedMethodTitle;
      _syncBeanText();
      _syncGrindText();
      _syncTastingFromSelectedIds();
      _applyDefaultV60Steps();
    }

    _c.coffee.addListener(_onParamChanged);
    _c.water.addListener(_onParamChanged);
    _c.ice.addListener(_onParamChanged);
  }

  @override
  void dispose() {
    _c.dispose();
    for (final s in _steps) {
      s.dispose();
    }
    super.dispose();
  }

  void _syncBeanText() {
    _c.bean.text =
        '$_selectedBeanName ($_selectedVariety • $_selectedProcess • $_selectedRoast)';
  }

  void _syncGrindText() {
    final presetInfo = RecipeEditorTemplates.grindPresets.cast<Map<String, String>?>().firstWhere(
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
    _c.title.text = '${r['title'] ?? ''} (Kloning)';
    _c.author.text = r['author'] ?? 'Barista';
    _c.coffee.text = (r['coffeeWeightGrams'] ?? 15).toString();
    _c.water.text = (r['totalWaterWeightGrams'] ?? 225).toString();
    _c.ice.text = (r['iceWeightGrams'] ?? 0).toString();
    _c.temp.text = (r['waterTempCelsius'] ?? 92).toString();
    _c.grind.text = r['grindSize'] ?? 'Medium';
    _c.method.text = r['method'] ?? 'Hario V60';
    _selectedCategory = r['category'] ?? 'V60';

    final matchedMethod = _matchBrewMethodFromRaw(
      _c.method.text,
      _selectedCategory,
    );
    if (matchedMethod != null) {
      _selectedMethodId = matchedMethod.id;
      _selectedMethodTitle = matchedMethod.titleId;
    } else if (_c.method.text.trim().isNotEmpty) {
      _customDripperManual = true;
      _selectedMethodTitle = _c.method.text.trim();
    }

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

    _c.desc.text = r['description'] ?? '';

    final rawSteps = r['steps'];
    if (rawSteps is List && rawSteps.isNotEmpty) {
      for (final st in rawSteps) {
        if (st is Map) {
          final instr = st['instruction']?.toString() ?? '';
          final d = RecipeStepDraft(
            title: st['title']?.toString() ?? '',
            duration:
                (st['timeSeconds'] ?? st['durationSeconds'] ?? 30).toString(),
            water:
                (st['waterGrams'] ?? st['waterAddedGrams'] ?? 50).toString(),
            instruction: instr,
            isInstructionCustomized: instr.trim().isNotEmpty,
          );
          _attachStepListeners(d);
          _steps.add(d);
        }
      }
    }
    if (_steps.isEmpty) {
      _applyDefaultV60Steps();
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

  int _sumStepWater() => _steps.fold<int>(
        0,
        (sum, s) => sum + (int.tryParse(s.waterCtrl.text.trim()) ?? 0),
      );

  int _sumStepDuration() => _steps.fold<int>(
        0,
        (sum, s) => sum + (int.tryParse(s.durationCtrl.text.trim()) ?? 0),
      );

  void _resyncAllSmartStepInstructions({bool syncTotalWater = true}) {
    if (_isSyncingSteps) return;
    _isSyncingSteps = true;
    try {
      var runningWater = 0;
      for (var i = 0; i < _steps.length; i++) {
        final step = _steps[i];
        final stepWater =
            (int.tryParse(step.waterCtrl.text.trim()) ?? 0).clamp(0, 5000);
        runningWater += stepWater;
        step.syncSmartInstruction(
          cumulativeWaterMl: runningWater,
          stepIndex: i,
          isLastStep: i == _steps.length - 1,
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

  void _applyDefaultV60Steps() {
    for (final s in _steps) {
      s.dispose();
    }
    _steps.clear();
    for (final st in RecipeEditorTemplates.getTemplateSteps('v60_3pour')) {
      _attachStepListeners(st);
      _steps.add(st);
    }
    _resyncAllSmartStepInstructions(syncTotalWater: false);
  }

  void _addStep() {
    final idx = _steps.length;
    final newStep = RecipeStepDraft(
      title: 'Tuangan ${idx + 1}',
      duration: '35',
      water: '50',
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

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    await RecipeSubmissionService.submitRecipe(
      context: context,
      steps: _steps,
      selectedCategory: _selectedCategory,
      isIcedMethod: _isIcedMethod,
      controllers: _c,
    );
    if (mounted) {
      setState(() => _isSubmitting = false);
    }
  }

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final coffee = num.tryParse(_c.coffee.text.trim()) ?? 15;
    final water = int.tryParse(_c.water.text.trim()) ?? _sumStepWater();
    final ice = _isIcedMethod ? (int.tryParse(_c.ice.text.trim()) ?? 90) : 0;
    final totalLiquid = water + ice;
    final ratio =
        coffee > 0 ? (totalLiquid / coffee).toStringAsFixed(1) : '15.0';
    final totalTime = _sumStepDuration();

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        title: const Text('Buat Resep Brew Baru'),
        centerTitle: true,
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
            ),
            const SizedBox(height: 20),

            // SECTION 1: COMPACT 3D METHOD & DRIPPER PICKER (NO QUICK TEMPLATES, NO TEXT CHIPS)
            EditorDripperSection(
              customDripperManual: _customDripperManual,
              selectedMethodId: _selectedMethodId,
              selectedMethodTitle: _selectedMethodTitle,
              methodController: _c.method,
              onSelectMethod: (item) {
                setState(() {
                  _customDripperManual = false;
                  _selectedMethodId = item.id;
                  _selectedMethodTitle = item.titleId;
                  _selectedCategory = item.category;
                  _c.method.text = item.titleId;
                  if (item.id == 'japanese_drip' ||
                      item.category.toLowerCase().contains('iced')) {
                    _c.ice.text = '90';
                  } else {
                    _c.ice.text = '0';
                  }
                });
              },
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

            // SECTION 3: TECHNICAL PARAMETERS
            EditorTechParamsSection(
              coffeeController: _c.coffee,
              tempController: _c.temp,
              waterController: _c.water,
              iceController: _c.ice,
              isIcedMethod: _isIcedMethod,
              onParamChanged: () => setState(() {}),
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

            // SECTION 5: SMART BREWING STEPS (+5 / -5 ml & sec, 2-LINE DESC)
            EditorStepsSection(
              steps: _steps,
              autoSyncWater: _autoSyncWater,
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
                    : const Text(
                        'Simpan Resep Saya',
                        style: TextStyle(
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
