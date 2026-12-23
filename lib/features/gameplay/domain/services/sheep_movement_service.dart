import 'dart:math';

import '../entities/hedge.dart';
import '../entities/move.dart';
import 'hedge_completion_service.dart';

/// Validates and applies moves. Every rule about who may go where is here.
class SheepMovementService {
  const SheepMovementService([
    this._completion = const HedgeCompletionService(),
  ]);

  final HedgeCompletionService _completion;

  /// Null when the top sheep of [from] may move to [to].
  MoveRejection? validate(Hedge from, Hedge to) {
    if (from.id == to.id) return MoveRejection.sameHedge;
    if (from.isEmpty) return MoveRejection.sourceEmpty;
    if (from.isLocked) return MoveRejection.sourceLocked;
    if (to.isLocked) return MoveRejection.destinationLocked;
    if (to.isFull) return MoveRejection.destinationFull;
    if (!to.isEmpty && to.top!.colorId != from.top!.colorId) {
      return MoveRejection.colorMismatch;
    }
    return null;
  }

  /// How many sheep one tap carries: the run of one colour on top of [from], as
  /// far as it fits. A sheep in [hidden] stays put, because the player cannot
  /// know it belongs to the run. Zero for an illegal move.
  int movableCount(Hedge from, Hedge to, {Set<int> hidden = const {}}) {
    if (validate(from, to) != null) return 0;
    final stack = from.sheep;
    final color = stack.last.colorId;
    var run = 1;
    while (run < stack.length) {
      final next = stack[stack.length - 1 - run];
      if (next.colorId != color || hidden.contains(next.id)) break;
      run++;
    }
    return min(run, to.capacity - to.sheep.length);
  }

  /// Both hedges after moving [count] sheep, one by one. Call only with a legal move.
  (Hedge, Hedge) apply(Hedge from, Hedge to, int count) {
    assert(count > 0 && validate(from, to) == null);
    final cut = from.sheep.length - count;
    return (
      _completion.refresh(from.copyWith(sheep: from.sheep.sublist(0, cut))),
      _completion.refresh(
        to.copyWith(sheep: [...to.sheep, ...from.sheep.sublist(cut).reversed]),
      ),
    );
  }
}
