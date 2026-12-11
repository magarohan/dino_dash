import 'dart:math' as math;
import 'dart:ui';

import 'package:flame_3d/components.dart';
import 'package:flame_3d/camera.dart';
import 'package:flame_3d/game.dart';
import 'package:flame_3d/graphics.dart';
import 'package:flame_3d/resources.dart';

final _materials = <Object, SpatialMaterial>{};
final _meshes = <String, Mesh>{};

SpatialMaterial _material({Color? color, Texture? texture}) {
  final key = texture ?? color!.toARGB32();
  return _materials.putIfAbsent(
    key,
    () => SpatialMaterial(
      albedoTexture: texture ?? ColorTexture(color!),
      metallic: 0,
      roughness: 1,
    ),
  );
}

// NOTE: flame_3d 0.3.2 has a bug where `Component3D.z = v` is a no-op
// (Transform3D.z setter assigns the old value). Always write z via
// `position.z` / `position.setValues` instead.

/// A cuboid (optionally textured) — the building block of every model.
///
/// Meshes and materials are cached and shared, so spawning many objects does
/// not allocate GPU resources every time.
MeshComponent box(
  Vector3 size, {
  Color color = const Color(0xFFFFFFFF),
  Texture? texture,
  Vector3? position,
  List<Component3D> children = const [],
}) {
  final mat = _material(
    color: texture == null ? color : null,
    texture: texture,
  );
  final key = 'box:${size.x},${size.y},${size.z}:${identityHashCode(mat)}';
  final mesh = _meshes.putIfAbsent(
    key,
    () => CuboidMesh(size: size, material: mat),
  );
  return MeshComponent(mesh: mesh, position: position, children: children);
}

/// A (possibly squashed) sphere, used for rocks, clouds and rounded parts.
MeshComponent ball(
  double radius, {
  Color color = const Color(0xFFFFFFFF),
  Texture? texture,
  Vector3? position,
  Vector3? scale,
  int segments = 12,
}) {
  final mat = _material(
    color: texture == null ? color : null,
    texture: texture,
  );
  final key = 'ball:$radius,$segments:${identityHashCode(mat)}';
  final mesh = _meshes.putIfAbsent(
    key,
    () => SphereMesh(radius: radius, segments: segments, material: mat),
  );
  return MeshComponent(mesh: mesh, position: position, scale: scale);
}

/// An invisible transform node, used to rotate groups of parts around a pivot
/// (legs, tail, head).
class Pivot extends Object3D {
  Pivot({super.position, super.children});

  @override
  void draw(covariant RenderContext context) {}

  @override
  bool isVisible(CameraComponent3D camera) => false;

  /// Rotate around the X axis by [angle] radians.
  void rotateX(double angle) =>
      rotation.setValues(math.sin(angle / 2), 0, 0, math.cos(angle / 2));

  /// Rotate around the Y axis by [angle] radians.
  void rotateY(double angle) =>
      rotation.setValues(0, math.sin(angle / 2), 0, math.cos(angle / 2));

  /// Rotate around the Z axis by [angle] radians.
  void rotateZ(double angle) =>
      rotation.setValues(0, 0, math.sin(angle / 2), math.cos(angle / 2));
}
