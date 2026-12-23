import 'dart:math';

import '../entities/hedge.dart';
import '../entities/sheep.dart';
import 'hedge_completion_service.dart';
import 'puzzle_solver_service.dart';

/// Redistributes the sheep that are still loose. Closed hedges are left alone.
class ShuffleService {
  const ShuffleService([
    this._solver = const PuzzleSolverService(nodeLimit: 20000, weight: 3),
    this._completion = const HedgeCompletionService(),
  ]);

  final PuzzleSolverService _solver;
  final HedgeCompletionService _completion;

  /// A new solvable arrangement, or null if there is none worth offering.
  List<Hedge>? shuffle(List<Hedge> hedges, Random random) {
    final before = _layout(hedges);
    final loose = [
      for (final h in hedges)
        if (!h.isLocked) ...h.sheep,
    ];
    if (loose.map((s) => s.colorId).toSet().length < 2) return null;

    // With many colours and one spare hedge, hardly any random deal can be
    // solved. So the longer it takes, the more sheep stay with a friend.
    const attempts = 600;
    for (var attempt = 0; attempt < attempts; attempt++) {
      _mix(loose, random, pairing: attempt / attempts);
      final result = _deal(hedges, List.of(loose));
      if (result.any((h) => h.state == HedgeState.completePending)) continue;
      if (_layout(result) == before) continue;
      if (_solver.solve(result).isSolved) return result;
    }
    return null;
  }

  /// Shuffles [flock]. With probability [pairing], two sheep of one colour are
  /// kept next to each other.
  void _mix(List<Sheep> flock, Random random, {required double pairing}) {
    flock
      ..shuffle(random)
      ..sort((a, b) => a.colorId - b.colorId);
    final groups = <List<Sheep>>[];
    for (final sheep in flock) {
      final last = groups.lastOrNull;
      if (last != null &&
          last.length == 1 &&
          last.first.colorId == sheep.colorId &&
          random.nextDouble() < pairing) {
        last.add(sheep);
      } else {
        groups.add([sheep]);
      }
    }
    groups.shuffle(random);
    flock.setAll(0, groups.expand((g) => g).toList());
  }

  /// Keeps each hedge's head count, so capacities and spare room are preserved.
  List<Hedge> _deal(List<Hedge> hedges, List<Sheep> sheep) => [
    for (final h in hedges)
      if (h.isLocked)
        h
      else
        _completion.refresh(
          h.copyWith(
            sheep: [
              for (var i = 0; i < h.sheep.length; i++) sheep.removeLast(),
            ],
          ),
        ),
  ];

  String _layout(List<Hedge> hedges) =>
      hedges.map((h) => h.sheep.map((s) => s.colorId).join(',')).join('|');
}
