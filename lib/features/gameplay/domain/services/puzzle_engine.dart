import '../../../levels/domain/level_config.dart';
import '../entities/game_state.dart';
import '../entities/hedge.dart';
import '../entities/move.dart';
import 'hedge_completion_service.dart';
import 'hedge_manager.dart';
import 'move_history_manager.dart';
import 'sheep_movement_service.dart';

/// The rules of the game. Pure: state in, state out.
class PuzzleEngine {
  const PuzzleEngine({
    this.movement = const SheepMovementService(),
    this.completion = const HedgeCompletionService(),
    this.hedges = const HedgeManager(),
    this.history = const MoveHistoryManager(),
  });

  final SheepMovementService movement;
  final HedgeCompletionService completion;
  final HedgeManager hedges;
  final MoveHistoryManager history;

  GameState startLevel(LevelConfig level) {
    final board = hedges.build(level.arrangement, level.hedgeCapacity);
    return reveal(
      GameState(
        levelId: level.levelId,
        hedges: board,
        remainingSeconds: level.timeLimitSeconds,
        hidden: level.isMystery
            ? {for (final h in board) ...h.sheep.map((s) => s.id)}
            : const {},
      ),
    );
  }

  GameState restartLevel(LevelConfig level) => startLevel(level);

  /// Whether a saved game is really this level: same flock, same pens.
  bool belongsTo(GameState game, LevelConfig level) {
    String flock(Iterable<int> colors) => (colors.toList()..sort()).join(',');
    return game.levelId == level.levelId &&
        game.hedges.first.capacity == level.hedgeCapacity &&
        flock(game.hedges.expand((h) => h.sheep.map((s) => s.colorId))) ==
            flock(level.arrangement.expand((h) => h));
  }

  // --- selection -----------------------------------------------------------

  bool canSelect(GameState state, int hedgeId) {
    final hedge = state.hedge(hedgeId);
    return !hedge.isEmpty && !hedge.isLocked;
  }

  GameState selectHedge(GameState state, int hedgeId) =>
      canSelect(state, hedgeId)
      ? state.copyWith(selectedHedgeId: () => hedgeId)
      : state;

  GameState deselectHedge(GameState state) =>
      state.copyWith(selectedHedgeId: () => null);

  // --- moves ---------------------------------------------------------------

  MoveRejection? validateMove(GameState state, Move move) =>
      movement.validate(state.hedge(move.from), state.hedge(move.to));

  bool isValidMove(GameState state, Move move) =>
      validateMove(state, move) == null;

  /// How many sheep [move] carries in one tap.
  int movableCount(GameState state, Move move) => movement.movableCount(
    state.hedge(move.from),
    state.hedge(move.to),
    hidden: state.hidden,
  );

  /// Applies a valid move of the whole matching run: snapshot, both hedges,
  /// counter. The destination is locked in the same step if that completes it.
  GameState moveSheep(GameState state, Move move) {
    if (!isValidMove(state, move)) {
      throw StateError('Illegal $move: ${validateMove(state, move)}');
    }
    final (from, to) = movement.apply(
      state.hedge(move.from),
      state.hedge(move.to),
      movableCount(state, move),
    );
    return reveal(
      state.copyWith(
        hedges: hedges.replace(state.hedges, [from, to]),
        moveCount: state.moveCount + 1,
        undoHistory: history.record(state, HistoryKind.move),
        selectedHedgeId: () => null,
      ),
    );
  }

  /// Shows every sheep that is on top of its hedge or in a finished one.
  GameState reveal(GameState state) {
    if (state.hidden.isEmpty) return state;
    final seen = {
      for (final h in state.hedges)
        if (h.isLocked) ...h.sheep.map((s) => s.id) else ?h.top?.id,
    };
    return state.copyWith(hidden: state.hidden.difference(seen));
  }

  List<Move> getAvailableMoves(GameState state) => [
    for (final a in state.hedges)
      for (final b in state.hedges)
        if (movement.validate(a, b) == null) Move(a.id, b.id),
  ];

  /// No move left that changes anything: hopping a hedge's only colour into an
  /// empty hedge does not count.
  bool isStuck(GameState state) => !getAvailableMoves(state).any((m) {
    final from = state.hedge(m.from);
    return !(state.hedge(m.to).isEmpty && from.isUniform);
  });

  // --- completion ----------------------------------------------------------

  HedgeState checkHedgeState(GameState state, int hedgeId) {
    final hedge = state.hedge(hedgeId);
    return hedge.isLocked
        ? hedge.state
        : completion.stateFor(hedge.sheep, hedge.capacity);
  }

  /// completePending -> closing.
  GameState completeHedge(GameState state, int hedgeId) =>
      _update(state, completion.beginClosing(state.hedge(hedgeId)));

  /// closing -> closed, then checks whether that was the last one.
  GameState closeHedge(GameState state, int hedgeId) {
    final next = _update(state, completion.finishClosing(state.hedge(hedgeId)));
    return next.copyWith(isCompleted: checkLevelCompletion(next));
  }

  bool checkLevelCompletion(GameState state) => hedges.isSolved(state.hedges);

  // --- undo and power-ups --------------------------------------------------

  GameState undoMove(GameState state) =>
      state.canUndo ? reveal(history.undo(state)) : state;

  GameState addHedge(GameState state) => state.copyWith(
    hedges: hedges.addEmpty(state.hedges),
    undoHistory: history.record(state, HistoryKind.addHedge),
    selectedHedgeId: () => null,
  );

  /// Puts a board made by [ShuffleService] into play.
  GameState applyShuffle(GameState state, List<Hedge> shuffled) => reveal(
    state.copyWith(
      hedges: shuffled,
      undoHistory: history.record(state, HistoryKind.shuffle),
      selectedHedgeId: () => null,
    ),
  );

  /// The state to write to disk, or to resume from: no animation in progress.
  GameState settle(GameState state) {
    final settled = state.copyWith(
      hedges: hedges.settle(state.hedges),
      selectedHedgeId: () => null,
      isAnimating: false,
      isPaused: false,
    );
    return settled.copyWith(isCompleted: checkLevelCompletion(settled));
  }

  GameState _update(GameState state, Hedge hedge) =>
      state.copyWith(hedges: hedges.replace(state.hedges, [hedge]));
}
