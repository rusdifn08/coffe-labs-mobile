import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/utils/external_url_launcher.dart';
import '../../../../services/audio_service.dart';
import '../../../../services/language_service.dart';
import '../../../../services/smart_scale_service.dart';
import '../../../../theme/app_theme.dart';
import '../../../brew/timer/utils/brew_method_helper.dart';
import '../../../brew/timer/widgets/brew_scale_live_badge.dart';
import '../../../brew/timer/widgets/brew_spec_header_bar.dart';
import '../../../brew/timer/widgets/brew_step_tile.dart';
import '../../../brew/timer/widgets/brew_timer_controls.dart';
import '../../../brew/timer/widgets/brew_timer_side_controls.dart';
import '../../../brew/timer/widgets/circular_brew_timer.dart';
import '../../../brew/timer/widgets/segmented_timer_painter.dart';
import '../../../brew/tts/brewing_tts_service.dart';
import '../../data/live_brew_v2_api_service.dart';
import '../../domain/live_brew_mirror_models.dart';
import '../controllers/live_brew_mirror_controller.dart';
import '../services/live_brew_qr_card_exporter.dart';
import '../widgets/live_brew_reaction_overlay.dart';

/// Full-Screen Live Brewing Timer using the exact same unified design system as
/// World Recipes' `BrewTimerScreen` (`BrewSpecHeaderBar`, `CircularBrewTimer`,
/// `BrewTimerSideControls`, `BrewStepTile`, `BrewTimerControls`, and Landscape Cockpit),
/// synced 1:1 over `NtpSyncedTimerEngine` with LIVE pill, QR popup & Selesai & Sajikan.
class LiveBrewActiveTimerScreen extends ConsumerStatefulWidget {
  final LiveSessionMirrorSnapshot? overrideSession;

  const LiveBrewActiveTimerScreen({super.key, this.overrideSession});

  @override
  ConsumerState<LiveBrewActiveTimerScreen> createState() =>
      _LiveBrewActiveTimerScreenState();
}

