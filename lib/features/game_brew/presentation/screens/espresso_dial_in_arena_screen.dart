import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../data/game_brew_progress_service.dart';

/// Arena Simulasi Interaktif: Espresso Dial-In & 9-Bar CFD Lab.
/// Menguji kombinasi grind size (µm), dose (g), WDT, tamping dinamometrik (target 15 kgf),
/// dan mengeksekusi simulasi ekstraksi 9-Bar secara live dengan perhitungan TDS %, EY %,
/// risiko channeling, serta penyimpanan bintang 1–3 ke [GameBrewProgressService].
class EspressoDialInArenaScreen extends StatefulWidget {
  const EspressoDialInArenaScreen({super.key});

  static const String levelCode = 'ARENA-ESPRESSO-9BAR';

  @override
  State<EspressoDialInArenaScreen> createState() =>
      _EspressoDialInArenaScreenState();
}

class _EspressoDialInArenaScreenState extends State<EspressoDialInArenaScreen> {
  double _grindMicrons = 250;
  double _doseGrams = 18.0;
  double _targetYieldGrams = 36.0;
  int _wdtPasses = 0;
  double _tampKgf = 0.0;
  bool _isTamping = false;
  Timer? _tampTimer;

  bool _isPulling = false;
  Timer? _shotTimer;
  double _elapsedSec = 0.0;
  double _pressureBar = 0.0;
  double _yieldGrams = 0.0;
  double _flowMlS = 0.0;
  double _channelingRisk = 0.0;
  final List<Offset> _pressureCurve = [];
  Map<String, dynamic>? _shotResult;

  @override
  void dispose() {
    _tampTimer?.cancel();
    _shotTimer?.cancel();
    super.dispose();
  }

