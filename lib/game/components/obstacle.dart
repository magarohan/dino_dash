import 'dart:math';
import 'dart:ui';

import 'package:flame_3d/components.dart';
import 'package:flame_3d/game.dart';

import '../textures.dart';
import 'box.dart';

enum ObstacleKind { small, tall, cluster, rock, barrier, bird }

/// A cactus that rushes toward the player along one lane.
class Obstacle extends MeshComponent {
  /// Half-extent used for collision checks along the lane (x) and depth (z).
  static const halfWidth = 0.6;
  static const halfDepth = 0.5;

  static final _skin = Tex.cactus;
  static const _flower = Color(0xFFFF6FA5);

  Obstacle._({
    required this.bottom,
    required this.top,
    required this.baseY,
    required this.hitHalfWidth,
    required super.mesh,
    required Vector3 position,
    required List<Component3D> parts,
  }) : super(position: position, children: parts);

  /// Vertical extent of the hitbox, measured from the ground.
  final double bottom;
  final double top;

  /// Resting height of the object's center (used while scaling in).
  final double baseY;

  /// Half width of the hitbox along the x axis.
  final double hitHalfWidth;

  /// Whether the player must duck (rather than jump) to avoid this.
  bool get isFlying => bottom > 0.5;

  static MeshComponent _arm(double side, double y, double up) => box(
    Vector3(0.55, 0.3, 0.3),
    texture: _skin,
    position: Vector3(0.45 * side, y, 0),
    children: [
      box(
        Vector3(0.3, up, 0.3),
        texture: _skin,
        position: Vector3(0.12 * side, up / 2 - 0.1, 0),
      ),
    ],
  );

  static MeshComponent _bloom(double h, double size) => box(
    Vector3(0.3, size, 0.3),
    color: _flower,
    position: Vector3(0, h / 2 + size / 2 - 0.02, 0),
  );

  static MeshComponent _stem(double w, double h, Vector3 pos) =>
      box(Vector3(w, h, w), texture: _skin, position: pos);

  factory Obstacle.create({
    required double x,
    required double z,
    required ObstacleKind kind,
  }) {
    switch (kind) {
      case ObstacleKind.small:
        const h = 1.3;
        return Obstacle._(
          bottom: 0,
          top: h,
          baseY: h / 2,
          hitHalfWidth: 0.6,
          mesh: box(Vector3(0.7, h, 0.7), texture: _skin).mesh,
          position: Vector3(x, h / 2, z),
          parts: [_arm(-1, -0.05, 0.6), _bloom(h, 0.12)],
        );
      case ObstacleKind.tall:
        const h = 2.0;
        return Obstacle._(
          bottom: 0,
          top: h,
          baseY: h / 2,
          hitHalfWidth: 0.7,
          mesh: box(Vector3(0.8, h, 0.8), texture: _skin).mesh,
          position: Vector3(x, h / 2, z),
          parts: [_arm(-1, 0.0, 0.8), _arm(1, -0.3, 0.6), _bloom(h, 0.14)],
        );
      case ObstacleKind.cluster:
        const h = 1.1;
        return Obstacle._(
          bottom: 0,
          top: h,
          baseY: h / 2,
          hitHalfWidth: 0.95,
          mesh: box(Vector3(0.5, h, 0.5), texture: _skin).mesh,
          position: Vector3(x, h / 2, z),
          parts: [
            _stem(0.45, 0.8, Vector3(-0.6, -0.15, 0.1)),
            _stem(0.45, 0.95, Vector3(0.6, -0.08, -0.05)),
          ],
        );
      case ObstacleKind.rock:
        return Obstacle._(
          bottom: 0,
          top: 1.0,
          baseY: 0.5,
          hitHalfWidth: 1.0,
          mesh: ball(
            0.55,
            texture: Tex.rock,
            segments: 8,
            scale: Vector3(1, 1, 1),
          ).mesh,
          position: Vector3(x, 0.5, z),
          parts: [
            ball(
              0.6,
              texture: Tex.rock,
              segments: 8,
              position: Vector3(0.7, -0.3, 0.2),
              scale: Vector3(1, 0.8, 1),
            ),
            ball(
              0.45,
              texture: Tex.rock,
              segments: 8,
              position: Vector3(-0.7, -0.4, -0.1),
              scale: Vector3(1, 0.8, 1),
            ),
          ],
        );
      case ObstacleKind.barrier:
        // Spans two lanes: x is the centre between them.
        return Obstacle._(
          bottom: 0,
          top: 1.0,
          baseY: 0.5,
          hitHalfWidth: 2.2,
          mesh: box(Vector3(4.4, 1.0, 0.6), texture: Tex.rock).mesh,
          position: Vector3(x, 0.5, z),
          parts: [
            // Warning stripes on top
            for (var i = 0; i < 6; i++)
              box(
                Vector3(0.6, 0.12, 0.66),
                color: i.isEven
                    ? const Color(0xFFFF9F1C)
                    : const Color(0xFFFFF4D6),
                position: Vector3(-1.85 + i * 0.74, 0.52, 0),
              ),
          ],
        );
      case ObstacleKind.bird:
        return Bird._(x: x, z: z);
    }
  }
}

/// A flying bird at head height. Duck under it (or change lane).
class Bird extends Obstacle {
  static const _y = 2.4;

  Bird._({required double x, required double z})
    : super._(
        bottom: 2.0,
        top: 2.8,
        baseY: _y,
        hitHalfWidth: 0.9,
        mesh: box(Vector3(0.7, 0.55, 1.2), color: const Color(0xFF7A4E2D)).mesh,
        position: Vector3(x, _y, z),
        parts: const [],
      ) {
    const wing = Color(0xFF5A3720);
    MeshComponent wingPart() =>
        box(Vector3(1.1, 0.1, 0.7), color: wing, position: Vector3(0.55, 0, 0));
    _wingL = Pivot(
      position: Vector3(-0.3, 0.2, 0),
      children: [wingPart()..x = -0.55],
    );
    _wingR = Pivot(position: Vector3(0.3, 0.2, 0), children: [wingPart()]);
    addAll([
      _wingL,
      _wingR,
      // Head + beak, facing the player (+z)
      box(
        Vector3(0.45, 0.45, 0.45),
        color: const Color(0xFF8C5B36),
        position: Vector3(0, 0.15, 0.75),
      ),
      box(
        Vector3(0.2, 0.14, 0.4),
        color: const Color(0xFFFFB627),
        position: Vector3(0, 0.08, 1.1),
      ),
      box(
        Vector3(0.1, 0.1, 0.05),
        color: const Color(0xFF111111),
        position: Vector3(-0.15, 0.25, 0.98),
      ),
      box(
        Vector3(0.1, 0.1, 0.05),
        color: const Color(0xFF111111),
        position: Vector3(0.15, 0.25, 0.98),
      ),
      // Tail
      box(
        Vector3(0.4, 0.1, 0.6),
        color: wing,
        position: Vector3(0, 0.05, -0.8),
      ),
    ]);
  }

  late final Pivot _wingL;
  late final Pivot _wingR;
  double _t = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    final a = sin(_t * 14) * 0.7;
    _wingL.rotateZ(-a);
    _wingR.rotateZ(a);
  }
}
