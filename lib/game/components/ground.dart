import 'package:flame/components.dart' show Component;
import 'package:flame_3d/components.dart';
import 'package:flame_3d/game.dart';
import 'package:flutter/painting.dart' show Color;

import '../textures.dart';
import 'box.dart';

/// Scrolling desert track made of tiles that wrap around, over a huge static
/// dirt plane that fills the horizon.
class Ground extends Component {
  static const tileLength = 6.0;
  static const tileCount = 20;
  static const _span = tileLength * tileCount;
  static const _front = 14.0;

  final List<MeshComponent> _tiles = [];

  @override
  void onLoad() {
    // Far desert floor.
    add(
      box(
        Vector3(500, 0.2, 700),
        texture: Tex.dirt,
        position: Vector3(0, -0.35, -300),
      ),
    );

    for (var i = 0; i < tileCount; i++) {
      final tile = box(
        Vector3(7.6, 0.2, tileLength),
        texture: i.isEven ? Tex.sand : Tex.sandAlt,
        position: Vector3(0, -0.1, _front - i * tileLength),
        children: [
          // Cross line at the start of each tile: gives a strong sense of speed.
          box(
            Vector3(7.0, 0.02, 0.22),
            color: const Color(0xFFBFA56A),
            position: Vector3(0, 0.11, tileLength / 2 - 0.15),
          ),
          // Lane dashes
          for (final lx in [-1.1, 1.1])
            box(
              Vector3(0.16, 0.02, 2.6),
              color: const Color(0xFFC9B27A),
              position: Vector3(lx, 0.11, 0),
            ),
          // Track edges
          for (final ex in [-3.9, 3.9])
            box(
              Vector3(0.35, 0.28, tileLength - (i.isEven ? 0.2 : 0.8)),
              color: i.isEven
                  ? const Color(0xFFB88B4A)
                  : const Color(0xFFA67C3F),
              position: Vector3(ex, 0.04, 0),
            ),
        ],
      );
      _tiles.add(tile);
      add(tile);
    }
  }

  void scroll(double distance) {
    for (final t in _tiles) {
      t.position.z += distance;
      if (t.z > _front + tileLength) t.position.z -= _span;
    }
  }
}
