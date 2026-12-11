import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame_3d/resources.dart';

/// Procedurally generated textures, so the game needs no image assets.
class Tex {
  Tex._();

  static Texture _make(
    int size,
    int seed,
    Color Function(int x, int y, Random rng) pixel,
  ) {
    final rng = Random(seed);
    final bytes = Uint8List(size * size * 4);
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final c = pixel(x, y, rng);
        final i = (y * size + x) * 4;
        bytes[i] = (c.r * 255).round();
        bytes[i + 1] = (c.g * 255).round();
        bytes[i + 2] = (c.b * 255).round();
        bytes[i + 3] = 255;
      }
    }
    return Texture(
      bytes.buffer.asByteData(),
      width: size,
      height: size,
      format: PixelFormat.rgba8888,
    );
  }

  static Color _shade(Color c, double f) => Color.from(
    alpha: 1,
    red: (c.r * f).clamp(0.0, 1.0),
    green: (c.g * f).clamp(0.0, 1.0),
    blue: (c.b * f).clamp(0.0, 1.0),
  );

  /// Warm speckled sand.
  static final Texture sand = _make(128, 1, (x, y, rng) {
    const base = Color(0xFFE9D8A6);
    var f = 1 + (rng.nextDouble() - 0.5) * 0.10;
    if (rng.nextDouble() < 0.03) f -= 0.12; // dark grains
    if (rng.nextDouble() < 0.02) f += 0.06; // bright grains
    // Soft ripples.
    f += sin(x * 0.18 + y * 0.05) * 0.015;
    return _shade(base, f);
  });

  /// Slightly darker sand, alternated with [sand] so the track visibly scrolls.
  static final Texture sandAlt = _make(128, 8, (x, y, rng) {
    const base = Color(0xFFD9C48C);
    var f = 1 + (rng.nextDouble() - 0.5) * 0.10;
    if (rng.nextDouble() < 0.03) f -= 0.12;
    return _shade(base, f);
  });

  /// Darker desert floor used outside the track.
  static final Texture dirt = _make(128, 2, (x, y, rng) {
    const base = Color(0xFFD2B77C);
    var f = 1 + (rng.nextDouble() - 0.5) * 0.14;
    if (rng.nextDouble() < 0.04) f -= 0.15;
    return _shade(base, f);
  });

  /// Ribbed cactus skin with tiny pale spines.
  static final Texture cactus = _make(64, 3, (x, y, rng) {
    const base = Color(0xFF3E9A4A);
    var f = 1 + sin(x / 64 * pi * 2 * 4) * 0.13;
    f += (rng.nextDouble() - 0.5) * 0.06;
    if (rng.nextDouble() < 0.012) return const Color(0xFFF3EBB5);
    return _shade(base, f);
  });

  /// Dino scales: green with darker dappled patches.
  static final Texture dinoSkin = _make(64, 4, (x, y, rng) {
    const base = Color(0xFF5CBF52);
    var f = 1 + (rng.nextDouble() - 0.5) * 0.08;
    // Scale grid.
    if ((x % 8 == 0) || (y % 8 == 0)) f -= 0.07;
    if (((x ~/ 8) + (y ~/ 8)) % 5 == 0) f -= 0.06;
    return _shade(base, f);
  });

  /// Pale belly.
  static final Texture belly = _make(32, 5, (x, y, rng) {
    const base = Color(0xFFE8E6A8);
    final f = 1 + (rng.nextDouble() - 0.5) * 0.05 - (y % 6 == 0 ? 0.08 : 0);
    return _shade(base, f);
  });

  /// Grey speckled rock.
  static final Texture rock = _make(64, 6, (x, y, rng) {
    const base = Color(0xFF9A8F80);
    var f = 1 + (rng.nextDouble() - 0.5) * 0.22;
    f += sin(x * 0.4) * cos(y * 0.35) * 0.08;
    return _shade(base, f);
  });
}
