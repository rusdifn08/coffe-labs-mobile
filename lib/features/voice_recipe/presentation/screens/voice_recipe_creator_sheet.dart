import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../screens/brew_timer_screen.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/voice_recipe_models.dart';
import '../controllers/voice_recipe_controller.dart';
import '../widgets/voice_catalog_analysis_view.dart';
import '../widgets/voice_draft_preview_card.dart';
import '../widgets/voice_waveform_painter.dart';

Future<void> showVoiceRecipeCreatorSheet(
  BuildContext context, {
  VoiceCommandMode initialMode = VoiceCommandMode.createRecipe,
  ValueChanged<VoiceRecipeDraft>? onApplyDraftToEditor,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => VoiceRecipeCreatorSheet(
      initialMode: initialMode,
      onApplyDraftToEditor: onApplyDraftToEditor == null
          ? null
          : (draft) {
              Navigator.of(ctx).pop();
              onApplyDraftToEditor(draft);
            },
    ),
  );
}

class VoiceRecipeCreatorSheet extends ConsumerStatefulWidget {
  final VoiceCommandMode initialMode;
  final ValueChanged<VoiceRecipeDraft>? onApplyDraftToEditor;

  const VoiceRecipeCreatorSheet({
    super.key,
    this.initialMode = VoiceCommandMode.createRecipe,
    this.onApplyDraftToEditor,
  });

  @override
  ConsumerState<VoiceRecipeCreatorSheet> createState() =>
      _VoiceRecipeCreatorSheetState();
}

