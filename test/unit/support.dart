import 'dart:io';

import 'package:sort_sheep/features/gameplay/domain/entities/game_state.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/move.dart';
import 'package:sort_sheep/features/gameplay/domain/services/hedge_manager.dart';
import 'package:sort_sheep/features/gameplay/domain/services/puzzle_engine.dart';
import 'package:sort_sheep/features/levels/data/asset_level_repository.dart';

const engine = PuzzleEngine();

/// A board written as strings of colour digits, bottom to top.
GameState board(List<String> stacks, {int levelId = 1}) => GameState(
  levelId: levelId,
  hedges: const HedgeManager().build([
    for (final s in stacks)
      [
        for (final c in s.split(''))
          if (c.isNotEmpty) int.parse(c, radix: 36),
      ],
  ], 4),
);

List<String> layout(GameState s) => [
  for (final h in s.hedges) h.sheep.map((e) => e.colorId).join(),
];

/// A move with all its animations played to the end.
GameState play(GameState s, int from, int to) {
  final moved = engine.moveSheep(s, Move(from, to));
  return engine.closeHedge(engine.completeHedge(moved, to), to);
}

AssetLevelRepository loadLevels() => AssetLevelRepository.fromJsonString(
  File(AssetLevelRepository.path).readAsStringSync(),
);
