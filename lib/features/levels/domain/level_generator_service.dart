import 'dart:math';

import '../../gameplay/domain/services/hedge_manager.dart';
import '../../gameplay/domain/entities/game_state.dart';
import '../../gameplay/domain/services/puzzle_engine.dart';
import '../../gameplay/domain/services/puzzle_solver_service.dart';

class GeneratedPuzzle {
  const GeneratedPuzzle({
    required this.arrangement,
    required this.par,
    required this.seed,
  });

  final List<List<int>> arrangement;
  final int par;
  final int seed;

  /// Equal for layouts that only differ in hedge order or in which colour is which.
  String get canonicalKey => canonicalKeyOf(arrangement);

  static String canonicalKeyOf(List<List<int>> arrangement) {
    // Relabelling by first appearance depends on hedge order, so order by shape first.
    String shape(List<int> stack) =>
        [for (final c in stack) stack.indexOf(c)].join();
    final stacks = [...arrangement]
      ..sort((a, b) {
        final byShape = shape(a).compareTo(shape(b));
        return byShape != 0 ? byShape : a.join().compareTo(b.join());
      });
    final names = <int, int>{};
    return stacks
        .map(
          (s) => s.map((c) => names.putIfAbsent(c, () => names.length)).join(),
        )
        .join('|');
  }
}

/// How a starting position is found.
enum ScrambleStyle {
  /// Walk backwards from a finished garden. Solvable by construction, and gentle,
  /// because the walk tends to leave the lower sheep where they belong.
  reverseWalk,

  /// Deal a thoroughly mixed garden and keep it only if the solver finds a way
  /// through. Much deeper puzzles, used for the later tiers.
  deepDeal,
}

/// The shape of a level: everything about it except where the sheep stand.
class LevelShape {
  const LevelShape({
    required this.colors,
    required this.spareHedges,
    this.capacity = 4,
    this.longestRun = 4,
  });

  final int colors;
  final int spareHedges;
  final int capacity;

  /// Longest allowed row of equal neighbours; 1 means fully alternating.
  final int longestRun;

  int get hedgeCount => colors + spareHedges;
}

/// Builds puzzles for `tool/generate_levels.dart`. Never used during play.
///
/// The reverse moves of [ScrambleStyle.reverseWalk] are the exact inverse of
/// legal moves and exist only in this class.
class LevelGeneratorService {
  const LevelGeneratorService({
    this.solver = const PuzzleSolverService(weight: 1.2, nodeLimit: 100000),
  });

  final PuzzleSolverService solver;

  /// Null when [seed] does not lead to a good puzzle. Colours are 0 to n - 1.
  GeneratedPuzzle? generate({
    required int seed,
    required LevelShape shape,
    ScrambleStyle style = ScrambleStyle.reverseWalk,
  }) {
    final random = Random(seed);
    final stacks = switch (style) {
      ScrambleStyle.reverseWalk => _walkBack(random, shape),
      ScrambleStyle.deepDeal => _deal(random, shape),
    };
    if (stacks == null) return null;
    final result = solver.solve(
      const HedgeManager().build(stacks, shape.capacity),
    );
    if (!result.isSolved) return null;
    return GeneratedPuzzle(
      arrangement: stacks,
      par: result.moves.length,
      seed: seed,
    );
  }

  /// How unforgiving a puzzle is: the share of short careless games (a few
  /// random taps) that leave it unsolvable. 0 is kind, 1 is merciless.
  double trapRate(
    List<List<int>> arrangement,
    int capacity, {
    int games = 12,
    int taps = 4,
  }) {
    const engine = PuzzleEngine();
    const judge = PuzzleSolverService(nodeLimit: 15000, weight: 3);
    final random = Random(1);
    var lost = 0;
    for (var g = 0; g < games; g++) {
      var state = GameState(
        levelId: 0,
        hedges: const HedgeManager().build(arrangement, capacity),
      );
      for (var i = 0; i < taps; i++) {
        final moves = engine.getAvailableMoves(state);
        if (moves.isEmpty) break;
        state = engine.settle(
          engine.moveSheep(state, moves[random.nextInt(moves.length)]),
        );
      }
      if (!judge.solve(state.hedges).isSolved) lost++;
    }
    return lost / games;
  }

