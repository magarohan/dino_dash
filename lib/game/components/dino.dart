import 'dart:math';
import 'dart:ui';

import 'package:flame_3d/components.dart';
import 'package:flame_3d/game.dart';

import '../textures.dart';
import 'box.dart';

/// The player: a chunky 3D dinosaur with animated legs, tail and head.
class Dino extends MeshComponent {
  static const laneWidth = 2.2;
  static const gravity = -32.0;
  static const jumpSpeed = 12.0;

  /// Root height when standing on the ground (feet touch y = 0).
  static const groundY = 1.375;

  static final _skin = Tex.dinoSkin;

  late final Pivot _head;
  late final Pivot _tail1;
  late final Pivot _tail2;
  late final Pivot _tail3;
  late final Pivot _legL;
  late final Pivot _legR;
  late final Pivot _armL;
  late final Pivot _armR;

  Dino._(
    this._head,
    this._tail1,
    this._tail2,
    this._tail3,
    this._legL,
    this._legR,
    this._armL,
    this._armR,
    List<Component3D> parts,
  ) : super(
        mesh: box(Vector3(1.0, 1.0, 1.7), texture: _skin).mesh,
        position: Vector3(0, groundY, 0),
        children: parts,
      );

  factory Dino() {
    const spike = Color(0xFFF2A33A);
    const dark = Color(0xFF3E8E3A);

    MeshComponent leg() => box(
      Vector3(0.36, 0.8, 0.4),
      texture: _skin,
      position: Vector3(0, -0.4, 0),
      children: [
        box(
          Vector3(0.42, 0.15, 0.62),
          color: dark,
          position: Vector3(0, -0.45, -0.12),
        ),
      ],
    );

    final legL = Pivot(position: Vector3(-0.3, -0.45, 0.15), children: [leg()]);
    final legR = Pivot(position: Vector3(0.3, -0.45, 0.15), children: [leg()]);

    MeshComponent arm() => box(
      Vector3(0.16, 0.4, 0.16),
      color: dark,
      position: Vector3(0, -0.2, 0),
    );
    final armL = Pivot(position: Vector3(-0.55, -0.1, -0.7), children: [arm()]);
    final armR = Pivot(position: Vector3(0.55, -0.1, -0.7), children: [arm()]);

    final tail3 = Pivot(
      position: Vector3(0, 0, 0.75),
      children: [
        box(
          Vector3(0.22, 0.22, 0.8),
          color: dark,
          position: Vector3(0, 0, 0.4),
        ),
      ],
    );
    final tail2 = Pivot(
      position: Vector3(0, 0, 0.8),
      children: [
        box(
          Vector3(0.42, 0.42, 0.85),
          texture: _skin,
          position: Vector3(0, 0, 0.4),
        ),
        tail3,
      ],
    );
    final tail1 = Pivot(
      position: Vector3(0, 0.05, 0.8),
      children: [
        box(
          Vector3(0.7, 0.65, 0.9),
          texture: _skin,
          position: Vector3(0, 0, 0.4),
        ),
        tail2,
      ],
    );

    final head = Pivot(
      position: Vector3(0, 0.75, -0.75),
      children: [
        // Neck
        box(
          Vector3(0.55, 0.7, 0.55),
          texture: _skin,
          position: Vector3(0, 0.05, 0),
        ),
        // Skull
        box(
          Vector3(0.9, 0.72, 1.05),
          texture: _skin,
          position: Vector3(0, 0.55, -0.35),
          children: [
            // Snout
            box(
              Vector3(0.7, 0.4, 0.4),
              texture: _skin,
              position: Vector3(0, -0.12, -0.6),
            ),
            // Nostrils
            box(
              Vector3(0.08, 0.08, 0.05),
              color: const Color(0xFF1B3B1A),
              position: Vector3(-0.18, -0.02, -0.82),
            ),
            box(
              Vector3(0.08, 0.08, 0.05),
              color: const Color(0xFF1B3B1A),
              position: Vector3(0.18, -0.02, -0.82),
            ),
            // Jaw + teeth
            box(
              Vector3(0.64, 0.14, 0.8),
              color: const Color(0xFFE9E7B0),
              position: Vector3(0, -0.4, -0.35),
            ),
            for (final tx in [-0.22, 0.0, 0.22])
              box(
                Vector3(0.09, 0.1, 0.06),
                color: const Color(0xFFFFFFFF),
                position: Vector3(tx, -0.3, -0.76),
              ),
            // Eyes (white + pupil) on both sides
            for (final s in [-1.0, 1.0]) ...[
              box(
                Vector3(0.06, 0.26, 0.26),
                color: const Color(0xFFFFFFFF),
                position: Vector3(0.46 * s, 0.12, -0.15),
              ),
              box(
                Vector3(0.05, 0.14, 0.14),
                color: const Color(0xFF111111),
                position: Vector3(0.49 * s, 0.12, -0.2),
              ),
            ],
            // Brow ridge
            box(
              Vector3(0.94, 0.08, 0.3),
              color: dark,
              position: Vector3(0, 0.3, -0.15),
            ),
          ],
        ),
      ],
    );

    final parts = <Component3D>[
      // Belly
      box(
        Vector3(0.78, 0.35, 1.45),
        texture: Tex.belly,
        position: Vector3(0, -0.36, -0.03),
      ),
      // Back spikes
      for (var i = 0; i < 5; i++)
        box(
          Vector3(0.16, 0.26 - i * 0.02, 0.22),
          color: spike,
          position: Vector3(0, 0.58, -0.6 + i * 0.32),
        ),
      head,
      tail1,
      legL,
      legR,
      armL,
      armR,
    ];

    return Dino._(head, tail1, tail2, tail3, legL, legR, armL, armR, parts);
  }