class _VoiceRecipeCreatorSheetState
    extends ConsumerState<VoiceRecipeCreatorSheet> {
  final TextEditingController _textCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(voiceRecipeControllerProvider.notifier)
          .initialize(initialMode: widget.initialMode),
    );
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  String _fmtClock(double sec) {
    final s = sec.floor().clamp(0, 60);
    return '00:${s.toString().padLeft(2, '0')} / 01:00';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(voiceRecipeControllerProvider);
    final ctrl = ref.read(voiceRecipeControllerProvider.notifier);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final examples = state.mode == VoiceCommandMode.createRecipe
        ? const [
            'V60 Gayo Wine 15g rasio 1:15 suhu 90C blooming 45g 40 detik',
            'Espresso Arabika 18g rasio 1:2 suhu 93C 28 detik',
            'Japanese Iced Kintamani 15g air panas 150ml es 90g',
          ]
        : const [
            'Cari resep yang dominan asam segar citrus',
            'Cari resep pakai kopi Gayo Wine manis',
            'Analisis resep Espresso body tebal coklat',
          ];

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: AppTheme.bgCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 10, 6),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Voice AI Resep & Analisis',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Sisa ${state.quota.remainingToday}/${state.quota.dailyLimit}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryBrown,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    CupertinoIcons.xmark_circle_fill,
                    color: AppTheme.textMuted,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _modeTab(
                    key: const Key('voice_mode_create_tab'),
                    label: '🎙️ Buat Resep',
                    active: state.mode == VoiceCommandMode.createRecipe,
                    onTap: () => ctrl.setMode(VoiceCommandMode.createRecipe),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _modeTab(
                    key: const Key('voice_mode_search_tab'),
                    label: '🔍 Cari & Analisis',
                    active: state.mode == VoiceCommandMode.searchAnalyze,
                    onTap: () => ctrl.setMode(VoiceCommandMode.searchAnalyze),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                // Recording & Command Box
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceWhite,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: state.isRecording
                          ? AppTheme.primaryBrown
                          : AppTheme.primaryBrown.withValues(alpha: 0.14),
                      width: state.isRecording ? 1.8 : 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      VoiceWaveformBar(
                        levels: ctrl.recorder.waveformLevels,
                        isRecording: state.isRecording,
                      ),
                      const SizedBox(height: 6),
                      ValueListenableBuilder<double>(
                        valueListenable: ctrl.recorder.elapsedSeconds,
                        builder: (context, sec, _) => Center(
                          child: Text(
                            state.isRecording
                                ? _fmtClock(sec)
                                : 'Tap rekam (jeda berpikir aman) atau ketik/dikte AI',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: state.isRecording
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: state.isRecording
                                  ? AppTheme.primaryBrown
                                  : AppTheme.textMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              key: const Key('voice_record_toggle_btn'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: state.isRecording
                                    ? const Color(0xFFB91C1C)
                                    : AppTheme.primaryBrown,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: state.isProcessing
                                  ? null
                                  : () {
                                      if (state.isRecording) {
                                        unawaited(
                                          ctrl.stopAndProcessRecording(),
                                        );
                                      } else {
                                        unawaited(ctrl.startRecording());
                                      }
                                    },
                              icon: Icon(
                                state.isRecording
                                    ? CupertinoIcons.stop_fill
                                    : CupertinoIcons.mic_fill,
                                size: 17,
                              ),
                              label: Text(
                                state.isRecording
                                    ? 'Selesai & Proses AI'
                                    : 'Mulai Rekam Suara',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          if (state.isRecording) ...[
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: () => unawaited(ctrl.cancelRecording()),
                              icon: const Icon(
                                CupertinoIcons.trash_fill,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const Key('voice_text_command_input'),
                              controller: _textCtrl,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (val) =>
                                  unawaited(ctrl.submitTextCommand(val)),
                              decoration: InputDecoration(
                                hintText: state.mode ==
                                        VoiceCommandMode.createRecipe
                                    ? 'Contoh: V60 Gayo Wine 15g 1:15...'
                                    : 'Contoh: Cari resep dominan asam...',
                                hintStyle: const TextStyle(fontSize: 12),
                                filled: true,
                                fillColor: AppTheme.bgCream,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            key: const Key('voice_text_submit_btn'),
                            style: IconButton.styleFrom(
                              backgroundColor: AppTheme.primaryBrown,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: state.isProcessing
                                ? null
                                : () => unawaited(
                                      ctrl.submitTextCommand(_textCtrl.text),
                                    ),
                            icon: const Icon(
                              CupertinoIcons.arrow_up_circle_fill,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: examples
                              .map(
                                (ex) => Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ActionChip(
                                    backgroundColor: AppTheme.bgCream,
                                    label: Text(
                                      ex,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                    onPressed: state.isProcessing
                                        ? null
                                        : () {
                                            _textCtrl.text = ex;
                                            unawaited(
                                              ctrl.submitTextCommand(ex),
                                            );
                                          },
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),

                if (state.isProcessing) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceWhite,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppTheme.primaryBrown,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            state.processingStageLabel.isEmpty
                                ? 'Memproses AI...'
                                : state.processingStageLabel,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryBrown,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (state.errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      state.errorMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFB91C1C),
                      ),
                    ),
                  ),
                ],

                if (state.successNotice != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF16A34A).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      state.successNotice!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF166534),
                      ),
                    ),
                  ),
                ],

                if (state.mode == VoiceCommandMode.createRecipe &&
                    state.draft != null) ...[
                  const SizedBox(height: 12),
                  VoiceDraftPreviewCard(
                    draft: state.draft!,
                    isSaving: state.isSaving,
                    onMinusDose: () => ctrl.adjustDose(-0.5),
                    onPlusDose: () => ctrl.adjustDose(0.5),
                    onMinusTemp: () => ctrl.adjustTemp(-1),
                    onPlusTemp: () => ctrl.adjustTemp(1),
                    onStepWater: ctrl.adjustStepWater,
                    onStepDuration: ctrl.adjustStepDuration,
                    onApplyToEditor: widget.onApplyDraftToEditor == null
                        ? null
                        : () => widget.onApplyDraftToEditor!(state.draft!),
                    onSaveRecipe: () => unawaited(ctrl.saveDraftToMyRecipes()),
                    onStartBrew: () {
                      final map = state.draft!.toLegacyRecipeMap();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BrewTimerScreen(recipeData: map),
                        ),
                      );
                    },
                  ),
                ],

                if (state.mode == VoiceCommandMode.searchAnalyze &&
                    state.catalogAnalysis != null) ...[
                  const SizedBox(height: 12),
                  VoiceCatalogAnalysisView(summary: state.catalogAnalysis!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeTab({
    required Key key,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: active ? AppTheme.primaryBrown : AppTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppTheme.primaryBrown.withValues(alpha: 0.2),
          ),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: active ? Colors.white : AppTheme.textDark,
            ),
          ),
        ),
      ),
    );
  }
}
