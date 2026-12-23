// Writes assets/data/levels/levels.json. Usage: dart run tool/generate_levels.dart
//
// tool/level_blueprint.csv says what each level should be like: colours, spare
// hedges, height, mystery, timer, and how long and how unforgiving it should be.
// For each level this deals many boards of that shape, keeps the solvable ones and
// picks the closest match. Seeds are fixed, so the result is reproducible.
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:sort_sheep/features/gameplay/domain/services/hedge_manager.dart';
import 'package:sort_sheep/features/gameplay/domain/services/puzzle_engine.dart';
import 'package:sort_sheep/features/levels/domain/level_config.dart';
import 'package:sort_sheep/features/levels/domain/level_generator_service.dart';
import 'package:sort_sheep/features/sheep/domain/wool.dart';

const generator = LevelGeneratorService();

/// Hand-made openings for the interactive tutorial (0 pink, 1 yellow, 2 blue).
const tutorial = [
  [
    [0, 0, 0, 1],
    [1, 1, 1, 0],
    <int>[],
  ],
  [
    [0, 0, 1, 1],
    [1, 1, 0, 0],
    <int>[],
  ],
  [
    [0, 0, 0, 2],
    [2, 2, 2, 1],
    [1, 1, 1, 0],
    <int>[],
  ],
];

class Blueprint {
  Blueprint(String csvLine) : this._(csvLine.split(','));

  Blueprint._(List<String> f)
    : level = int.parse(f[0]),
      shape = LevelShape(
        colors: int.parse(f[1]),
        spareHedges: int.parse(f[2]),
        capacity: int.parse(f[3]),
        longestRun: int.parse(f[4]),
      ),
      isMystery = f[5] == '1',
      isTimed = f[6] == '1',
      par = int.parse(f[7]),
      trap = double.parse(f[8]);

  final int level;
  final LevelShape shape;
  final bool isMystery, isTimed;
  final int par;
  final double trap;
}

LevelConfig build(Blueprint plan, int round) {
  if (plan.level <= tutorial.length) {
    final stacks = tutorial[plan.level - 1];
    final par = generator.solver
        .solve(const HedgeManager().build(stacks, 4))
        .moves
        .length;
    return LevelConfig(levelId: plan.level, arrangement: stacks, par: par);
  }
  final base = (plan.level * 100 + round) * 100000;
  GeneratedPuzzle? best;
  var bestMiss = double.infinity;
  var found = 0;
  for (var i = 0; i < 60000 && found < 14; i++) {
    final puzzle = generator.generate(
      seed: base + i,
      shape: plan.shape,
      // Early levels may be gentle reverse walks; later ones are well mixed.
      style: plan.level <= 20 && i.isOdd
          ? ScrambleStyle.reverseWalk
          : ScrambleStyle.deepDeal,
    );
    if (puzzle == null) continue;
    found++;
    final trap = generator.trapRate(puzzle.arrangement, plan.shape.capacity);
    // Being too easy counts double.
    double miss(double off) => off < 0 ? -2 * off : off;
    final total =
        miss((puzzle.par - plan.par) / plan.par * 4) + miss(trap - plan.trap);
    if (total < bestMiss) {
      bestMiss = total;
      best = puzzle;
    }
  }
  if (best == null) throw StateError('Nothing found for level ${plan.level}');

  final colors = pickColors(plan.shape.colors, Random(plan.level));
  final arrangement = [
    for (final stack in best.arrangement) [for (final c in stack) colors[c]],
  ];
  return LevelConfig(
    levelId: plan.level,
    arrangement: arrangement,
    par: best.par,
    hedgeCapacity: plan.shape.capacity,
    isMystery: plan.isMystery,
    timeLimitSeconds: plan.isTimed
        ? timeLimit(arrangement, plan.shape.capacity)
        : null,
  );
}

/// Relaxed: a minute, plus five seconds per sheep that has to move, in whole tens.
int timeLimit(List<List<int>> arrangement, int capacity) {
  const engine = PuzzleEngine();
  var state = engine.startLevel(
    LevelConfig(
      levelId: 0,
      arrangement: arrangement,
      par: 0,
      hedgeCapacity: capacity,
    ),
  );
  var hops = 0;
  for (final move in generator.solver.solve(state.hedges).moves) {
    hops += engine.movableCount(state, move);
    state = engine.settle(engine.moveSheep(state, move));
  }
  return ((hops * 5 + 60) / 10).ceil() * 10;
}

/// Similar wools are kept apart until a level needs nearly all of them.
List<int> pickColors(int count, Random random) {
  const similar = [
    (Wool.pink, Wool.red),
    (Wool.purple, Wool.lavender),
    (Wool.white, Wool.lavender),
    (Wool.white, Wool.grey),
    (Wool.red, Wool.chocolate),
    (Wool.blue, Wool.cyan),
    (Wool.navy, Wool.purple),
    (Wool.orange, Wool.chocolate),
  ];
  var best = <int>[];
  var fewest = 99;
  for (var i = 0; i < 300 && fewest > 0; i++) {
    final picked = (List.generate(
      Wool.values.length,
      (i) => i,
    )..shuffle(random)).take(count).toList();
    final clashes = similar
        .where(
          (p) => picked.contains(p.$1.index) && picked.contains(p.$2.index),
        )
        .length;
    if (clashes < fewest) {
      fewest = clashes;
      best = picked;
    }
  }
  return best;
}

Future<void> main() async {
  final plans = [
    for (final line in File(
      'tool/level_blueprint.csv',
    ).readAsLinesSync().skip(1))
      Blueprint(line),
  ];
  final levels = List<LevelConfig?>.filled(plans.length, null);
  final watch = Stopwatch()..start();
  var next = 0;
  // One worker per core, each taking the next level that is not started yet.
  await Future.wait([
    for (var w = 0; w < Platform.numberOfProcessors; w++)
      () async {
        while (next < plans.length) {
          final i = next++;
          levels[i] = await _inBackground(plans[i], 0);
          if ((i + 1) % 100 == 0) {
            print('${i + 1} levels, ${watch.elapsed.inSeconds}s');
          }
        }
      }(),
  ]);

  final used = <String>{};
  for (var i = 0; i < plans.length; i++) {
    for (
      var round = 1;
      !used.add(GeneratedPuzzle.canonicalKeyOf(levels[i]!.arrangement));
      round++
    ) {
      print('level ${i + 1} repeats an earlier one, drawing again');
      levels[i] = build(plans[i], round);
    }
  }
  final lines = levels.map((l) => jsonEncode(l!.toEntry())).join(',\n');
  File(
    'assets/data/levels/levels.json',
  ).writeAsStringSync('{"version":2,"levels":[\n$lines\n]}\n');
}

Future<LevelConfig> _inBackground(Blueprint plan, int round) =>
    Isolate.run(() => build(plan, round));
