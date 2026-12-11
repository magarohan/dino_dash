import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart' show Component;
import 'package:flame_3d/components.dart';
import 'package:flame_3d/game.dart';

import '../textures.dart';
import 'box.dart';

/// Rocks, desert plants and drifting clouds flanking the track.
class Scenery extends Component {
  static const _span = 130.0;
  static const _front = 14.0;

  final _rng = Random(7);
  final List<MeshComponent> _props = [];
  final List<MeshComponent> _clouds = [];

  double _sideX() {
    final side = _rng.nextBool() ? 1 : -1;
    return side * (6.5 + _rng.nextDouble() * 22);
  }

  @override
  void onLoad() {
    // Rocks
    for (var i = 0; i < 18; i++) {
      final r = 0.5 + _rng.nextDouble() * 1.1;
      final rock = ball(
        1,
        texture: Tex.rock,
        segments: 8,
        scale: Vector3(r * 1.3, r * 0.7, r),
      );
      rock.position.setValues(
        _sideX(),
        0.1,
        _front - _rng.nextDouble() * _span,
      );
      _props.add(rock);
      add(rock);
    }
    // Saguaro-style plants
    for (var i = 0; i < 9; i++) {
      final h = 2.0 + _rng.nextDouble() * 2.4;
      final plant = box(
        Vector3(0.7, h, 0.7),
        texture: Tex.cactus,
        position: Vector3(_sideX(), h / 2, _front - _rng.nextDouble() * _span),
        children: [
          box(
            Vector3(0.9, 0.3, 0.3),
            texture: Tex.cactus,
            position: Vector3(-0.7, h * 0.05, 0),
            children: [
              box(
                Vector3(0.3, 1.1, 0.3),
                texture: Tex.cactus,
                position: Vector3(-0.3, 0.45, 0),
              ),
            ],
          ),
          box(
            Vector3(0.8, 0.3, 0.3),
            texture: Tex.cactus,
            position: Vector3(0.65, -h * 0.1, 0),
            children: [
              box(
                Vector3(0.3, 0.9, 0.3),
                texture: Tex.cactus,
                position: Vector3(0.25, 0.35, 0),
              ),
            ],
          ),
        ],
      );
      _props.add(plant);
      add(plant);
    }
    // Clouds: a few overlapping flattened spheres each.
    for (var i = 0; i < 7; i++) {
      final cloud = ball(
        3,
        color: const Color(0xFFFFFFFF),
        segments: 10,
        scale: Vector3(1.6, 0.55, 1),
        position: Vector3(
          (_rng.nextDouble() - 0.5) * 120,
          30 + _rng.nextDouble() * 18,
          -90 - _rng.nextDouble() * 110,
        ),
      );
      cloud.addAll([
        ball(
          2.3,
          color: const Color(0xFFFFFFFF),
          segments: 10,
          position: Vector3(3.5, 0.3, 0.2),
          scale: Vector3(1.3, 0.6, 0.9),
        ),
        ball(
          2.0,
          color: const Color(0xFFF4F8FF),
          segments: 10,
          position: Vector3(-3.6, -0.2, 0),
          scale: Vector3(1.4, 0.55, 0.9),
        ),
      ]);
      _clouds.add(cloud);
      add(cloud);
    }
  }

  void scroll(double distance) {
    for (final p in _props) {
      p.position.z += distance;
      if (p.z > _front + 6) {
        p.position.z -= _span;
        p.x = _sideX();
      }
    }
    for (final c in _clouds) {
      c.position.z += distance * 0.12;
      if (c.z > 20) c.position.z -= 220;
    }
  }
}
