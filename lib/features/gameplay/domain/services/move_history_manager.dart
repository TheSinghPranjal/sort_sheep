import '../entities/game_state.dart';
import 'hedge_manager.dart';

/// Records settled snapshots and swaps them back in.
class MoveHistoryManager {
  const MoveHistoryManager([this._hedges = const HedgeManager()]);

  final HedgeManager _hedges;

  List<HistoryEntry> record(GameState state, HistoryKind kind) => [
    ...state.undoHistory,
    HistoryEntry(
      kind: kind,
      hedges: _hedges.settle(state.hedges),
      moveCount: state.moveCount,
    ),
  ];

  GameState undo(GameState state) {
    final last = state.undoHistory.last;
    return state.copyWith(
      hedges: last.hedges,
      moveCount: last.moveCount,
      undoHistory: state.undoHistory.sublist(0, state.undoHistory.length - 1),
      selectedHedgeId: () => null,
    );
  }
}
