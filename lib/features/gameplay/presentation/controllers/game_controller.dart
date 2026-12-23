import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/audio/audio_manager.dart';
import '../../../../core/storage/json_store.dart';
import '../../../levels/domain/level_config.dart';
import '../../../levels/domain/level_progress_service.dart';
import '../../../powerups/domain/power_up.dart';
import '../../../powerups/domain/power_up_manager.dart';
import '../../../rewards/domain/reward_calculator.dart';
import '../../../tutorial/domain/tutorial.dart';
import '../../data/save_game_manager.dart';
import '../../domain/entities/game_state.dart';
import '../../domain/entities/hedge.dart';
import '../../domain/entities/move.dart';
import '../../domain/repositories/saved_game_repository.dart';
import '../../domain/services/puzzle_engine.dart';
import '../../domain/services/puzzle_solver_service.dart';
import '../../domain/services/shuffle_service.dart';
import 'game_clock.dart';
import 'game_view_state.dart';

final puzzleEngineProvider = Provider((ref) => const PuzzleEngine());

final savedGameRepositoryProvider = Provider<SavedGameRepository>(
  (ref) => SaveGameManager(ref.watch(jsonStoreProvider)),
);

/// Level of the unfinished puzzle, if any. Kept in step by [GameController].
final savedLevelProvider = StateProvider<int?>(
  (ref) => ref.read(savedGameRepositoryProvider).load()?.levelId,
);

typedef SolverRunner = Future<SolveResult> Function(List<Hedge> hedges);

SolveResult _solve(List<Hedge> hedges) =>
    const PuzzleSolverService().solve(hedges);

/// Runs the hint solver off the UI thread.
final solverRunnerProvider = Provider<SolverRunner>(
  (ref) =>
      (hedges) => compute(_solve, hedges),
);

typedef ShuffleRunner = Future<List<Hedge>?> Function(List<Hedge> hedges);

List<Hedge>? _shuffle(List<Hedge> hedges) =>
    const ShuffleService().shuffle(hedges, Random());

/// Finds a solvable shuffle off the UI thread.
final shuffleRunnerProvider = Provider<ShuffleRunner>(
  (ref) =>
      (hedges) => compute(_shuffle, hedges),
);

/// One controller per open level, keyed by level id.
final gameControllerProvider = NotifierProvider.autoDispose
    .family<GameController, GameViewState, int>(GameController.new);

/// Runs a level: turns taps into engine calls, saves, and times the animations.
///
/// The engine result is committed and saved first; only then is it animated.
class GameController extends AutoDisposeFamilyNotifier<GameViewState, int> {
  static const maxExtraHedges = 2;

  late PuzzleEngine _engine;
  late SavedGameRepository _saves;
  late AudioManager _audio;
  late LevelConfig _level;
  final _random = Random();

  /// Bumped whenever the board is replaced, so pending continuations go stale.
  var _epoch = 0;
  var _isDisposed = false;
  Timer? _sunset;
  final _pauseReasons = <String>{};

  @override
  GameViewState build(int arg) {
    _engine = ref.read(puzzleEngineProvider);
    _saves = ref.read(savedGameRepositoryProvider);
    _audio = ref.read(audioManagerProvider);
    _level = ref.read(levelRepositoryProvider).level(arg);
    _isDisposed = false;
    ref.onDispose(() {
      _isDisposed = true;
      _epoch++;
      _sunset?.cancel();
    });
    _pauseReasons.clear();

    final saved = _saves.load();
    final game = saved != null && _engine.belongsTo(saved, _level)
        ? _engine.settle(saved)
        : _engine.startLevel(_level);
    if (game.remainingSeconds != null) {
      _sunset?.cancel();
      _sunset = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    }
    // The app was closed between the last hop and the win card.
    if (game.isCompleted) Future.microtask(() => _finishLevel(_epoch));
    return GameViewState(level: _level, game: game);
  }

  GameState get _game => state.game;

  /// Every sheep is home, even if a gate is still swinging.
  bool get _isSorted => _game.hedges.every((h) => h.isEmpty || h.isLocked);
  bool get _isFinished => _isSorted || _game.isTimeUp || state.win != null;

  bool isAvailable(PowerUp p) => _level.availablePowerUps.contains(p);

  // --- taps ----------------------------------------------------------------

  void tapHedge(int id) {
    if (_isFinished || _game.isPaused) return;
    // Fast players: whoever is in the air lands now, then the tap counts.
    _land();
    if (_isFinished) return;
    if (state.hint != null) state = state.copyWith(hint: () => null);

    final selected = _game.selectedHedgeId;
    if (selected == null) {
      _select(id);
    } else if (selected == id) {
      _audio.haptic(Haptic.selection);
      _setGame(_engine.deselectHedge(_game));
    } else {
      final move = Move(selected, id);
      _engine.isValidMove(_game, move) ? _play(move) : _refuse(id);
    }
  }