  List<List<int>>? _deal(Random random, LevelShape shape) {
    final capacity = shape.capacity;
    final flock = [
      for (var c = 0; c < shape.colors; c++) ...List.filled(capacity, c),
    ]..shuffle(random);
    _breakUpRuns(flock, shape, random);
    final stacks = [
      for (var i = 0; i < shape.hedgeCount; i++)
        i < shape.colors
            ? flock.sublist(i * capacity, (i + 1) * capacity)
            : <int>[],
    ];
    return _isStartPosition(stacks, shape) ? stacks : null;
  }

  /// Swaps away sheep that make a run longer than the shape allows. Plain luck
  /// would practically never deal a large garden without neighbours.
  void _breakUpRuns(List<int> flock, LevelShape shape, Random random) {
    for (var pass = 0; pass < 40; pass++) {
      var clean = true;
      var run = 1;
      for (var i = 0; i < flock.length; i++) {
        final sameHedge = i % shape.capacity != 0;
        run = sameHedge && flock[i] == flock[i - 1] ? run + 1 : 1;
        if (run > shape.longestRun) {
          final j = random.nextInt(flock.length);
          final kept = flock[i];
          flock[i] = flock[j];
          flock[j] = kept;
          clean = false;
          run = 1;
        }
      }
      if (clean) return;
    }
  }

  List<List<int>>? _walkBack(Random random, LevelShape shape) {
    final LevelShape(:capacity, :colors, :hedgeCount) = shape;
    final stacks = [
      for (var i = 0; i < hedgeCount; i++)
        i < colors ? List.filled(capacity, i, growable: true) : <int>[],
    ];
    (int, int)? previous;
    for (var step = 0; step < 600; step++) {
      final options = <(int, int, int)>[]; // from, to, weight
      for (var from = 0; from < hedgeCount; from++) {
        if (!_canLift(stacks[from])) continue;
        for (var to = 0; to < hedgeCount; to++) {
          if (previous == (to, from)) continue;
          final weight = _weight(stacks, from, to, capacity);
          if (weight > 0) options.add((from, to, weight));
        }
      }
      if (options.isEmpty) break;
      var pick = random.nextInt(options.fold(0, (sum, o) => sum + o.$3));
      final (from, to, _) = options.firstWhere((o) => (pick -= o.$3) < 0);
      stacks[to].add(stacks[from].removeLast());
      previous = (from, to);
      if (_isStartPosition(stacks, shape)) {
        return [
          ...stacks.where((s) => s.isNotEmpty).toList()..shuffle(random),
          ...stacks.where((s) => s.isEmpty),
        ];
      }
    }
    return null;
  }

  /// The inverse of "land on an empty hedge or on your own colour".
  bool _canLift(List<int> stack) =>
      stack.isNotEmpty &&
      (stack.length == 1 || stack[stack.length - 2] == stack.last);

  /// Prefers burying colours, avoids rebuilding finished stacks.
  int _weight(List<List<int>> stacks, int from, int to, int capacity) {
    if (from == to || stacks[to].length >= capacity) return 0;
    final color = stacks[from].last;
    final target = stacks[to];
    if (target.length == capacity - 1 && target.every((c) => c == color)) {
      return 0;
    }
    if (target.isEmpty) return stacks[from].length == 1 ? 0 : 2;
    return target.last == color ? 1 : 6;
  }

  /// Sheep fill exactly one hedge per colour, the rest are empty, none is
  /// finished, and no run is too long.
  bool _isStartPosition(List<List<int>> stacks, LevelShape shape) {
    for (final s in stacks) {
      if (s.isEmpty) continue;
      if (s.length < shape.capacity || s.toSet().length == 1) return false;
      var run = 1;
      for (var i = 1; i < s.length; i++) {
        run = s[i] == s[i - 1] ? run + 1 : 1;
        if (run > shape.longestRun) return false;
      }
    }
    return true;
  }
}
