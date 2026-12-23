import 'package:flutter/material.dart';

import '../features/gameplay/presentation/screens/game_screen.dart';
import '../features/garden/presentation/garden_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/levels/presentation/level_map_screen.dart';

abstract final class Routes {
  static const home = '/';
  static const levels = '/levels';
  static const garden = '/garden';

  /// Argument: the level id.
  static const game = '/game';

  static Route<void> onGenerate(RouteSettings settings) {
    final Widget screen = switch (settings.name) {
      levels => const LevelMapScreen(),
      garden => const GardenScreen(),
      game => GameScreen(levelId: settings.arguments! as int),
      _ => const HomeScreen(),
    };
    return PageRouteBuilder(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) => screen,
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }
}