class _LiveBrewActiveTimerScreenState
    extends ConsumerState<LiveBrewActiveTimerScreen> {
  final ScrollController _stepScrollController = ScrollController();
  final Set<int> _spokenSteps = {};
  bool _completionSpoken = false;
  int _lastSyncedStep = -1;
  int _extraDurationSec = 0;

  @override
  void dispose() {
    AudioService.stopBgm();
    BrewingTTSService.instance.stop();
    _stepScrollController.dispose();
    super.dispose();
  }

  static int _stepDuration(Map<String, dynamic> step) {
    final val = step['durationSeconds'] ?? step['timeSeconds'] ?? step['duration'] ?? 30;
    return (val as num).toInt();
  }

  static int _stepWater(Map<String, dynamic> step) {
    final val = step['waterAddedGrams'] ?? step['waterGrams'] ?? 0;
    return (val as num).toInt();
  }

  static String _formatTime(int seconds) {
    final clamped = math.max(0, seconds);
    final m = (clamped ~/ 60).toString().padLeft(2, '0');
    final s = (clamped % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  int _computeActiveStepIndex(LiveSessionMirrorSnapshot session, int elapsedMs) {
    final steps = session.recipeSteps;
    if (steps.isEmpty) return session.currentStepIndex;
    final elapsedSec = elapsedMs / 1000.0;
    if (elapsedSec <= 0.1) return session.currentStepIndex.clamp(0, steps.length - 1);
    var acc = 0;
    for (var i = 0; i < steps.length; i++) {
      acc += _stepDuration(steps[i]);
      if (elapsedSec < acc) return i;
    }
    return steps.length - 1;
  }

  int _cumulativeWaterUpTo(List<Map<String, dynamic>> steps, int stepIdx) {
    var sum = 0;
    for (var i = 0; i <= stepIdx && i < steps.length; i++) {
      sum += _stepWater(steps[i]);
    }
    return sum;
  }

  void _scrollToStep(int index) {
    if (!_stepScrollController.hasClients) return;
    final maxExtent = _stepScrollController.position.maxScrollExtent;
    final targetOffset = (index * 115.0).clamp(0.0, maxExtent);
    _stepScrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
    );
  }

  void _maybeAnnounceStep(
    LiveSessionMirrorSnapshot session,
    int stepIdx,
    bool isRunning,
  ) {
    if (!isRunning || _spokenSteps.contains(stepIdx)) return;
    final steps = session.recipeSteps;
    if (stepIdx < 0 || stepIdx >= steps.length) return;
    _spokenSteps.add(stepIdx);
    final st = steps[stepIdx];
    unawaited(
      BrewingTTSService.instance.speakInstruction(
        title: (st['title'] ?? st['name'] ?? 'Tahap ${stepIdx + 1}').toString(),
        instruction: (st['instruction'] ?? '').toString(),
        stepIndex: stepIdx,
        stepWaterGrams: _stepWater(st),
        cumulativeWaterGrams: _cumulativeWaterUpTo(steps, stepIdx),
        waterTempCelsius: session.currentTempC.round(),
        durationSeconds: _stepDuration(st),
      ),
    );
  }

  Map<String, dynamic> _buildUnifiedRecipeMap(LiveSessionMirrorSnapshot session) {
    final snap = session.recipeSnapshot;
    final beanName =
        (session.beanSnapshot['name'] ?? session.beanSnapshot['bean_name'] ?? '').toString().trim();
    final methodName = (session.selectedMethodName ?? '').trim();
    return <String, dynamic>{
      ...snap,
      'title': session.selectedRecipeTitle ?? snap['title'] ?? 'Manual Brew Live',
      'method': methodName.isNotEmpty
          ? methodName
          : (snap['method'] ?? 'V60'),
      'beanName': beanName.isNotEmpty
          ? beanName
          : (snap['beanName'] ?? 'Specialty Single Origin'),
      'coffeeWeightGrams': session.targetDoseG > 0
          ? session.targetDoseG
          : (snap['coffeeWeightGrams'] ?? 15),
      'totalWaterWeightGrams': session.targetWaterMl > 0
          ? session.targetWaterMl.round()
          : (snap['totalWaterWeightGrams'] ?? 225),
      'waterTempCelsius': session.currentTempC > 0
          ? session.currentTempC.round()
          : (snap['waterTempCelsius'] ?? 92),
    };
  }

  void _showQrModal(LiveSessionMirrorSnapshot session) {
    final liveUrl = LiveBrewV2ApiService.normalizePublicShareUrl(session.shareUrl);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderWarm,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              session.selectedRecipeTitle ?? 'QR Siaran Live Brew',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${session.activeViewersCount} menonton · ${session.cheersCount} apresiasi',
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.borderWarm),
              ),
              child: QrImageView(
                data: liveUrl,
                size: 168,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              liveUrl.replaceFirst('https://', ''),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.primaryBrown,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: liveUrl));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          behavior: SnackBarBehavior.floating,
                          content: Text('Tautan Live Brew disalin!'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Salin Link'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryBrown,
                      side: const BorderSide(color: AppTheme.borderWarm),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      LiveBrewQrCardExporter.shareQrCardWithCaption(
                        liveUrl: liveUrl,
                        title: session.selectedRecipeTitle ?? 'Coffee Labs Live Brew',
                        subtitle: session.selectedMethodName,
                        baristaName: session.brewerDisplayName,
                        specLine:
                            '${session.targetDoseG.toStringAsFixed(0)}g : ${session.targetWaterMl.toStringAsFixed(0)}ml · ${session.currentTempC.toStringAsFixed(0)}°C',
                      );
                    },
                    icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                    label: const Text('Kirim QR (WA)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBrown,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () => launchExternalUri(Uri.parse(liveUrl)),
                icon: const Icon(Icons.open_in_browser_rounded, size: 16),
                label: const Text('Buka Tampilan Pelanggan di Browser'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleServeComplete(
    BuildContext context,
    LiveBrewMirrorController ctrl,
    LiveSessionMirrorSnapshot session,
    String? seatLabel,
  ) async {
    await ctrl.completeAndServe(finalWeightG: session.targetWaterMl);
    AudioService.stopBgm();
    if (!_completionSpoken) {
      _completionSpoken = true;
      unawaited(BrewingTTSService.instance.speakCompletion());
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          seatLabel != null
              ? 'Seduhan selesai & siap disajikan ke $seatLabel!'
              : 'Seduhan selesai & status Siap Disajikan terkirim!',
        ),
      ),
    );
    if (widget.overrideSession == null && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = LanguageService.isEnglish;
    final state = ref.watch(liveBrewMirrorProvider);
    final ctrl = ref.read(liveBrewMirrorProvider.notifier);
    final session = widget.overrideSession ?? state.activeSession;

    if (session == null) {
      return Scaffold(
        backgroundColor: AppTheme.bgCream,
        appBar: AppBar(
          backgroundColor: AppTheme.bgCream,
          foregroundColor: AppTheme.textDark,
          title: const Text('Brewing Timer'),
        ),
        body: Center(
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBrown,
              foregroundColor: Colors.white,
            ),
            child: const Text('Kembali ke Studio Live Brew'),
          ),
        ),
      );
    }

    final isRunning = session.timerStatus == LiveTimerStatus.running;
    final isDone = session.timerStatus == LiveTimerStatus.finished ||
        session.phase == LiveBrewMirrorPhase.servingReadyPassport;
    final steps = session.recipeSteps;
    final unifiedRecipe = _buildUnifiedRecipeMap(session);
    final family = BrewMethodHelper.detectFamily(
      method: unifiedRecipe['method']?.toString(),
      category: unifiedRecipe['category']?.toString(),
      title: unifiedRecipe['title']?.toString(),
    );

    final computedStepsSec =
        steps.fold<int>(0, (sum, s) => sum + _stepDuration(s));
    final totalSeconds = math.max(
      1,
      (computedStepsSec > 0 ? computedStepsSec : session.targetDurationSeconds) +
          _extraDurationSec,
    );

    final seatMatches =
        state.seats.where((s) => s.id == session.seatId).toList();
    final seatLabel =
        seatMatches.isNotEmpty ? seatMatches.first.seatLabel : null;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop || widget.overrideSession != null) return;
        final shouldAutoEndIdle = session.timerStatus == LiveTimerStatus.idle &&
            session.timerAccumulatedMs == 0 &&
            ref.read(liveBrewMirrorProvider).activeSession?.sessionId ==
                session.sessionId;
        if (shouldAutoEndIdle) {
          unawaited(ctrl.stopBroadcast());
        }
      },
      child: Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        foregroundColor: AppTheme.textDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Kembali ke Setup',
          onPressed: () {
            if (widget.overrideSession == null &&
                session.timerStatus == LiveTimerStatus.idle &&
                session.timerAccumulatedMs == 0) {
              unawaited(ctrl.stopBroadcast());
            }
            Navigator.of(context).pop();
          },
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: isDone ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    isDone ? 'SIAP' : 'LIVE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                seatLabel != null
                    ? '$seatLabel • ${session.selectedRecipeTitle ?? 'Live Brew'}'
                    : (session.selectedRecipeTitle ?? 'Manual Brew Live'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 4),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  CupertinoIcons.eye_fill,
                  size: 12,
                  color: AppTheme.primaryBrown,
                ),
                const SizedBox(width: 3),
                Text(
                  '${session.activeViewersCount}',
                  style: const TextStyle(
                    color: AppTheme.textDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('live_brew_timer_stop_btn'),
            tooltip: 'Akhiri Live',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: const Icon(
              Icons.stop_circle_outlined,
              size: 20,
              color: Color(0xFFDC2626),
            ),
            onPressed: () async {
              AudioService.stopBgm();
              await ctrl.stopBroadcast();
              if (context.mounted && Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => _showQrModal(session),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppTheme.borderWarm),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.qr_code_2_rounded,
                        size: 15,
                        color: AppTheme.primaryBrown,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'QR',
                        style: TextStyle(
                          color: AppTheme.textDark,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          ValueListenableBuilder<int>(
            valueListenable: ctrl.timerEngine.elapsedMsNotifier,
            builder: (context, elapsedMs, _) {
              final elapsedSec = isDone
                  ? totalSeconds
                  : (elapsedMs ~/ 1000).clamp(0, totalSeconds);
              final activeIdx = _computeActiveStepIndex(session, elapsedMs);
              final activeTargetWater = steps.isNotEmpty
                  ? _cumulativeWaterUpTo(steps, activeIdx)
                  : session.targetWaterMl.round();
              final remaining = totalSeconds - elapsedSec;
              final isEndingSoon =
                  isRunning && remaining > 0 && remaining <= 10;

              if (isRunning && activeIdx != _lastSyncedStep) {
                _lastSyncedStep = activeIdx;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  _scrollToStep(activeIdx);
                  _maybeAnnounceStep(session, activeIdx, isRunning);
                  unawaited(
                    ctrl.advanceStepOrTelemetry(
                      stepIndex: activeIdx,
                      weightG: SmartScaleService.instance.isConnected
                          ? SmartScaleService.instance.currentWeight
                          : session.currentWeightG,
                      flowRateMlS: SmartScaleService.instance.isConnected
                          ? SmartScaleService.instance.flowRate
                          : session.currentFlowRateMlS,
                      tempC: session.currentTempC,
                      throttle: true,
                    ),
                  );
                });
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final isLandscape =
                      MediaQuery.of(context).orientation == Orientation.landscape ||
                          constraints.maxWidth >= 760;

                  final timerWidget = SizedBox(
                    width: double.infinity,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        RepaintBoundary(
                          child: CircularBrewTimer(
                            steps: steps,
                            totalSeconds: totalSeconds,
                            elapsedSeconds: elapsedSec,
                            isPreparing: false,
                            prepSeconds: 0,
                            activeTargetWater: activeTargetWater,
                            isEndingSoon: isEndingSoon,
                            onSkipCountdown: () {},
                            formatTime: _formatTime,
                            methodFamily: family,
                          ),
                        ),
                        Positioned(
                          right: 8,
                          child: BrewTimerSideControls(
                            isEn: isEn,
                            isBrewingRunning: isRunning,
                          ),
                        ),
                      ],
                    ),
                  );

                  final stepsListWidget = steps.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppTheme.borderWarm),
                              ),
                              child: const Text(
                                'Timer seduh live tersinkronisasi 1:1 dengan perangkat pelanggan.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _stepScrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          itemCount: steps.length,
                          itemBuilder: (_, index) {
                            var runningTime = 0;
                            var runningWater = 0;
                            for (var i = 0; i < index; i++) {
                              runningTime += _stepDuration(steps[i]);
                              runningWater += _stepWater(steps[i]);
                            }
                            final step = steps[index];
                            final stepWater = _stepWater(step);
                            final stepDur = _stepDuration(step);
                            final startSec = runningTime;
                            final endSec = runningTime + stepDur;
                            final cumulativeTarget = runningWater + stepWater;
                            final isStepActive = index == activeIdx &&
                                (isRunning || elapsedSec > 0) &&
                                !isDone;
                            final isStepDone =
                                isDone || (elapsedSec > 0 && index < activeIdx);

                            return BrewStepTile(
                              index: index,
                              step: step,
                              isActive: isStepActive,
                              isDone: isStepDone,
                              stepWater: stepWater,
                              stepDur: stepDur,
                              startSec: startSec,
                              endSec: endSec,
                              cumulativeTarget: cumulativeTarget,
                              stepColor: getColorForStep(index),
                              onTap: () => ctrl.advanceStepOrTelemetry(
                                stepIndex: index,
                                weightG: session.currentWeightG,
                                flowRateMlS: session.currentFlowRateMlS,
                                tempC: session.currentTempC,
                              ),
                              formatTime: _formatTime,
                              methodFamily: family,
                            );
                          },
                        );

                  final controlsDock = Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BrewTimerControls(
                        activeIndex: activeIdx,
                        stepsCount: steps.length,
                        isRunning: isRunning,
                        isPreparing: false,
                        onPrevStep: activeIdx > 0
                            ? () => ctrl.advanceStepOrTelemetry(
                                  stepIndex: activeIdx - 1,
                                  weightG: session.currentWeightG,
                                  flowRateMlS: session.currentFlowRateMlS,
                                  tempC: session.currentTempC,
                                )
                            : null,
                        onNextStep: steps.isNotEmpty && activeIdx < steps.length - 1
                            ? () => ctrl.advanceStepOrTelemetry(
                                  stepIndex: activeIdx + 1,
                                  weightG: session.currentWeightG,
                                  flowRateMlS: session.currentFlowRateMlS,
                                  tempC: session.currentTempC,
                                )
                            : null,
                        onReset: () {
                          _spokenSteps.clear();
                          _lastSyncedStep = -1;
                          setState(() => _extraDurationSec = 0);
                          AudioService.stopBgm();
                          ctrl.timerReset();
                        },
                        onToggle: () {
                          if (isRunning) {
                            AudioService.stopBgm();
                            ctrl.timerPause();
                          } else {
                            AudioService.startBgm();
                            ctrl.timerStartOrResume();
                          }
                        },
                        onAdd10Sec: () {
                          setState(() => _extraDurationSec += 10);
                        },
                      ),
                      Container(
                        color: AppTheme.surfaceWhite,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: SafeArea(
                          top: false,
                          child: SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: ElevatedButton.icon(
                              onPressed: () => _handleServeComplete(
                                context,
                                ctrl,
                                session,
                                seatLabel,
                              ),
                              icon: const Icon(
                                CupertinoIcons.checkmark_seal_fill,
                                size: 17,
                              ),
                              label: Text(
                                seatLabel != null
                                    ? 'Selesai & Sajikan ke $seatLabel'
                                    : 'Selesai & Sajikan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );

                  if (isLandscape) {
                    return Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            children: [
                              BrewSpecHeaderBar(recipe: unifiedRecipe),
                              Expanded(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  child: timerWidget,
                                ),
                              ),
                              controlsDock,
                            ],
                          ),
                        ),
                        const VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: AppTheme.dividerColor,
                        ),
                        Expanded(
                          flex: 5,
                          child: Column(
                            children: [
                              BrewScaleLiveBadge(
                                isEn: isEn,
                                targetWaterGrams: activeTargetWater,
                              ),
                              Expanded(child: stepsListWidget),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  return Column(
                    children: [
                      BrewSpecHeaderBar(recipe: unifiedRecipe),
                      const SizedBox(height: 6),
                      timerWidget,
                      const SizedBox(height: 6),
                      BrewScaleLiveBadge(
                        isEn: isEn,
                        targetWaterGrams: activeTargetWater,
                      ),
                      const SizedBox(height: 4),
                      Expanded(child: stepsListWidget),
                      controlsDock,
                    ],
                  );
                },
              );
            },
          ),
          const Positioned.fill(child: LiveBrewReactionOverlay()),
        ],
      ),
      ),
    );
  }
}
