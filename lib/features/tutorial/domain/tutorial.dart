import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/json_store.dart';
import '../../gameplay/domain/entities/game_state.dart';
import '../../gameplay/domain/entities/hedge.dart';
import '../../gameplay/domain/entities/move.dart';
import '../../gameplay/domain/services/puzzle_engine.dart';
import '../../gameplay/domain/services/puzzle_solver_service.dart';

const tutorialLevels = {1, 2, 3};

final tutorialProvider = NotifierProvider<TutorialController, Set<int>>(
  TutorialController.new,
);

/// Tutorial levels already finished or skipped.
class TutorialController extends Notifier<Set<int>> {
  static const _key = 'tutorial';

  @override
  Set<int> build() =>
      ref
          .read(jsonStoreProvider)
          .read(_key, (j) => {for (final l in j['done'] as List) l as int}) ??
      const {};

  bool isActive(int level) =>
      tutorialLevels.contains(level) && !state.contains(level);

  void complete(int level) {
    if (isActive(level)) _set({...state, level});
  }

  void skipAll() => _set(tutorialLevels);

  void _set(Set<int> done) {
    state = done;
    ref.read(jsonStoreProvider).write(_key, {'done': done.toList()});
  }
}

/// What to say and show at one moment of the tutorial.
class TutorialStep {
  const TutorialStep(this.text, {this.pointAt, this.marks = const {}});

  final String text;

  /// Hedge the hand points at.
  final int? pointAt;

  /// Hedge id to "may the sheep in hand go here?".
  final Map<int, bool> marks;
}

/// Works out the current step from the board alone, so the player may wander off
/// script and the hand still points somewhere useful.
class TutorialGuide {
  const TutorialGuide([
    this._engine = const PuzzleEngine(),
    this._solver = const PuzzleSolverService(weight: 1, nodeLimit: 5000),
  ]);

  final PuzzleEngine _engine;
  final PuzzleSolverService _solver;

  TutorialStep? stepFor(GameState state) {
    if (state.isCompleted) return null;
    if (!state.isSettled) return TutorialStep(_textWhileMoving(state));

    final solution = _solver.solve(state.hedges);
    if (!solution.isSolved) {
      return const TutorialStep('Oops, a dead end! Tap Undo to step back.');
    }
    final next = solution.moves.first;
    final selected = state.selectedHedgeId;
    if (selected == null) {
      return TutorialStep(_textForPickUp(state), pointAt: next.from);
    }

    final marks = {
      if (state.levelId == 2)
        for (final h in state.hedges)
          if (h.id != selected && !h.isLocked)
            h.id: _engine.isValidMove(state, Move(selected, h.id)),
    };
    final target = _bestTarget(state, selected, solution.moves.length);
    return TutorialStep(
      _textForDrop(state, target == null ? null : state.hedge(target)),
      pointAt: target ?? next.from,
      marks: marks,
    );
  }

  /// Where the sheep in hand should go, if moving it is as good as any other
  /// start. Several openings can be equally short, and all of them are welcome.
  int? _bestTarget(GameState state, int selected, int shortest) {
    for (final move in _engine.getAvailableMoves(state)) {
      if (move.from != selected) continue;
      final rest = _solver.solve(
        _engine.settle(_engine.moveSheep(state, move)).hedges,
      );
      if (rest.isSolved && rest.moves.length < shortest) return move.to;
    }
    return null;
  }

  String _textForPickUp(GameState s) => switch (s.levelId) {
    1 => 'Tap a hedge to pick up the top sheep.',
    2 => 'Matching neighbors hop together!',
    _ when s.hedges.any((h) => h.state == HedgeState.closed) =>
      'Safe and snug! Now tuck in the others.',
    _ => 'Fill a hedge with four matching sheep to close it!',
  };

  String _textForDrop(GameState s, Hedge? target) => switch (s.levelId) {
    _ when target == null => 'Let\'s pick up this one instead.',
    1 when target.isEmpty => 'Move it to another empty hedge.',
    1 => 'Now hop it over to its matching friends.',
    2 => 'Green check: good spot. Red cross: no match!',
    _ => 'Fill a hedge with four matching sheep to close it!',
  };

  String _textWhileMoving(GameState s) =>
      s.hedges.any((h) => h.state.isTransitional)
      ? 'Hooray! The gate swings shut.'
      : _textForPickUp(s);
}
