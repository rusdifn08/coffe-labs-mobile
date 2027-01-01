import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../data/game_brew_progress_service.dart';

/// Arena Simulasi Interaktif: Roasting Profile Master (Thermal & RoR Lab).
/// Kendalikan Gas % & Airflow % secara real-time untuk menjaga kurva BT/RoR menurun halus,
/// lewati Yellowing -> Maillard -> First Crack (~196°C), dan drop dengan DTR ideal (16–22%).
class RoastingProfileArenaScreen extends StatefulWidget {
  const RoastingProfileArenaScreen({super.key});

  static const String levelCode = 'ARENA-ROASTING-ROR';

  @override
  State<RoastingProfileArenaScreen> createState() =>
      _RoastingProfileArenaScreenState();
}

class _RoastingProfileArenaScreenState
    extends State<RoastingProfileArenaScreen> {
  Timer? _timer;
  bool _running = false;
  double _elapsedSec = 0.0;
  double _gasPct = 75.0;
  double _airflowPct = 40.0;
  double _beanTempC = 190.0; // charge temp
  double _envTempC = 205.0;
  double _rorCPerMin = 0.0;
  double? _firstCrackSec;
  bool _hasDropped = false;
  String _phaseLabel = 'Charge / Siap Sangrai';

  final List<Offset> _btCurve = [];
  final List<Offset> _rorCurve = [];
  Map<String, dynamic>? _auditResult;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startRoast() {
    _timer?.cancel();
    setState(() {
      _running = true;
      _hasDropped = false;
      _elapsedSec = 0.0;
      _beanTempC = 188.0;
      _envTempC = 205.0;
      _rorCPerMin = 0.0;
      _firstCrackSec = null;
      _phaseLabel = 'Drying Phase';
      _btCurve.clear();
      _rorCurve.clear();
      _auditResult = null;
    });

    _timer = Timer.periodic(const Duration(milliseconds: 120), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final dtSec = 4.0; // 1 tick = 4 detik waktu sangrai
      final nextT = _elapsedSec + dtSec;
      final dtMin = dtSec / 60.0;

      double nextBt = _beanTempC;
      double nextEt = _envTempC;
      double nextRor;

      if (nextT <= 72) {
        // Turning point drop
        final tpFactor = math.cos((nextT / 72.0) * math.pi * 0.5);
        nextBt = 188.0 - (1.0 - tpFactor) * 98.0;
        nextEt = 205.0 - (1.0 - tpFactor) * 45.0;
        nextRor = -8.0 * tpFactor;
      } else {
        final thermalPower = (_gasPct * 0.24) - (_airflowPct * 0.085);
        final massResist = ((nextBt - 90.0) / 140.0).clamp(0.0, 1.0) * 6.5;
        nextRor = (thermalPower - massResist).clamp(-2.0, 22.0);
        nextBt = (_beanTempC + nextRor * dtMin).clamp(80.0, 238.0);
        nextEt = (_envTempC + (nextRor * 1.12 - (_airflowPct - 45) * 0.06) * dtMin)
            .clamp(120.0, 265.0);
      }

      if (_firstCrackSec == null && nextBt >= 196.0) {
        _firstCrackSec = nextT;
      }

      String phase = 'Drying Phase';
      if (_firstCrackSec != null) {
        phase = 'Development (First Crack!)';
      } else if (nextBt >= 150.0) {
        phase = 'Maillard Reaction';
      } else if (nextT <= 72) {
        phase = 'Turning Point';
      }

      _btCurve.add(Offset(nextT, nextBt));
      _rorCurve.add(Offset(nextT, nextRor.clamp(0.0, 22.0)));

      if (nextBt >= 232.0 || nextT >= 780.0) {
        t.cancel();
        _finishDrop(forced: true, timeSec: nextT, bt: nextBt);
        return;
      }

      setState(() {
        _elapsedSec = nextT;
        _beanTempC = nextBt;
        _envTempC = nextEt;
        _rorCPerMin = nextRor;
        _phaseLabel = phase;
      });
    });
  }

  Future<void> _dropBeans() async {
    if (!_running || _hasDropped) return;
    _timer?.cancel();
    await _finishDrop(forced: false, timeSec: _elapsedSec, bt: _beanTempC);
  }

  Future<void> _finishDrop({
    required bool forced,
    required double timeSec,
    required double bt,
  }) async {
    final fc = _firstCrackSec;
    final dtrPct = (fc != null && timeSec > fc)
        ? ((timeSec - fc) / math.max(1.0, timeSec)) * 100.0
        : 0.0;

    // Deteksi flick/crash sederhana dari segmen akhir RoR
    bool rorCrash = false;
    bool rorFlick = false;
    if (_rorCurve.length >= 10) {
      final tail = _rorCurve.sublist(_rorCurve.length - 8);
      final minRor = tail.map((e) => e.dy).reduce(math.min);
      final maxRor = tail.map((e) => e.dy).reduce(math.max);
      if (minRor < 2.2) rorCrash = true;
      if (maxRor - tail.first.dy > 4.5) rorFlick = true;
    }

    final dtrScore = fc == null
        ? 15.0
        : (100.0 - (dtrPct - 18.5).abs() * 8.5).clamp(0.0, 100.0);
    final tempScore = (100.0 - (bt - 208.0).abs() * 5.0).clamp(0.0, 100.0);
    final stabilityScore = 100.0 - (rorCrash ? 28.0 : 0.0) - (rorFlick ? 22.0 : 0.0) - (forced ? 25.0 : 0.0);
    final total = (dtrScore * 0.45 + tempScore * 0.30 + stabilityScore * 0.25)
        .clamp(0.0, 100.0);
    final stars = total >= 84 ? 3 : (total >= 65 ? 2 : (total >= 45 ? 1 : 0));

    final roastLevel = bt < 196
        ? 'Underdeveloped (Belum First Crack)'
        : (bt < 204
            ? 'Light Filter Roast'
            : (bt < 214 ? 'Medium Omni Roast' : 'Medium-Dark / Dark'));
    final note = rorCrash
        ? 'Terdeteksi RoR Crash (risiko baked). Jaga gas jangan turun drastis jelang First Crack.'
        : (rorFlick
            ? 'Terdeteksi RoR Flick! Naikkan airflow sedikit saat memasuki development.'
            : (fc == null
                ? 'Drop terlalu cepat sebelum First Crack (~196°C).'
                : 'Profil termal bersih! DTR ${dtrPct.toStringAsFixed(1)}% dengan penurunan RoR stabil.'));

    await GameBrewProgressService.recordRun(
      levelCode: RoastingProfileArenaScreen.levelCode,
      stars: stars,
      scorePct: total,
      metrics: {
        'drop_temp_c': bt,
        'total_time_sec': timeSec,
        'dtr_pct': dtrPct,
      },
    );

    if (!mounted) return;
    setState(() {
      _running = false;
      _hasDropped = true;
      _auditResult = {
        'stars': stars,
        'score': total,
        'dtr': dtrPct,
        'bt': bt,
        'time': timeSec,
        'level': roastLevel,
        'note': note,
      };
    });
  }

  String _fmtTime(double sec) {
    final s = sec.round();
    final m = s ~/ 60;
    final rem = s % 60;
    return '${m.toString().padLeft(2, '0')}:${rem.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final audit = _auditResult;
    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Roasting Profile Master',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1A120D),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFC2410C).withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC2410C).withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _phaseLabel,
                        style: const TextStyle(
                          color: Color(0xFFFDBA74),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _fmtTime(_elapsedSec),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 165,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _RoastCurvePainter(
                      btCurve: _btCurve,
                      rorCurve: _rorCurve,
                      firstCrackSec: _firstCrackSec,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _hud('BT', '${_beanTempC.toStringAsFixed(1)}°C', const Color(0xFFF97316)),
                    _hud('ET', '${_envTempC.toStringAsFixed(1)}°C', const Color(0xFFFDE68A)),
                    _hud('RoR', '${_rorCPerMin.toStringAsFixed(1)}°/m', const Color(0xFF38BDF8)),
                    _hud(
                      'DTR',
                      _firstCrackSec == null
                          ? '--'
                          : '${(((_elapsedSec - _firstCrackSec!) / math.max(1.0, _elapsedSec)) * 100).clamp(0, 100).toStringAsFixed(1)}%',
                      const Color(0xFF34D399),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderWarm),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Gas Burner', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    Text('${_gasPct.round()}%', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFC2410C))),
                  ],
                ),
                Slider(
                  value: _gasPct,
                  min: 10,
                  max: 100,
                  divisions: 18,
                  activeColor: const Color(0xFFC2410C),
                  onChanged: (v) => setState(() => _gasPct = v),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Airflow Drum', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    Text('${_airflowPct.round()}%', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF0369A1))),
                  ],
                ),
                Slider(
                  value: _airflowPct,
                  min: 15,
                  max: 100,
                  divisions: 17,
                  activeColor: const Color(0xFF0369A1),
                  onChanged: (v) => setState(() => _airflowPct = v),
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
                    backgroundColor: const Color(0xFFC2410C),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _running ? null : _startRoast,
                  icon: const Icon(Icons.local_fire_department_rounded, size: 18),
                  label: Text(_running ? 'Menyangrai...' : 'Mulai Charge'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF047857),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _running ? _dropBeans : null,
                  icon: const Icon(Icons.download_done_rounded, size: 18),
                  label: const Text('DROP BIJI!'),
                ),
              ),
            ],
          ),
          if (audit != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.borderWarm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ...List.generate(
                        3,
                        (i) => Icon(
                          i < (audit['stars'] as int)
                              ? CupertinoIcons.star_fill
                              : CupertinoIcons.star,
                          color: AppTheme.accentAmber,
                          size: 23,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${(audit['score'] as double).toStringAsFixed(0)}% • ${audit['level']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Drop ${(audit['bt'] as double).toStringAsFixed(1)}°C • '
                    'Waktu ${_fmtTime(audit['time'] as double)} • '
                    'DTR ${(audit['dtr'] as double).toStringAsFixed(1)}%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryBrown,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    audit['note'].toString(),
                    style: const TextStyle(fontSize: 12.5, color: AppTheme.textDark),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _hud(String label, String val, Color color) => Column(
        children: [
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(val, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w900)),
        ],
      );
}

class _RoastCurvePainter extends CustomPainter {
  final List<Offset> btCurve;
  final List<Offset> rorCurve;
  final double? firstCrackSec;

  _RoastCurvePainter({
    required this.btCurve,
    required this.rorCurve,
    required this.firstCrackSec,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (firstCrackSec != null) {
      final fx = (firstCrackSec! / 720.0).clamp(0.0, 1.0) * size.width;
      canvas.drawLine(
        Offset(fx, 0),
        Offset(fx, size.height),
        Paint()
          ..color = const Color(0xFFFDE68A).withValues(alpha: 0.65)
          ..strokeWidth = 1.6,
      );
    }

    if (btCurve.length > 1) {
      final p = Path();
      for (int i = 0; i < btCurve.length; i++) {
        final x = (btCurve[i].dx / 720.0).clamp(0.0, 1.0) * size.width;
        final y = size.height * (1.0 - ((btCurve[i].dy - 70.0) / 170.0).clamp(0.0, 1.0));
        if (i == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      canvas.drawPath(
        p,
        Paint()
          ..color = const Color(0xFFF97316)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }

    if (rorCurve.length > 1) {
      final p = Path();
      for (int i = 0; i < rorCurve.length; i++) {
        final x = (rorCurve[i].dx / 720.0).clamp(0.0, 1.0) * size.width;
        final y = size.height * (1.0 - (rorCurve[i].dy / 24.0).clamp(0.0, 1.0));
        if (i == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      canvas.drawPath(
        p,
        Paint()
          ..color = const Color(0xFF38BDF8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RoastCurvePainter old) => true;
}
