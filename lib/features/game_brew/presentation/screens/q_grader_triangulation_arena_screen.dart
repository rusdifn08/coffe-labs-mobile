import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../data/game_brew_progress_service.dart';

class _TriangulationRound {
  final int roundNumber;
  final String title;
  final String defectOrOriginHint;
  final Map<String, double> baseNotes;
  final Map<String, double> oddNotes;
  final String oddDifferenceLabel;
  final int oddCupIndex;

  const _TriangulationRound({
    required this.roundNumber,
    required this.title,
    required this.defectOrOriginHint,
    required this.baseNotes,
    required this.oddNotes,
    required this.oddDifferenceLabel,
    required this.oddCupIndex,
  });
}

/// Arena Simulasi Interaktif: Q-Grader Blind Triangulation (5 Ronde SCA).
/// Inspeksi 3 mangkuk cupping secara buta (aroma, acidity, sweetness, body, aftertaste),
/// lalu tentukan mangkuk mana yang berbeda dari dua mangkuk lainnya.
class QGraderTriangulationArenaScreen extends StatefulWidget {
  const QGraderTriangulationArenaScreen({super.key});

  static const String levelCode = 'ARENA-QGRADER-TRIANGULATION';

  @override
  State<QGraderTriangulationArenaScreen> createState() =>
      _QGraderTriangulationArenaScreenState();
}

