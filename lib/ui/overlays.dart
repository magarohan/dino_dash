import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/dino_dash_game.dart';

const _mono = 'monospace';
const _ink = Color(0xFF2B1B0E);
const _gold = Color(0xFFFFC83D);
const _cream = Color(0xFFFFF4D6);

TextStyle _text(
  double size, {
  Color color = _cream,
  FontWeight weight = FontWeight.w800,
  double spacing = 1,
  bool outline = true,
}) => TextStyle(
  color: color,
  fontSize: size,
  fontWeight: weight,
  fontFamily: _mono,
  letterSpacing: spacing,
  decoration: TextDecoration.none,
  shadows: outline
      ? const [
          Shadow(offset: Offset(0, 3), color: _ink),
          Shadow(offset: Offset(2, 0), color: _ink),
          Shadow(offset: Offset(-2, 0), color: _ink),
          Shadow(offset: Offset(0, -2), color: _ink),
        ]
      : null,
);

/// Chunky game-style panel.
class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(22)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: const Color(0xDD3A2615),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: _gold, width: 3),
      boxShadow: const [
        BoxShadow(
          color: Color(0x66000000),
          blurRadius: 24,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: child,
  );
}

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.onTap,
    this.primary = true,
    this.pulse = 0,
  });
  final String label;
  final VoidCallback onTap;
  final bool primary;
  final double pulse;

  @override
  Widget build(BuildContext context) {
    final top = primary ? const Color(0xFFFFD95A) : const Color(0xFFB9A386);
    final bottom = primary ? const Color(0xFFF0962A) : const Color(0xFF8A7557);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Transform.scale(
        scale: 1 + pulse * 0.05,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 13),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [top, bottom],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _ink, width: 3),
            boxShadow: const [
              BoxShadow(color: Color(0x55000000), offset: Offset(0, 5)),
            ],
          ),
          child: Text(
            label,
            style: _text(20, color: _ink, outline: false, spacing: 2),
          ),
        ),
      ),
    );
  }
}

/// Rebuilds ~60fps with a 0..1 pulsing value.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.builder});
  final Widget Function(double t) builder;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) => widget.builder(Curves.easeInOut.transform(_c.value)),
  );
}

class MenuOverlay extends StatelessWidget {
  const MenuOverlay({super.key, required this.game});
  final DinoDashGame game;

  @override
  Widget build(BuildContext context) {
    return _Pulse(
      builder: (t) => Center(
        child: _Panel(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.rotate(
                angle: (t - 0.5) * 0.04,
                child: Text(
                  'DINO DASH',
                  style: _text(52, color: _gold, spacing: 4),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '3D ENDLESS RUNNER',
                style: _text(13, spacing: 5, outline: false),
              ),
              const SizedBox(height: 18),
              _Button(label: 'PLAY', pulse: t, onTap: game.startGame),
              const SizedBox(height: 16),
              Text('BEST  ${game.highScore}', style: _text(18, color: _gold)),
              const SizedBox(height: 12),
              Text(
                'SWIPE ◀ ▶ LANE  ·  TAP / ▲ JUMP  ·  ▼ DUCK',
                style: _text(11, weight: FontWeight.w600, outline: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HudOverlay extends StatelessWidget {
  const HudOverlay({super.key, required this.game});
  final DinoDashGame game;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Button(label: 'II', primary: false, onTap: game.togglePause),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ValueListenableBuilder<int>(
                  valueListenable: game.score,
                  builder: (_, s, _) =>
                      Text('$s m', style: _text(40, color: _cream)),
                ),
                Text(
                  'BEST ${game.highScore}',
                  style: _text(14, color: _gold, spacing: 2),
                ),
                const SizedBox(height: 6),
                _SpeedBar(game: game),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A little gauge that fills as the game speeds up.
class _SpeedBar extends StatelessWidget {
  const _SpeedBar({required this.game});
  final DinoDashGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: game.score,
      builder: (_, _, _) {
        final f = game.speedFraction;
        return Container(
          width: 130,
          height: 12,
          decoration: BoxDecoration(
            color: const Color(0x88000000),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _ink, width: 2),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: max(0.04, f),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFD95A), Color(0xFFE5452B)],
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class PauseOverlay extends StatelessWidget {
  const PauseOverlay({super.key, required this.game});
  final DinoDashGame game;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _Panel(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('PAUSED', style: _text(40, color: _gold, spacing: 4)),
            const SizedBox(height: 18),
            _Button(label: 'RESUME', onTap: game.togglePause),
            const SizedBox(height: 12),
            _Button(label: 'QUIT', primary: false, onTap: game.toMenu),
          ],
        ),
      ),
    );
  }
}

class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({super.key, required this.game});
  final DinoDashGame game;

  @override
  Widget build(BuildContext context) {
    return _Pulse(
      builder: (t) => Center(
        child: _Panel(
          padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'GAME OVER',
                style: _text(44, color: const Color(0xFFFF6B4A), spacing: 3),
              ),
              const SizedBox(height: 10),
              Text('${game.score.value} m', style: _text(48)),
              ValueListenableBuilder<bool>(
                valueListenable: game.newBest,
                builder: (_, isBest, _) => Text(
                  isBest ? '★ NEW BEST! ★' : 'BEST  ${game.highScore} m',
                  style: _text(isBest ? 20 : 16, color: _gold, spacing: 3),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Button(label: 'RETRY', pulse: t, onTap: game.startGame),
                  const SizedBox(width: 14),
                  _Button(label: 'MENU', primary: false, onTap: game.toMenu),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