  int lane = 0; // -1, 0, 1
  double _vy = 0;
  double _h = 0; // feet height above the ground
  bool _airborne = false;
  double _t = 0;
  double _duckTimer = 0;
  double _squash = 1; // 1 = standing, _duckScale = crouched
  bool dead = false;

  /// Called when a jump actually starts (used for the jump sound).
  void Function()? onJump;
  double _deadAngle = 0;

  static const _duckScale = 0.55;
  static const standingHeight = 3.0;

  bool get ducking => _duckTimer > 0;

  /// Height of the dino's feet above the ground.
  double get height => _h;

  /// Height of the top of the dino's head above the ground.
  double get topY => _h + standingHeight * (ducking ? _duckScale + 0.05 : 1);

  void reset() {
    lane = 0;
    _vy = 0;
    _h = 0;
    _airborne = false;
    _duckTimer = 0;
    _squash = 1;
    x = 0;
    y = groundY;
    dead = false;
    _deadAngle = 0;
    scale.setValues(1, 1, 1);
    rotation.setValues(0, 0, 0, 1);
  }

  void die() {
    dead = true;
    _vy = 6;
    scale.setValues(1, 1, 1);
  }

  void moveLane(int direction) {
    lane = (lane + direction).clamp(-1, 1);
  }

  void jump() {
    if (!_airborne && !dead) {
      _vy = jumpSpeed;
      _airborne = true;
      _duckTimer = 0;
      onJump?.call();
    }
  }

  /// Crouch under flying obstacles; in mid-air this slams the dino down.
  void duck() {
    if (dead) return;
    _duckTimer = 0.7;
    if (_airborne) _vy = -24;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;

    if (dead) {
      // Tumble backwards and fall flat.
      _vy += gravity * dt;
      y = max(0.5, y + _vy * dt);
      _deadAngle = min(1.45, _deadAngle + 5 * dt);
      rotation.setValues(0, 0, sin(_deadAngle / 2), cos(_deadAngle / 2));
      _legL.rotateX(0.8);
      _legR.rotateX(-0.5);
      return;
    }

    // Smooth lane change with a little lean.
    final dx = lane * laneWidth - x;
    x += dx * min(1.0, 14 * dt);
    final lean = (-dx * 0.12).clamp(-0.35, 0.35);

    // Vertical motion.
    if (_airborne) {
      _vy += gravity * dt;
      _h += _vy * dt;
      if (_h <= 0) {
        _h = 0;
        _vy = 0;
        _airborne = false;
      }
    }
    if (_duckTimer > 0) _duckTimer = max(0, _duckTimer - dt);

    // Squash when ducking.
    final targetSquash = ducking ? _duckScale : 1.0;
    _squash += (targetSquash - _squash) * min(1.0, 18 * dt);
    scale.setValues(1, _squash, 1);

    if (_airborne) {
      // Tuck legs and stretch arms while in the air.
      _legL.rotateX(0.7);
      _legR.rotateX(-0.5);
      _armL.rotateX(-0.9);
      _armR.rotateX(-0.9);
      _head.rotateX(-0.12);
      y = groundY * _squash + _h;
    } else {
      final phase = _t * 22;
      _legL.rotateX(sin(phase) * 1.0);
      _legR.rotateX(sin(phase + pi) * 1.0);
      _armL.rotateX(sin(phase + pi) * 0.8);
      _armR.rotateX(sin(phase) * 0.8);
      _head.rotateX(sin(phase * 2) * 0.05);
      y = groundY * _squash + (sin(phase) * 0.06).abs() * _squash;
    }

    _tail1.rotateY(sin(_t * 9) * 0.18);
    _tail2.rotateY(sin(_t * 9 - 0.8) * 0.25);
    _tail3.rotateY(sin(_t * 9 - 1.6) * 0.3);
    rotation.setValues(0, 0, sin(lean / 2), cos(lean / 2));
  }
}
