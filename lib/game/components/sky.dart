import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../dino_dash_game.dart';

/// Backdrop painted behind the 3D world: sky gradient, sun and mountains.
class Sky extends Component with HasGameReference<DinoDashGame> {
  double _farOffset = 0;
  double _nearOffset = 0;
  static const _peakCount = 16;
  late final List<double> _farPeaks = _peaks(11);
  late final List<double> _nearPeaks = _peaks(5);

  static List<double> _peaks(int seed) {
    final rng = Random(seed);
    return List.generate(
      _peakCount,
      (i) => i.isEven ? rng.nextDouble() * 0.6 + 0.4 : rng.nextDouble() * 0.25,
    );
  }

  /// Advance the parallax layers by [distance] world units.
  void scroll(double distance) {
    _farOffset += distance * 0.9;
    _nearOffset += distance * 2.2;
  }

  @override
  void render(Canvas canvas) {
    final size = game.size;
    final w = size.x, h = size.y;
    final horizon = game.horizonY(h);

    // Sky
    final skyRect = Rect.fromLTWH(0, 0, w, horizon + 2);
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = Gradient.linear(
          Offset(0, 0),
          Offset(0, horizon + 2),
          const [Color(0xFF2E7FD6), Color(0xFF7CC4F2), Color(0xFFFFE6B8)],
          const [0, 0.6, 1],
        ),
    );

    // Sun with glow
    final sun = Offset(w * 0.74, horizon - h * 0.2);
    canvas.drawCircle(
      sun,
      h * 0.22,
      Paint()
        ..shader = Gradient.radial(sun, h * 0.22, const [
          Color(0x99FFF2B0),
          Color(0x00FFF2B0),
        ]),
    );
    canvas.drawCircle(sun, h * 0.06, Paint()..color = const Color(0xFFFFF6D0));

    // Mountains (two hazy layers, drifting very slowly)
    _mountains(
      canvas,
      w,
      horizon,
      h * 0.16,
      const Color(0xFFD7B98E),
      _farPeaks,
      _farOffset,
    );
    _mountains(
      canvas,
      w,
      horizon,
      h * 0.10,
      const Color(0xFFC49A66),
      _nearPeaks,
      _nearOffset,
    );

    // Ground haze below the horizon
    canvas.drawRect(
      Rect.fromLTWH(0, horizon, w, h - horizon),
      Paint()..color = const Color(0xFFE2CE9C),
    );
  }

  void _mountains(
    Canvas canvas,
    double w,
    double horizon,
    double height,
    Color color,
    List<double> peaks,
    double offset,
  ) {
    final seg = w / 6;
    final k = (offset / seg).floor();
    final shift = offset - k * seg;
    final path = Path()..moveTo(-seg * 2, horizon + 1);
    final count = (w / seg).ceil() + 2;
    for (var i = -1; i <= count; i++) {
      final peak = peaks[(i + k) % _peakCount];
      path.lineTo(i * seg - shift, horizon - peak * height);
    }
    path
      ..lineTo(w + seg * 2, horizon + 1)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }
}