  void _startTampHold() {
    if (_isPulling) return;
    _tampTimer?.cancel();
    setState(() {
      _isTamping = true;
      _tampKgf = 0.0;
    });
    _tampTimer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _tampKgf = (_tampKgf + 0.9).clamp(0.0, 22.0);
      });
    });
  }

  void _stopTampHold() {
    _tampTimer?.cancel();
    if (!mounted) return;
    setState(() => _isTamping = false);
  }

  void _resetShot() {
    _shotTimer?.cancel();
    setState(() {
      _isPulling = false;
      _elapsedSec = 0.0;
      _pressureBar = 0.0;
      _yieldGrams = 0.0;
      _flowMlS = 0.0;
      _pressureCurve.clear();
      _shotResult = null;
    });
  }

  void _pullShot() {
    _shotTimer?.cancel();
    final grindOffset = (_grindMicrons - 245).abs();
    final tampOffset = (_tampKgf - 15.0).abs();
    final wdtBonus = (_wdtPasses.clamp(0, 6)) / 6.0;
    final rawChannel = ((1.0 - wdtBonus) * 0.55) +
        (tampOffset / 25.0).clamp(0.0, 0.35) +
        (_grindMicrons > 290 ? 0.20 : 0.0);
    _channelingRisk = rawChannel.clamp(0.0, 1.0);

    // Hitung target durasi ekstraksi berbasis grind & dose (ideal 27–31s untuk 1:2)
    final resistanceFactor =
        ((290 - _grindMicrons) / 100.0).clamp(0.35, 1.85) * (_doseGrams / 18.0);
    final predictedDuration = (28.0 * resistanceFactor * (1.0 - _channelingRisk * 0.32))
        .clamp(12.0, 52.0);
    final targetFlowAvg = _targetYieldGrams / predictedDuration;

    setState(() {
      _isPulling = true;
      _elapsedSec = 0.0;
      _pressureBar = 1.5;
      _yieldGrams = 0.0;
      _flowMlS = 0.0;
      _pressureCurve.clear();
      _shotResult = null;
    });

    _shotTimer = Timer.periodic(const Duration(milliseconds: 60), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final nextT = _elapsedSec + 0.35; // dipercepat ~6x agar responsif dimainkan
      double pressure;
      double flow;
      if (nextT < 4.5) {
        // Pre-infusion ramp
        pressure = 2.0 + (nextT / 4.5) * 2.5;
        flow = 0.15;
      } else if (nextT < 8.0) {
        pressure = 4.5 + ((nextT - 4.5) / 3.5) * 4.5;
        flow = targetFlowAvg * 0.65;
      } else {
        final decay = ((nextT - 8.0) / 32.0).clamp(0.0, 1.4);
        final grindMod = (grindOffset > 65 && _grindMicrons < 200) ? 1.3 : 0.0;
        pressure = (9.0 + grindMod - decay * 1.15 - _channelingRisk * 1.8)
            .clamp(3.5, 11.2);
        flow = (targetFlowAvg * (1.0 + _channelingRisk * 0.35 * math.sin(nextT * 1.7)))
            .clamp(0.3, 4.5);
      }

      final nextYield = _yieldGrams + (flow * 0.35);
      _pressureCurve.add(Offset(nextT, pressure));

      if (nextYield >= _targetYieldGrams || nextT >= 55.0) {
        t.cancel();
        _finalizeShot(
          durationSec: nextT,
          yieldGrams: nextYield.clamp(0.0, _targetYieldGrams + 2),
        );
        return;
      }
      setState(() {
        _elapsedSec = nextT;
        _pressureBar = pressure;
        _flowMlS = flow;
        _yieldGrams = nextYield;
      });
    });
  }

  Future<void> _finalizeShot({
    required double durationSec,
    required double yieldGrams,
  }) async {
    final ratio = yieldGrams / math.max(1.0, _doseGrams);
    // Estimasi EY% & TDS% realistis untuk espresso 1:2 (ideal EY 18–22%, TDS 8–11%)
    final eyBase = 15.0 +
        (durationSec / 28.0) * 5.2 +
        (ratio - 1.5) * 2.1 -
        (_channelingRisk * 4.6);
    final eyPct = eyBase.clamp(11.0, 26.0);
    final tdsPct = ((eyPct * _doseGrams) / math.max(1.0, yieldGrams)).clamp(4.0, 16.0);

    final timeScore = (100 - (durationSec - 28.0).abs() * 3.8).clamp(0.0, 100.0);
    final eyScore = (100 - (eyPct - 20.0).abs() * 14.0).clamp(0.0, 100.0);
    final prepScore = ((1.0 - _channelingRisk) * 100.0).clamp(0.0, 100.0);
    final totalScore = (timeScore * 0.35 + eyScore * 0.40 + prepScore * 0.25)
        .clamp(0.0, 100.0);
    final stars = totalScore >= 86
        ? 3
        : (totalScore >= 70 ? 2 : (totalScore >= 50 ? 1 : 0));

    final diagnosis = _channelingRisk >= 0.45
        ? 'Terdeteksi channeling! Tambah putaran WDT (min. 4x) & jaga tamping ~15 kgf.'
        : (durationSec < 22
            ? 'Turbo/Under-extracted: giling lebih halus (turunkan µm).'
            : (durationSec > 36
                ? 'Over-restricted/Bitter: giling sedikit lebih kasar (naikkan µm).'
                : 'Golden Espresso Shot! Tekanan stabil, aliran sirup merata, & crema tebal.'));

    await GameBrewProgressService.recordRun(
      levelCode: EspressoDialInArenaScreen.levelCode,
      stars: stars,
      scorePct: totalScore,
      metrics: {
        'duration_sec': durationSec,
        'tds_pct': tdsPct,
        'ey_pct': eyPct,
        'channeling_pct': _channelingRisk * 100,
      },
    );

    if (!mounted) return;
    setState(() {
      _isPulling = false;
      _elapsedSec = durationSec;
      _yieldGrams = yieldGrams;
      _shotResult = {
        'score': totalScore,
        'stars': stars,
        'tds': tdsPct,
        'ey': eyPct,
        'ratio': ratio,
        'duration': durationSec,
        'diagnosis': diagnosis,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = _shotResult;
    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Espresso Dial-In & 9-Bar Lab',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Live 9-Bar Curve + Bottomless Stream Painter
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1F1610),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppTheme.accentGold.withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _EspressoShotPainter(
                      pressureCurve: _pressureCurve,
                      isPulling: _isPulling,
                      channelingRisk: _channelingRisk,
                      flowMlS: _flowMlS,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _metricPill('TEKANAN', '${_pressureBar.toStringAsFixed(1)} bar'),
                    _metricPill('WAKTU', '${_elapsedSec.toStringAsFixed(1)} s'),
                    _metricPill('YIELD', '${_yieldGrams.toStringAsFixed(1)} g'),
                    _metricPill('FLOW', '${_flowMlS.toStringAsFixed(1)} ml/s'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Dial-In Controls
          _card(
            title: '1. Kalibrasi Resep & Gilingan',
            child: Column(
              children: [
                _sliderRow(
                  label: 'Grind Size',
                  valueLabel: '${_grindMicrons.round()} µm',
                  value: _grindMicrons,
                  min: 180,
                  max: 340,
                  divisions: 32,
                  onChanged: _isPulling ? null : (v) => setState(() => _grindMicrons = v),
                ),
                _sliderRow(
                  label: 'Dose Kopi',
                  valueLabel: '${_doseGrams.toStringAsFixed(1)} g',
                  value: _doseGrams,
                  min: 16,
                  max: 20,
                  divisions: 8,
                  onChanged: _isPulling ? null : (v) => setState(() => _doseGrams = v),
                ),
                _sliderRow(
                  label: 'Target Yield',
                  valueLabel: '${_targetYieldGrams.round()} g (1:${(_targetYieldGrams / _doseGrams).toStringAsFixed(1)})',
                  value: _targetYieldGrams,
                  min: 28,
                  max: 50,
                  divisions: 22,
                  onChanged: _isPulling ? null : (v) => setState(() => _targetYieldGrams = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Puck Prep: WDT & Dynamometric Tamp
          _card(
            title: '2. Puck Prep (WDT & Tamping 15 kgf)',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isPulling
                            ? null
                            : () => setState(() => _wdtPasses = (_wdtPasses + 1).clamp(0, 8)),
                        icon: const Icon(Icons.scatter_plot_rounded, size: 17),
                        label: Text('Aduk WDT ($_wdtPasses/6x)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTapDown: (_) => _startTampHold(),
                        onTapUp: (_) => _stopTampHold(),
                        onTapCancel: _stopTampHold,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _isTamping
                                ? const Color(0xFFB45309)
                                : AppTheme.primaryBrown,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _isTamping
                                ? 'Tekan: ${_tampKgf.toStringAsFixed(1)} kgf'
                                : 'Tahan Tamp (${_tampKgf.toStringAsFixed(0)} kgf)',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Ideal: WDT ≥ 4 putaran & tekanan tamper 13–17 kgf rata.',
                  style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFB45309),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _isPulling ? null : _pullShot,
                  icon: const Icon(CupertinoIcons.play_fill, size: 18),
                  label: Text(
                    _isPulling ? 'Mengekstrak...' : 'Tarik Shot 9-Bar',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: _resetShot,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                ),
                child: const Text('Reset'),
              ),
            ],
          ),

          if (result != null) ...[
            const SizedBox(height: 16),
            _card(
              title: 'Evaluasi Ekstraksi & Bintang',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ...List.generate(
                        3,
                        (i) => Icon(
                          i < (result['stars'] as int)
                              ? CupertinoIcons.star_fill
                              : CupertinoIcons.star,
                          color: AppTheme.accentAmber,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Skor ${(result['score'] as double).toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'TDS: ${(result['tds'] as double).toStringAsFixed(2)}% • '
                    'EY: ${(result['ey'] as double).toStringAsFixed(1)}% • '
                    'Rasio 1:${(result['ratio'] as double).toStringAsFixed(2)} • '
                    'Waktu ${(result['duration'] as double).toStringAsFixed(1)}s',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryBrown,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    result['diagnosis'].toString(),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textDark,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _metricPill(String label, String val) => Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            val,
            style: const TextStyle(
              color: AppTheme.accentGold,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      );

  Widget _card({required String title, required Widget child}) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderWarm),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      );

  Widget _sliderRow({
    required String label,
    required String valueLabel,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double>? onChanged,
  }) =>
      Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              Text(valueLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.primaryBrown)),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            activeColor: const Color(0xFFB45309),
            onChanged: onChanged,
          ),
        ],
      );
}

class _EspressoShotPainter extends CustomPainter {
  final List<Offset> pressureCurve;
  final bool isPulling;
  final double channelingRisk;
  final double flowMlS;

  _EspressoShotPainter({
    required this.pressureCurve,
    required this.isPulling,
    required this.channelingRisk,
    required this.flowMlS,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final chartW = size.width * 0.72;
    final gridPaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(chartW, y), gridPaint);
    }

    // Target 9-bar band
    final y9 = size.height * (1 - 9.0 / 12.0);
    canvas.drawLine(
      Offset(0, y9),
      Offset(chartW, y9),
      Paint()
        ..color = const Color(0xFF10B981).withValues(alpha: 0.45)
        ..strokeWidth = 1.5,
    );

    if (pressureCurve.length > 1) {
      final path = Path();
      for (int i = 0; i < pressureCurve.length; i++) {
        final p = pressureCurve[i];
        final x = (p.dx / 45.0).clamp(0.0, 1.0) * chartW;
        final y = size.height * (1.0 - (p.dy / 12.0).clamp(0.0, 1.0));
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFD4AF37)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }

    // Mini bottomless portafilter stream on right side
    final cx = size.width * 0.87;
    final basketRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, 24), width: 46, height: 18),
      const Radius.circular(6),
    );
    canvas.drawRRect(basketRect, Paint()..color = const Color(0xFF9CA3AF));
    if (isPulling || flowMlS > 0.2) {
      final streamColor = channelingRisk > 0.45
          ? const Color(0xFFF59E0B)
          : const Color(0xFF92400E);
      final w = (2.5 + flowMlS * 1.4).clamp(2.0, 9.0);
      canvas.drawLine(
        Offset(cx, 33),
        Offset(cx, size.height - 20),
        Paint()
          ..color = streamColor
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, size.height - 16), width: 52, height: 22),
        const Radius.circular(8),
      ),
      Paint()..color = Colors.white24,
    );
  }

  @override
  bool shouldRepaint(covariant _EspressoShotPainter old) => true;
}
