import '../entities/hedge.dart';
import '../entities/sheep.dart';

/// The hedge state machine, and the only place that decides a hedge is complete.
class HedgeCompletionService {
  const HedgeCompletionService();

  bool isComplete(List<Sheep> sheep, int capacity) =>
      sheep.length == capacity &&
      sheep.every((s) => s.colorId == sheep.first.colorId);

  /// The state an untouched hedge with these contents should be in.
  HedgeState stateFor(List<Sheep> sheep, int capacity) {
    if (sheep.isEmpty) return HedgeState.empty;
    if (isComplete(sheep, capacity)) return HedgeState.completePending;
    return sheep.length < capacity
        ? HedgeState.partiallyFilled
        : HedgeState.open;
  }

  Hedge refresh(Hedge hedge) =>
      hedge.copyWith(state: stateFor(hedge.sheep, hedge.capacity));

  Hedge beginClosing(Hedge hedge) => hedge.state == HedgeState.completePending
      ? hedge.copyWith(state: HedgeState.closing)
      : hedge;

  Hedge finishClosing(Hedge hedge) => hedge.state == HedgeState.closing
      ? hedge.copyWith(state: HedgeState.closed)
      : hedge;

  /// Skips any animation that was still running.
  Hedge settle(Hedge hedge) => hedge.state.isTransitional
      ? hedge.copyWith(state: HedgeState.closed)
      : hedge;
}
