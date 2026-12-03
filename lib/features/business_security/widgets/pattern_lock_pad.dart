import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/business_theme.dart';

enum PatternVisualState { idle, active, error, success }

/// Widget Pola 3×3 interaktif (mendukung sentuhan layar maupun drag mouse desktop).
///
/// Mengembalikan urutan indeks titik `0..8` ketika pengguna mengangkat jari/mouse.
class PatternLockPad extends StatefulWidget {
  final double size;
  final bool enabled;
  final PatternVisualState visualState;
  final void Function(List<int> pattern)? onChanged;
  final void Function(List<int> pattern) onCompleted;

  const PatternLockPad({
    super.key,
    this.size = 236,
    this.enabled = true,
    this.visualState = PatternVisualState.idle,
    this.onChanged,
    required this.onCompleted,
  });

  @override
  State<PatternLockPad> createState() => _PatternLockPadState();
}

class _PatternLockPadState extends State<PatternLockPad> {
  final List<int> _selectedNodes = <int>[];
  Offset? _pointerPosition;
  bool _isDragging = false;

  @override
  void didUpdateWidget(covariant PatternLockPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visualState == PatternVisualState.idle &&
        oldWidget.visualState != PatternVisualState.idle) {
      _selectedNodes.clear();
      _pointerPosition = null;
      _isDragging = false;
    }
  }

  List<Offset> _computeNodeCenters(double side) {
    final padding = side * 0.17;
    final step = (side - padding * 2) / 2;
    return List<Offset>.generate(9, (idx) {
      final row = idx ~/ 3;
      final col = idx % 3;
      return Offset(padding + col * step, padding + row * step);
    });
  }

  int? _hitTestNode(Offset localPos, List<Offset> centers, double hitRadius) {
    for (var i = 0; i < centers.length; i++) {
      if ((centers[i] - localPos).distance <= hitRadius) {
        return i;
      }
    }
    return null;
  }

  /// Jika pengguna menarik garis melewati titik tengah yang belum terpilih
  /// (misalnya 0 -> 2 melewati 1, atau 0 -> 8 melewati 4), hubungkan otomatis.
  int? _intermediateNode(int from, int to) {
    final r1 = from ~/ 3;
    final c1 = from % 3;
    final r2 = to ~/ 3;
    final c2 = to % 3;
    final dr = r2 - r1;
    final dc = c2 - c1;
    if (dr.abs() % 2 == 0 && dc.abs() % 2 == 0) {
      final midR = r1 + dr ~/ 2;
      final midC = c1 + dc ~/ 2;
      final mid = midR * 3 + midC;
      if (mid != from && mid != to) return mid;
    }
    return null;
  }

  void _addNodeIfNeeded(int node) {
    if (_selectedNodes.contains(node)) return;
    if (_selectedNodes.isNotEmpty) {
      final mid = _intermediateNode(_selectedNodes.last, node);
      if (mid != null && !_selectedNodes.contains(mid)) {
        _selectedNodes.add(mid);
      }
    }
    _selectedNodes.add(node);
    HapticFeedback.selectionClick();
    widget.onChanged?.call(List<int>.unmodifiable(_selectedNodes));
  }

  void _handleStart(Offset localPos) {
    if (!widget.enabled) return;
    final centers = _computeNodeCenters(widget.size);
    final hitRadius = widget.size * 0.115;
    setState(() {
      _selectedNodes.clear();
      _isDragging = true;
      _pointerPosition = localPos;
      final hit = _hitTestNode(localPos, centers, hitRadius);
      if (hit != null) {
        _addNodeIfNeeded(hit);
      }
    });
  }

  void _handleUpdate(Offset localPos) {
    if (!widget.enabled || !_isDragging) return;
    final clamped = Offset(
      localPos.dx.clamp(0.0, widget.size),
      localPos.dy.clamp(0.0, widget.size),
    );
    final centers = _computeNodeCenters(widget.size);
    final hitRadius = widget.size * 0.115;
    setState(() {
      _pointerPosition = clamped;
      final hit = _hitTestNode(clamped, centers, hitRadius);
      if (hit != null) {
        _addNodeIfNeeded(hit);
      }
    });
  }

  void _handleEnd() {
    if (!_isDragging) return;
    final completed = List<int>.from(_selectedNodes);
    setState(() {
      _isDragging = false;
      _pointerPosition = null;
    });
    if (completed.isNotEmpty) {
      widget.onCompleted(completed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeState = widget.visualState != PatternVisualState.idle
        ? widget.visualState
        : (_isDragging && _selectedNodes.isNotEmpty
            ? PatternVisualState.active
            : PatternVisualState.idle);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (d) => _handleStart(d.localPosition),
      onPanUpdate: (d) => _handleUpdate(d.localPosition),
      onPanEnd: (_) => _handleEnd(),
      onPanCancel: _handleEnd,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: BusinessTheme.bgDark,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: activeState == PatternVisualState.error
                ? BusinessTheme.statusDanger.withValues(alpha: 0.5)
                : activeState == PatternVisualState.success
                    ? BusinessTheme.statusSuccess.withValues(alpha: 0.5)
                    : BusinessTheme.borderHighlighted,
            width: 1.5,
          ),
        ),
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _PatternPainter(
            selectedNodes: _selectedNodes,
            pointerPosition: _pointerPosition,
            visualState: activeState,
            nodeCenters: _computeNodeCenters(widget.size),
          ),
        ),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  final List<int> selectedNodes;
  final Offset? pointerPosition;
  final PatternVisualState visualState;
  final List<Offset> nodeCenters;

  const _PatternPainter({
    required this.selectedNodes,
    required this.pointerPosition,
    required this.visualState,
    required this.nodeCenters,
  });

  Color get _accentColor {
    switch (visualState) {
      case PatternVisualState.error:
        return BusinessTheme.statusDanger;
      case PatternVisualState.success:
        return BusinessTheme.statusSuccess;
      case PatternVisualState.active:
      case PatternVisualState.idle:
        return BusinessTheme.espressoPrimary;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final accent = _accentColor;
    final linePaint = Paint()
      ..color = accent.withValues(alpha: 0.72)
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (selectedNodes.isNotEmpty) {
      final path = Path();
      final first = nodeCenters[selectedNodes.first];
      path.moveTo(first.dx, first.dy);
      for (var i = 1; i < selectedNodes.length; i++) {
        final pt = nodeCenters[selectedNodes[i]];
        path.lineTo(pt.dx, pt.dy);
      }
      if (pointerPosition != null) {
        path.lineTo(pointerPosition!.dx, pointerPosition!.dy);
      }
      canvas.drawPath(path, linePaint);
    }

    final outerIdlePaint = Paint()
      ..color = BusinessTheme.borderHighlighted.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final innerIdlePaint = Paint()
      ..color = BusinessTheme.espressoPrimary.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < nodeCenters.length; i++) {
      final center = nodeCenters[i];
      final isSelected = selectedNodes.contains(i);
      final ringRadius = math.max(15.0, size.width * 0.072);

      if (isSelected) {
        canvas.drawCircle(
          center,
          ringRadius + 2,
          Paint()
            ..color = accent.withValues(alpha: 0.14)
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          center,
          ringRadius + 2,
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        canvas.drawCircle(
          center,
          6.8,
          Paint()
            ..color = accent
            ..style = PaintingStyle.fill,
        );
      } else {
        canvas.drawCircle(center, ringRadius * 0.78, outerIdlePaint);
        canvas.drawCircle(center, 5.0, innerIdlePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter oldDelegate) {
    return oldDelegate.selectedNodes.length != selectedNodes.length ||
        oldDelegate.pointerPosition != pointerPosition ||
        oldDelegate.visualState != visualState;
  }
}
