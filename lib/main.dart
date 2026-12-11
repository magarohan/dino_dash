import 'package:flame/game.dart';
import 'package:flame_3d/graphics.dart';
import 'package:flutter/widgets.dart';

import 'game/dino_dash_game.dart';
import 'ui/overlays.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GpuBackend.initialize();
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: GameWidget<DinoDashGame>.controlled(
        gameFactory: DinoDashGame.new,
        overlayBuilderMap: {
          DinoDashGame.menuOverlay: (_, game) => MenuOverlay(game: game),
          DinoDashGame.hudOverlay: (_, game) => HudOverlay(game: game),
          DinoDashGame.pauseOverlay: (_, game) => PauseOverlay(game: game),
          DinoDashGame.gameOverOverlay: (_, game) =>
              GameOverOverlay(game: game),
        },
        initialActiveOverlays: const [DinoDashGame.menuOverlay],
      ),
    ),
  );
}
