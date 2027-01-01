import 'package:flame/game.dart' hide Matrix4, Quaternion, Vector2, Vector3, Vector4;
import 'package:flutter/material.dart';

import '../engine/v60_3d_scene_renderer.dart';

/// Viewport 3D Multi-Perspective (Barista POV, 3D X-Ray, 360° Orbit)
/// menggunakan mesin simulasi Flame +Heightfield Darcy 32x32 bebas dependensi eksternal hilang.
class V60ThreeJsViewport extends StatefulWidget {
  final V603DFlameSimulatorGame game;
  final V603DCameraPerspective cameraMode;

  const V60ThreeJsViewport({
    super.key,
    required this.game,
    required this.cameraMode,
  });

  @override
  State<V60ThreeJsViewport> createState() => _V60ThreeJsViewportState();
}

class _V60ThreeJsViewportState extends State<V60ThreeJsViewport> {
  @override
  void didUpdateWidget(covariant V60ThreeJsViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cameraMode != widget.cameraMode) {
      widget.game.setCameraPerspective(widget.cameraMode);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameWidget(game: widget.game);
  }
}
