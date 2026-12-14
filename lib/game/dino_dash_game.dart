import 'dart:async';
import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame_3d/camera.dart';
import 'package:flame_3d/components.dart';
import 'package:flame_3d/game.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Color, KeyEventResult, Offset;
import 'package:shared_preferences/shared_preferences.dart';

import 'components/box.dart';
import 'components/dino.dart';
import 'components/ground.dart';
import 'components/obstacle.dart';
import 'components/scenery.dart';
import 'components/sky.dart';

enum GameState { menu, playing, paused, gameOver }

class DinoDashGame extends FlameGame3D<World3D, CameraComponent3D>
    with TapCallbacks, DragCallbacks, KeyboardEvents {
  static const menuOverlay = 'menu';
  static const hudOverlay = 'hud';
  static const pauseOverlay = 'pause';
  static const gameOverOverlay = 'gameOver';

  static const startSpeed = 14.0;
  static const maxSpeed = 40.0;
  static const spawnZ = -90.0;
  static const growInZ = -72.0;
  static const despawnZ = 10.0;

  static final _camBase = Vector3(0, 4.6, 7.5);
  static final _camTarget = Vector3(0, 1.2, -6);

  DinoDashGame()
    : super(
        world: World3D(),
        camera: CameraComponent3D(
          position: _camBase,
          target: _camTarget,
          fovY: 60,
          backdrop: Sky(),
        ),
      );

  final _rng = Random();
  late final Dino dino;
  late final Ground ground;
  late final Scenery scenery;
  late final MeshComponent _shadow;
  final List<Obstacle> _obstacles = [];

  GameState state = GameState.menu;
  double speed = startSpeed;
  double _distance = 0;
  double _spawnIn = 1.0;
  double _shake = 0;
  final _sinceGameOver = Stopwatch();

  final ValueNotifier<int> score = ValueNotifier(0);
  final ValueNotifier<bool> newBest = ValueNotifier(false);
  int highScore = 0;
  SharedPreferences? _prefs;

  Offset _dragAccum = Offset.zero;
  bool _swiped = false;

  /// Fraction (0..1) of the way from startSpeed to maxSpeed.
  double get speedFraction =>
      ((speed - startSpeed) / (maxSpeed - startSpeed)).clamp(0.0, 1.0);

  /// Screen Y of the 3D horizon for a viewport of height [h]. Used by the
  /// sky backdrop so mountains line up with the ground plane.
  double horizonY(double h) {
    final pitch = atan(
      (_camBase.y - _camTarget.y) / (_camBase.z - _camTarget.z),
    );
    final f = tan(pitch) / tan(camera.fovY * pi / 360);
    return h / 2 - f * h / 2;
  }

  @override
  FutureOr<void> onLoad() async {
    _prefs = await SharedPreferences.getInstance();
    highScore = _prefs?.getInt('highScore') ?? 0;

    try {
      await FlameAudio.audioCache.loadAll(const ['jump.wav', 'game_over.wav']);
    } catch (e) {
      debugPrint('Audio preload failed: $e');
    }

    await world.addAll([
      LightComponent.ambient(intensity: 0.8),
      LightComponent.point(position: Vector3(6, 14, 8), intensity: 0.9),
      ground = Ground(),
      scenery = Scenery(),
      _shadow = box(
        Vector3(1.0, 0.02, 1.8),
        color: const Color(0xFFB89F63),
        position: Vector3(0, 0.03, 0),
      ),
      dino = Dino(),
    ]);
    dino.onJump = () => _play('jump.wav');
  }

  void startGame() {
    for (final o in _obstacles) {
      o.removeFromParent();
    }
    _obstacles.clear();
    dino.reset();
    speed = startSpeed;
    _distance = 0;
    _spawnIn = 1.2;
    score.value = 0;
    newBest.value = false;
    state = GameState.playing;
    overlays
      ..remove(menuOverlay)
      ..remove(gameOverOverlay)
      ..remove(pauseOverlay)
      ..add(hudOverlay);
  }

  void togglePause() {
    if (state == GameState.playing) {
      state = GameState.paused;
      overlays.add(pauseOverlay);
    } else if (state == GameState.paused) {
      state = GameState.playing;
      overlays.remove(pauseOverlay);
    }
  }

  void toMenu() {
    state = GameState.menu;
    overlays
      ..remove(gameOverOverlay)
      ..remove(pauseOverlay)
      ..remove(hudOverlay)
      ..add(menuOverlay);
    for (final o in _obstacles) {
      o.removeFromParent();
    }
    _obstacles.clear();
    dino.reset();
    speed = startSpeed;
  }

  void _gameOver() {
    state = GameState.gameOver;
    dino.die();
    _play('game_over.wav', volume: 1.0);
    _shake = 0.45;
    _sinceGameOver
      ..reset()
      ..start();
    if (score.value > highScore) {
      highScore = score.value;
      newBest.value = true;
      _prefs?.setInt('highScore', highScore);
    }
    overlays
      ..remove(hudOverlay)
      ..add(gameOverOverlay);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _updateCamera(dt);

    switch (state) {
      case GameState.menu:
        // Scene stays still until the player taps PLAY.
        return;
      case GameState.paused:
        return;
      case GameState.gameOver:
        // Everything coasts to a halt.
        speed = max(0, speed - 30 * dt);
        _scrollWorld(speed * dt);
        for (final o in _obstacles) {
          o.position.z += speed * dt;
        }
        return;
      case GameState.playing:
        break;
    }

    speed = min(maxSpeed, speed + 0.35 * dt);
    final step = speed * dt;
    _distance += step;
    score.value = (_distance / 3).floor();
    _scrollWorld(step);

    _spawnIn -= dt;
    if (_spawnIn <= 0) {
      _spawn();
      // Keep gaps jumpable as speed rises.
      _spawnIn = (0.9 + _rng.nextDouble() * 0.9) * (startSpeed / speed) + 0.35;
    }

    for (final o in _obstacles.toList()) {
      o.position.z += step;
      if (o.z > despawnZ) {
        o.removeFromParent();
        _obstacles.remove(o);
        continue;
      }
      // Grow in from the haze instead of popping into view.
      if (o.z < growInZ) {
        final t = ((o.z - spawnZ) / (growInZ - spawnZ)).clamp(0.02, 1.0);
        o.scale.setValues(t, t, t);
        o.y = o.baseY * t;
      } else if (o.scale.x != 1) {
        o.scale.setValues(1, 1, 1);
        o.y = o.baseY;
      }
      if (_hits(o)) {
        _gameOver();
        return;
      }
    }
  }

  /// Plays a sound effect; audio problems should never crash the game.
  void _play(String file, {double volume = 0.7}) {
    try {
      FlameAudio.play(file, volume: volume);
    } catch (e) {
      debugPrint('Could not play $file: $e');
    }
  }

  void _scrollWorld(double d) {
    ground.scroll(d);
    scenery.scroll(d);
    (camera.backdrop as Sky).scroll(d);
  }

  void _updateCamera(double dt) {
    // Follow the dino sideways a little, widen the FOV with speed and on
    // narrow (portrait) screens, and shake on impact.
    final aspect = size.x / size.y;
    final baseFov = (60 * max(1.0, 1.75 / aspect)).clamp(60.0, 100.0);
    final targetFov = baseFov + speedFraction * 8;
    camera.fovY += (targetFov - camera.fovY) * min(1.0, 4 * dt);

    final follow = dino.x * 0.4;
    var sx = 0.0, sy = 0.0;
    if (_shake > 0) {
      _shake = max(0, _shake - dt);
      sx = (_rng.nextDouble() - 0.5) * _shake * 1.6;
      sy = (_rng.nextDouble() - 0.5) * _shake * 1.6;
    }
    camera.position.setValues(follow + sx, _camBase.y + sy, _camBase.z);
    camera.target.setValues(follow * 0.6 + sx, _camTarget.y, _camTarget.z);

    // Blob shadow under the dino, shrinking as it jumps.
    final s = 1 / (1 + max(0, dino.height) * 0.35);
    _shadow.position.setValues(dino.x, 0.03, 0.15);
    _shadow.scale.setValues(s, 1, s);
  }

  void _spawn() {
    final r = _rng.nextDouble();
    final kind = r < 0.16
        ? ObstacleKind.small
        : r < 0.32
        ? ObstacleKind.tall
        : r < 0.46
        ? ObstacleKind.cluster
        : r < 0.60
        ? ObstacleKind.rock
        : r < 0.74
        ? ObstacleKind.barrier
        : ObstacleKind.bird;
    // Barriers span two lanes, so they sit between lane pairs.
    final x = kind == ObstacleKind.barrier
        ? (_rng.nextBool() ? -1 : 1) * Dino.laneWidth / 2
        : (_rng.nextInt(3) - 1) * Dino.laneWidth;
    final o = Obstacle.create(x: x, z: spawnZ, kind: kind);
    o.scale.setValues(0.02, 0.02, 0.02);
    _obstacles.add(o);
    world.add(o);
  }

  bool _hits(Obstacle o) {
    if (o.z.abs() > Obstacle.halfDepth + 0.7) return false;
    if ((o.x - dino.x).abs() > o.hitHalfWidth + 0.45) return false;
    // Vertical overlap between the dino and the obstacle.
    final feetBelowTop = dino.height < o.top - 0.15;
    final headAboveBottom = dino.topY > o.bottom + 0.1;
    return feetBelowTop && headAboveBottom;
  }

  // ---- Input -------------------------------------------------------------

  void _jumpOrStart() {
    switch (state) {
      case GameState.playing:
        dino.jump();
      case GameState.menu:
        startGame();
      case GameState.gameOver:
        if (_sinceGameOver.elapsedMilliseconds > 700) startGame();
      case GameState.paused:
        break;
    }
  }

  @override
  void onTapDown(TapDownEvent event) => _jumpOrStart();

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _dragAccum = Offset.zero;
    _swiped = false;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (state != GameState.playing || _swiped) return;
    _dragAccum += Offset(event.localDelta.x, event.localDelta.y);
    const threshold = 25.0;
    if (_dragAccum.dx.abs() > threshold &&
        _dragAccum.dx.abs() > _dragAccum.dy.abs()) {
      dino.moveLane(_dragAccum.dx > 0 ? 1 : -1);
      _swiped = true;
    } else if (_dragAccum.dy < -threshold) {
      dino.jump();
      _swiped = true;
    } else if (_dragAccum.dy > threshold) {
      dino.duck();
      _swiped = true;
    }
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final k = event.logicalKey;
    final playing = state == GameState.playing;
    if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.arrowUp) {
      _jumpOrStart();
    } else if (k == LogicalKeyboardKey.arrowDown ||
        k == LogicalKeyboardKey.keyS) {
      if (playing) dino.duck();
    } else if (k == LogicalKeyboardKey.arrowLeft ||
        k == LogicalKeyboardKey.keyA) {
      if (playing) dino.moveLane(-1);
    } else if (k == LogicalKeyboardKey.arrowRight ||
        k == LogicalKeyboardKey.keyD) {
      if (playing) dino.moveLane(1);
    } else if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.keyP) {
      togglePause();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }
}