class _QGraderTriangulationArenaScreenState
    extends State<QGraderTriangulationArenaScreen> {
  late List<_TriangulationRound> _rounds;
  int _roundIdx = 0;
  int _correctCount = 0;
  int? _inspectedCup;
  int? _selectedCup;
  bool _answered = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _initRounds();
  }

  void _initRounds() {
    final rng = math.Random();
    _rounds = [
      _TriangulationRound(
        roundNumber: 1,
        title: 'Washed Ethiopia vs Honey Costa Rica',
        defectOrOriginHint: 'Periksa intensitas Floral/Acidity vs Sweetness.',
        baseNotes: const {'Aroma': 8.5, 'Acidity': 8.75, 'Sweetness': 8.0, 'Body': 7.5, 'Aftertaste': 8.25},
        oddNotes: const {'Aroma': 8.0, 'Acidity': 7.75, 'Sweetness': 8.75, 'Body': 8.25, 'Aftertaste': 8.0},
        oddDifferenceLabel: 'Sweetness lebih tinggi & Body lebih bulat (Honey).',
        oddCupIndex: rng.nextInt(3),
      ),
      _TriangulationRound(
        roundNumber: 2,
        title: 'Deteksi Underdeveloped / Baked Roast',
        defectOrOriginHint: 'Cari mangkuk yang flat/papery dengan sweetness drop.',
        baseNotes: const {'Aroma': 8.25, 'Acidity': 8.0, 'Sweetness': 8.5, 'Body': 8.0, 'Aftertaste': 8.25},
        oddNotes: const {'Aroma': 6.75, 'Acidity': 7.0, 'Sweetness': 6.5, 'Body': 7.25, 'Aftertaste': 6.25},
        oddDifferenceLabel: 'Defect Baked: manis turun drastis & aftertaste kering.',
        oddCupIndex: rng.nextInt(3),
      ),
      _TriangulationRound(
        roundNumber: 3,
        title: 'Anaerobic Natural vs Full Washed',
        defectOrOriginHint: 'Perhatikan lonjakan Aroma tropis & Body sirupi.',
        baseNotes: const {'Aroma': 8.0, 'Acidity': 8.0, 'Sweetness': 8.0, 'Body': 7.5, 'Aftertaste': 7.75},
        oddNotes: const {'Aroma': 9.25, 'Acidity': 8.5, 'Sweetness': 8.75, 'Body': 8.5, 'Aftertaste': 8.5},
        oddDifferenceLabel: 'Fermentasi Anaerobic: aroma buah matang & body tebal.',
        oddCupIndex: rng.nextInt(3),
      ),
      _TriangulationRound(
        roundNumber: 4,
        title: 'Deteksi Mineral Air Rendah Buffer (KH Rendah)',
        defectOrOriginHint: 'Cari keasaman tajam tak seimbang dengan body tipis.',
        baseNotes: const {'Aroma': 8.25, 'Acidity': 8.0, 'Sweetness': 8.25, 'Body': 8.0, 'Aftertaste': 8.0},
        oddNotes: const {'Aroma': 8.0, 'Acidity': 9.25, 'Sweetness': 7.25, 'Body': 7.0, 'Aftertaste': 7.25},
        oddDifferenceLabel: 'KH terlalu rendah: acidity menusuk & kurang manis.',
        oddCupIndex: rng.nextInt(3),
      ),
      _TriangulationRound(
        roundNumber: 5,
        title: 'Final Q-Calibration: Micro-Lot Geisha',
        defectOrOriginHint: 'Bedakan keanggunan Aftertaste jasmine & clarity.',
        baseNotes: const {'Aroma': 8.25, 'Acidity': 8.25, 'Sweetness': 8.0, 'Body': 7.75, 'Aftertaste': 8.0},
        oddNotes: const {'Aroma': 9.5, 'Acidity': 9.0, 'Sweetness': 8.75, 'Body': 7.5, 'Aftertaste': 9.25},
        oddDifferenceLabel: 'Geisha Panama: aroma jasmine & aftertaste sangat panjang.',
        oddCupIndex: rng.nextInt(3),
      ),
    ];
    _roundIdx = 0;
    _correctCount = 0;
    _inspectedCup = null;
    _selectedCup = null;
    _answered = false;
    _finished = false;
  }

  Map<String, double> _notesForCup(_TriangulationRound round, int cupIdx) {
    return cupIdx == round.oddCupIndex ? round.oddNotes : round.baseNotes;
  }

  void _submitChoice() {
    if (_selectedCup == null || _answered) return;
    final round = _rounds[_roundIdx];
    final correct = _selectedCup == round.oddCupIndex;
    setState(() {
      _answered = true;
      if (correct) _correctCount++;
    });
  }

  Future<void> _nextOrFinish() async {
    if (_roundIdx < _rounds.length - 1) {
      setState(() {
        _roundIdx++;
        _inspectedCup = null;
        _selectedCup = null;
        _answered = false;
      });
      return;
    }
    final score = (_correctCount / _rounds.length) * 100.0;
    final stars = _correctCount >= 5 ? 3 : (_correctCount >= 3 ? 2 : (_correctCount >= 2 ? 1 : 0));
    await GameBrewProgressService.recordRun(
      levelCode: QGraderTriangulationArenaScreen.levelCode,
      stars: stars,
      scorePct: score,
      metrics: {
        'correct': _correctCount.toDouble(),
        'total_rounds': _rounds.length.toDouble(),
      },
    );
    if (!mounted) return;
    setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) {
      final score = (_correctCount / _rounds.length) * 100.0;
      final stars = _correctCount >= 5 ? 3 : (_correctCount >= 3 ? 2 : (_correctCount >= 2 ? 1 : 0));
      return Scaffold(
        backgroundColor: AppTheme.bgCream,
        appBar: AppBar(
          backgroundColor: AppTheme.bgCream,
          surfaceTintColor: Colors.transparent,
          title: const Text('Hasil Kalibrasi Q-Grader'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.borderWarm),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      3,
                      (i) => Icon(
                        i < stars ? CupertinoIcons.star_fill : CupertinoIcons.star,
                        color: AppTheme.accentAmber,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '$_correctCount / ${_rounds.length} Benar (${score.toStringAsFixed(0)}%)',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    stars == 3
                        ? 'Sempurna! Palet sensori Anda setara Q-Calibrated.'
                        : 'Terus latih ketajaman sensori untuk membedakan defect & proses kopi.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                    ),
                    onPressed: () => setState(_initRounds),
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Ulangi 5 Ronde Baru'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final round = _rounds[_roundIdx];
    final inspectedNotes = _inspectedCup == null
        ? null
        : _notesForCup(round, _inspectedCup!);
    return Scaffold(
      backgroundColor: AppTheme.bgCream,
      appBar: AppBar(
        backgroundColor: AppTheme.bgCream,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Q-Grader Triangulation (${round.roundNumber}/${_rounds.length})',
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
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
                Text(
                  round.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  round.defectOrOriginHint,
                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(3, (i) {
              final label = ['A', 'B', 'C'][i];
              final selected = _selectedCup == i;
              final inspected = _inspectedCup == i;
              final isOdd = i == round.oddCupIndex;
              Color borderColor = AppTheme.borderWarm;
              Color bg = Colors.white;
              if (_answered && isOdd) {
                borderColor = const Color(0xFF047857);
                bg = const Color(0xFFECFDF5);
              } else if (_answered && selected && !isOdd) {
                borderColor = const Color(0xFFB91C1C);
                bg = const Color(0xFFFEF2F2);
              } else if (selected) {
                borderColor = const Color(0xFF0F766E);
                bg = const Color(0xFFF0FDFA);
              }
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == 2 ? 0 : 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      setState(() {
                        _inspectedCup = i;
                        if (!_answered) _selectedCup = i;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: borderColor,
                          width: selected || inspected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.local_cafe_rounded,
                            size: 28,
                            color: selected
                                ? const Color(0xFF0F766E)
                                : AppTheme.primaryBrown,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Mangkuk $label',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            inspected ? 'Sedang Dicicipi' : 'Ketuk Cupping',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          if (inspectedNotes != null)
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
                  Text(
                    'Profil Sensori Mangkuk ${['A', 'B', 'C'][_inspectedCup!]}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...inspectedNotes.entries.map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 78,
                            child: Text(
                              e.key,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: (e.value / 10.0).clamp(0.0, 1.0),
                                minHeight: 8,
                                backgroundColor: const Color(0xFFEDE4D7),
                                valueColor: const AlwaysStoppedAnimation(Color(0xFF0F766E)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            e.value.toStringAsFixed(2),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F766E),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_answered) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _selectedCup == round.oddCupIndex
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _selectedCup == round.oddCupIndex
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                ),
              ),
              child: Text(
                '${_selectedCup == round.oddCupIndex ? 'Tepat!' : 'Kurang tepat.'} '
                'Mangkuk berbeda adalah ${['A', 'B', 'C'][round.oddCupIndex]}. '
                '${round.oddDifferenceLabel}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0F766E),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _answered
                ? _nextOrFinish
                : (_selectedCup == null ? null : _submitChoice),
            child: Text(
              _answered
                  ? (_roundIdx < _rounds.length - 1 ? 'Ronde Berikutnya' : 'Lihat Hasil Akhir')
                  : 'Kunci Jawaban Mangkuk Berbeda',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