  void _select(int id) {
    if (!_engine.canSelect(_game, id)) return;
    _audio.haptic(Haptic.selection);
    _audio.play(_random.nextInt(4) == 0 ? Sfx.bleat : Sfx.rustle);
    _setGame(_engine.selectHedge(_game, id));
  }

  /// Shakes the hedge. If it has sheep to offer, its top one is raised instead;
  /// otherwise the sheep in hand stays there.
  void _refuse(int id) {
    _audio.play(Sfx.invalid);
    _audio.haptic(Haptic.invalid);
    state = state.copyWith(
      game: _engine.selectHedge(_game, id),
      shake: () => ShakeEvent(id),
    );
  }

  void _play(Move move) {
    final before = _game;
    final count = _engine.movableCount(before, move);
    final source = before.hedge(move.from).sheep;
    final next = _engine.moveSheep(before, move);
    _save(next);
    _fly(
      next,
      HopTransition(
        sheep: source.reversed.take(count).toList(),
        move: move,
        fromTopSlot: source.length - 1,
        toFirstSlot: before.hedge(move.to).sheep.length,
        capacity: _level.hedgeCapacity,
      ),
    );
    _audio.play(Sfx.hop);
  }

  /// Shows [game], with the sheep of [hop] still on their way.
  void _fly(GameState game, HopTransition hop) {
    state = state.copyWith(
      game: game.copyWith(isAnimating: true),
      hop: () => hop,
    );
    unawaited(
      _clock.wait(hop.duration).then((_) {
        if (!_isDisposed && identical(state.hop, hop)) _land();
      }),
    );
  }

  /// Ends the current flight, on time or early. Does nothing without one.
  void _land() {
    final hop = state.hop;
    if (hop == null) return;
    _audio.play(Sfx.land);
    _audio.haptic(Haptic.move);
    state = state.copyWith(
      game: _game.copyWith(isAnimating: false),
      hop: () => null,
    );
    if (_game.hedge(hop.move.to).state == HedgeState.completePending) {
      unawaited(_close(hop.move.to));
    } else if (_engine.isStuck(_game)) {
      _say('No more moves here. Try Undo!');
    }
  }

  Future<void> _close(int hedgeId) async {
    final epoch = _epoch;
    _setGame(_engine.completeHedge(_game, hedgeId));
    _audio.play(Sfx.gateClose);
    _audio.haptic(Haptic.hedgeComplete);

    await _clock.wait(GameTimings.close);
    if (epoch != _epoch) return;

    _audio.play(Sfx.bloom);
    _setGame(_engine.closeHedge(_game, hedgeId));
    if (_game.isCompleted) await _finishLevel(epoch);
  }

  // --- winning -------------------------------------------------------------

  Future<void> _finishLevel(int epoch) async {
    if (epoch != _epoch) return;
    final progress = ref.read(levelProgressProvider.notifier);
    final wallet = ref.read(powerUpManagerProvider.notifier);
    final id = _level.levelId;
    final old = ref.read(levelProgressProvider).records[id];
    final reward = const RewardCalculator().rewardFor(
      _level,
      _game.moveCount,
      previousStars: old?.stars ?? 0,
      hadBell: old?.bell ?? false,
    );
    final gift = old == null && id % 10 == 0;

    // Rewards are banked before the celebration, and the save slot is freed with them.
    progress.recordWin(
      id,
      stars: reward.stars,
      moves: _game.moveCount,
      bell: reward.earnedBell,
    );
    wallet.earn(reward.coins);
    if (gift) PowerUp.values.where((p) => !p.isUnlimited).forEach(wallet.grant);
    ref.read(tutorialProvider.notifier).complete(id);
    _forgetSave();

    final summary = WinSummary(
      moves: _game.moveCount,
      reward: reward,
      bestMoves: ref.read(levelProgressProvider).records[id]!.bestMoves,
      gift: gift,
    );
    _audio.play(Sfx.win);
    _audio.haptic(Haptic.puzzleComplete);

    await _clock.wait(GameTimings.beforeWinCard);
    if (epoch != _epoch) return;
    state = state.copyWith(win: () => summary);
  }

  // --- tools ---------------------------------------------------------------

  bool get _toolsReady => _game.isSettled && !_isFinished && !_game.isPaused;

  void undo() {
    if (!_game.isPaused) _land();
    if (!_toolsReady || !_game.canUndo) return;
    final refund = switch (_game.undoHistory.last.kind) {
      HistoryKind.move => null,
      HistoryKind.addHedge => PowerUp.addHedge,
      HistoryKind.shuffle => PowerUp.shuffle,
    };
    final before = _game;
    final after = _engine.undoMove(before);
    _replaceBoard(after);
    if (refund != null) ref.read(powerUpManagerProvider.notifier).grant(refund);

    final reopened = before.hedges.any(
      (h) =>
          h.isLocked &&
          !(after.hedges.length < before.hedges.length) &&
          !after.hedge(h.id).isLocked,
    );
    _audio.play(reopened ? Sfx.gateOpen : Sfx.hop);
    if (refund == null) _fly(after, _wayBack(before, after));
  }

