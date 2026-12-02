import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';

class VoiceWaveformBar extends StatelessWidget {
  final ValueListenable<List<double>> levels;
  final bool isRecording;

  const VoiceWaveformBar({
    super.key,
    required this.levels,
    required this.isRecording,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<List<double>>(
        valueListenable: levels,
        builder: (context, bars, _) {
          return CustomPaint(
            size: const Size(double.infinity, 48),
            painter: _WaveformPainter(
              bars: bars,
              active: isRecording,
            ),
          );
        },
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> bars;
  final bool active;

  _WaveformPainter({required this.bars, required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    final paint = Paint()
      ..color = active ? AppTheme.primaryBrown : AppTheme.accentAmber.withValues(alpha: 0.45)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4.0;

    final spacing = size.width / bars.length;
    final midY = size.height / 2;
    for (var i = 0; i < bars.length; i++) {
      final amp = bars[i].clamp(0.08, 1.0);
      final h = amp * (size.height - 8);
      final x = spacing * i + spacing / 2;
      canvas.drawLine(Offset(x, midY - h / 2), Offset(x, midY + h / 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) => true;
}
