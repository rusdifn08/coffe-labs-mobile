import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/utils/external_url_launcher.dart';
import '../../../../theme/app_theme.dart';
import '../../../brew/tts/brewing_tts_service.dart';
import '../../data/live_brew_v2_api_service.dart';
import '../../domain/live_brew_mirror_models.dart';
import '../../domain/services/ntp_synced_timer_engine.dart';
import '../controllers/live_brew_mirror_controller.dart';
import '../services/live_brew_qr_card_exporter.dart';
import '../widgets/live_brew_reaction_overlay.dart';

/// Full-Screen Live Brewing Timer loaded with the barista's selected recipe steps,
/// target water, 60-120 FPS timer ring, TTS step prompts, floating LIVE pill & QR popup.
class LiveBrewActiveTimerScreen extends ConsumerStatefulWidget {
  final LiveSessionMirrorSnapshot? overrideSession;

  const LiveBrewActiveTimerScreen({super.key, this.overrideSession});

  @override
  ConsumerState<LiveBrewActiveTimerScreen> createState() =>
      _LiveBrewActiveTimerScreenState();
}

class _LiveBrewActiveTimerScreenState
    extends ConsumerState<LiveBrewActiveTimerScreen> {
  final Set<int> _spokenSteps = {};
  bool _completionSpoken = false;
  int _lastSyncedStep = -1;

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
        stepWaterGrams: ((st['waterAddedGrams'] ?? st['waterGrams']) as num?)?.toInt(),
        cumulativeWaterGrams: (st['cumulativeWaterGrams'] as num?)?.toInt(),
        waterTempCelsius: session.currentTempC.round(),
        durationSeconds: ((st['durationSeconds'] ?? st['timeSeconds'] ?? st['duration'] ?? 30) as num).toInt(),
      ),
    );
  }

  int _computeActiveStepIndex(LiveSessionMirrorSnapshot session, int elapsedMs) {
    final steps = session.recipeSteps;
    if (steps.isEmpty) return session.currentStepIndex;
    final elapsedSec = elapsedMs / 1000.0;
    if (elapsedSec <= 0.1) return session.currentStepIndex;
    var acc = 0;
    for (var i = 0; i < steps.length; i++) {
      final dur = ((steps[i]['durationSeconds'] ??
                  steps[i]['timeSeconds'] ??
                  steps[i]['duration'] ??
                  30) as num)
          .toInt();
      acc += dur;
      if (elapsedSec < acc) return i;
    }
    return steps.length - 1;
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

  @override
  Widget build(BuildContext context) {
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
    final targetMs = math.max(1000, session.targetDurationSeconds * 1000);
    final seatMatches =
        state.seats.where((s) => s.id == session.seatId).toList();
    final seatLabel =
        seatMatches.isNotEmpty ? seatMatches.first.seatLabel : null;
    final beanName =
        (session.beanSnapshot['name'] ?? session.beanSnapshot['bean_name'] ?? 'Specialty Coffee')
            .toString();
    final roasteryName =
        (session.beanSnapshot['roastery'] ?? 'Coffee Labs Slow Bar').toString();
    final steps = session.recipeSteps;

    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        foregroundColor: AppTheme.textDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Kembali ke Setup',
          onPressed: () => Navigator.of(context).pop(),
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
                    ? '$seatLabel • 👁 ${session.activeViewersCount}'
                    : '👁 ${session.activeViewersCount} Menonton',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textDark,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        actions: [
          ValueListenableBuilder<bool>(
            valueListenable: BrewingTTSService.instance.isEnabledNotifier,
            builder: (_, enabled, _) => IconButton(
              tooltip: enabled ? 'Matikan Panduan Suara' : 'Aktifkan Suara Barista',
              onPressed: BrewingTTSService.instance.toggleEnabled,
              icon: Icon(
                enabled ? CupertinoIcons.speaker_2_fill : CupertinoIcons.speaker_slash_fill,
                size: 18,
                color: enabled ? AppTheme.primaryBrown : AppTheme.textMuted,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ActionChip(
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppTheme.borderWarm),
              avatar: const Icon(
                Icons.qr_code_2_rounded,
                size: 16,
                color: AppTheme.primaryBrown,
              ),
              label: const Text(
                'QR',
                style: TextStyle(
                  color: AppTheme.textDark,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              onPressed: () => _showQrModal(session),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Compact Spec Summary Bar
              Container(
                margin: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderWarm),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBrown.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        CupertinoIcons.drop_fill,
                        color: AppTheme.primaryBrown,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.selectedRecipeTitle ?? 'Manual Brew Live',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textDark,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '$beanName ($roasteryName) · ${session.targetDoseG.toStringAsFixed(0)}g:${session.targetWaterMl.toStringAsFixed(0)}ml · ${session.currentTempC.toStringAsFixed(0)}°C',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Isolated 60-120 FPS Circular Brew Timer + Active Pour Target
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    RepaintBoundary(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppTheme.borderWarm),
                        ),
                        child: ValueListenableBuilder<int>(
                          valueListenable: ctrl.timerEngine.elapsedMsNotifier,
                          builder: (_, elapsedMs, _) {
                            final activeIdx = _computeActiveStepIndex(session, elapsedMs);
                            if (isRunning && activeIdx != _lastSyncedStep) {
                              _lastSyncedStep = activeIdx;
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted) return;
                                _maybeAnnounceStep(session, activeIdx, isRunning);
                                unawaited(
                                  ctrl.advanceStepOrTelemetry(
                                    stepIndex: activeIdx,
                                    weightG: session.currentWeightG,
                                    flowRateMlS: session.currentFlowRateMlS,
                                    tempC: session.currentTempC,
                                    throttle: true,
                                  ),
                                );
                              });
                            }
                            final progress = (elapsedMs / targetMs).clamp(0.0, 1.0);
                            return Column(
                              children: [
                                SizedBox(
                                  width: 190,
                                  height: 190,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      CustomPaint(
                                        size: const Size(190, 190),
                                        painter: _TimerRingPainter(
                                          progress: progress,
                                          progressColor: isDone
                                              ? const Color(0xFF16A34A)
                                              : AppTheme.primaryBrown,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 20),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.baseline,
                                                textBaseline: TextBaseline.alphabetic,
                                                children: [
                                                  Text(
                                                    NtpSyncedTimerEngine.formatMmSs(
                                                      elapsedMs,
                                                    ),
                                                    style: const TextStyle(
                                                      color: AppTheme.textDark,
                                                      fontSize: 38,
                                                      fontWeight: FontWeight.w900,
                                                      fontFeatures: [
                                                        FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                  Text(
                                                    NtpSyncedTimerEngine.formatTenths(
                                                      elapsedMs,
                                                    ),
                                                    style: const TextStyle(
                                                      color: AppTheme.primaryBrown,
                                                      fontSize: 18,
                                                      fontWeight: FontWeight.w800,
                                                      fontFeatures: [
                                                        FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Target ${NtpSyncedTimerEngine.formatMmSs(targetMs)} · ${session.targetWaterMl.toStringAsFixed(0)} ml',
                                                style: const TextStyle(
                                                  color: AppTheme.textMuted,
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (steps.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  _ActiveStepHighlightBanner(
                                    stepIndex: activeIdx,
                                    step: steps[activeIdx],
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Tahapan Tuangan Resep',
                      style: TextStyle(
                        color: AppTheme.textDark,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (steps.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.borderWarm),
                        ),
                        child: const Text(
                          'Timer seduh live tersinkronisasi 1:1 dengan perangkat pelanggan.',
                          style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                        ),
                      )
                    else
                      ...steps.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final st = entry.value;
                        final stTitle = (st['title'] ?? st['name'] ?? 'Tahap ${idx + 1}').toString();
                        final dur = ((st['durationSeconds'] ?? st['timeSeconds'] ?? st['duration'] ?? 30) as num).toInt();
                        final water = ((st['waterAddedGrams'] ?? st['waterGrams'] ?? 0) as num).toInt();
                        final isCurrent = idx == session.currentStepIndex && !isDone;
                        final isStepDone = isDone || idx < session.currentStepIndex;

                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => ctrl.advanceStepOrTelemetry(
                            stepIndex: idx,
                            weightG: session.currentWeightG,
                            flowRateMlS: session.currentFlowRateMlS,
                            tempC: session.currentTempC,
                          ),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isCurrent
                                  ? const Color(0xFFFEF3C7)
                                  : (isStepDone ? const Color(0xFFF0FDF4) : Colors.white),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isCurrent
                                    ? const Color(0xFFF59E0B)
                                    : (isStepDone
                                        ? const Color(0xFFBBF7D0)
                                        : AppTheme.borderWarm),
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 13,
                                  backgroundColor: isStepDone
                                      ? const Color(0xFF16A34A)
                                      : (isCurrent
                                          ? AppTheme.primaryBrown
                                          : AppTheme.bgCream),
                                  child: isStepDone
                                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                                      : Text(
                                          '${idx + 1}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: isCurrent
                                                ? Colors.white
                                                : AppTheme.primaryBrown,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        stTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppTheme.textDark,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      if (water > 0)
                                        Text(
                                          '+${water}g air',
                                          style: const TextStyle(
                                            color: Color(0xFF2563EB),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${dur}d',
                                  style: const TextStyle(
                                    color: AppTheme.primaryBrown,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),

              // Bottom Control Dock
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppTheme.borderWarm)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: isRunning
                                  ? ctrl.timerPause
                                  : ctrl.timerStartOrResume,
                              icon: Icon(
                                isRunning
                                    ? CupertinoIcons.pause_fill
                                    : CupertinoIcons.play_fill,
                                size: 17,
                              ),
                              label: Text(
                                isRunning ? 'Jeda' : 'Mulai / Lanjut',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryBrown,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () {
                              _spokenSteps.clear();
                              _lastSyncedStep = -1;
                              ctrl.timerReset();
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.primaryBrown,
                              side: const BorderSide(color: AppTheme.borderWarm),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: const Icon(CupertinoIcons.refresh, size: 18),
                          ),
                          if (steps.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () {
                                final next = math.min(
                                  steps.length - 1,
                                  session.currentStepIndex + 1,
                                );
                                ctrl.advanceStepOrTelemetry(
                                  stepIndex: next,
                                  weightG: session.currentWeightG,
                                  flowRateMlS: session.currentFlowRateMlS,
                                  tempC: session.currentTempC,
                                );
                              },
                              icon: const Icon(Icons.skip_next_rounded, size: 17),
                              label: const Text(
                                'Tahap',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.primaryBrown,
                                side: const BorderSide(color: AppTheme.borderWarm),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await ctrl.completeAndServe(
                              finalWeightG: session.targetWaterMl,
                            );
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
                          },
                          icon: const Icon(CupertinoIcons.checkmark_seal_fill, size: 17),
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
                    ],
                  ),
                ),
              ),
            ],
          ),
          const Positioned.fill(child: LiveBrewReactionOverlay()),
        ],
      ),
    );
  }
}

class _ActiveStepHighlightBanner extends StatelessWidget {
  final int stepIndex;
  final Map<String, dynamic> step;

  const _ActiveStepHighlightBanner({
    required this.stepIndex,
    required this.step,
  });

  @override
  Widget build(BuildContext context) {
    final title = (step['title'] ?? step['name'] ?? 'Tahap ${stepIndex + 1}').toString();
    final water = ((step['waterAddedGrams'] ?? step['waterGrams'] ?? 0) as num).toInt();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.bgCream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderWarm),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.primaryBrown,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'Tahap ${stepIndex + 1}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (water > 0)
            Text(
              '+${water}ml',
              style: const TextStyle(
                color: Color(0xFF2563EB),
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
        ],
      ),
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  final double progress;
  final Color progressColor;

  const _TimerRingPainter({
    required this.progress,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 10;

    final track = Paint()
      ..color = AppTheme.borderWarm.withValues(alpha: 0.7)
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..color = progressColor
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _TimerRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.progressColor != progressColor;
}