  /// The flight that takes a move back.
  HopTransition _wayBack(GameState before, GameState after) {
    final from = before.hedges.firstWhere(
      (h) => h.sheep.length > after.hedge(h.id).sheep.length,
    );
    final to = before.hedges.firstWhere(
      (h) => h.sheep.length < after.hedge(h.id).sheep.length,
    );
    final count = from.sheep.length - after.hedge(from.id).sheep.length;
    return HopTransition(
      sheep: from.sheep.reversed.take(count).toList(),
      move: Move(from.id, to.id),
      fromTopSlot: from.sheep.length - 1,
      toFirstSlot: to.sheep.length,
      capacity: _level.hedgeCapacity,
      isRaised: false,
    );
  }

  void restart() {
    if (_isSorted) return;
    _replaceBoard(_engine.restartLevel(_level));
    _audio.play(Sfx.rustle);
  }

  /// Highlights the next move of a real solution. Charged only if there is one.
  Future<void> hint() async {
    if (!_toolsReady || state.isThinking || state.hint != null) return;
    if (!ref.read(powerUpManagerProvider).canUse(PowerUp.hint)) {
      return _say('Not enough coins for a hint yet.');
    }
    final asked = _game;
    final epoch = _epoch;
    state = state.copyWith(isThinking: true);
    final result = await ref.read(solverRunnerProvider)(asked.hedges);
    if (epoch != _epoch) return;
    state = state.copyWith(isThinking: false);
    if (!identical(asked.hedges, _game.hedges)) return; // the player moved on

    if (!result.isSolved) {
      return _say('This path is a dead end. Try Undo!');
    }
    ref.read(powerUpManagerProvider.notifier).consume(PowerUp.hint);
    _audio.play(Sfx.bloom);
    state = state.copyWith(
      game: _engine.deselectHedge(_game),
      hint: () => result.moves.first,
    );
  }

  void addHedge() {
    if (!_toolsReady) return;
    if (_game.hedges.length >= _level.hedgeCount + maxExtraHedges) {
      return _say('There is no room for another hedge.');
    }
    if (!ref.read(powerUpManagerProvider.notifier).consume(PowerUp.addHedge)) {
      return _say('Not enough coins for a new hedge yet.');
    }
    _replaceBoard(_engine.addHedge(_game));
    _audio.play(Sfx.rustle);
  }

  Future<void> shuffle() async {
    if (!_toolsReady || state.isThinking) return;
    if (!ref.read(powerUpManagerProvider).canUse(PowerUp.shuffle)) {
      return _say('Not enough coins for a shuffle yet.');
    }
    final asked = _game;
    final epoch = _epoch;
    state = state.copyWith(isThinking: true);
    final shuffled = await ref.read(shuffleRunnerProvider)(asked.hedges);
    if (epoch != _epoch) return;
    state = state.copyWith(isThinking: false);
    if (!identical(asked.hedges, _game.hedges)) return; // the player moved on

    if (shuffled == null) return _say('These sheep are happy where they are.');
    ref.read(powerUpManagerProvider.notifier).consume(PowerUp.shuffle);
    _replaceBoard(_engine.applyShuffle(_game, shuffled));
    _audio.play(Sfx.bleat);
  }

  // --- time ----------------------------------------------------------------

  /// The game runs only while nobody has a [reason] to hold it.
  void setPaused(String reason, bool paused) {
    paused ? _pauseReasons.add(reason) : _pauseReasons.remove(reason);
    final hold = _pauseReasons.isNotEmpty;
    if (hold == _game.isPaused) return;
    _setGame(_game.copyWith(isPaused: hold));
    if (hold && _game.remainingSeconds != null && !_isFinished) _save(_game);
  }

  /// One second of a timed level.
  void tick() {
    final left = _game.remainingSeconds;
    if (left == null || _game.isPaused || _isFinished) return;
    _setGame(_game.copyWith(remainingSeconds: left - 1));
    if (_game.isTimeUp) {
      _land();
      _audio.play(Sfx.invalid);
      _forgetSave();
    }
  }

  // --- plumbing ------------------------------------------------------------

  GameClock get _clock => ref.read(gameClockProvider);

  void _setGame(GameState game) => state = state.copyWith(game: game);

  /// Swaps in another board and abandons whatever was animating on the old one.
  void _replaceBoard(GameState game) {
    _epoch++;
    state = GameViewState(level: _level, game: game);
    _save(game);
  }

  void _save(GameState game) {
    unawaited(_saves.save(game));
    ref.read(savedLevelProvider.notifier).state = game.levelId;
  }

  void _forgetSave() {
    unawaited(_saves.clear());
    ref.read(savedLevelProvider.notifier).state = null;
  }

  void _say(String text) =>
      state = state.copyWith(message: () => GameMessage(text));
}
