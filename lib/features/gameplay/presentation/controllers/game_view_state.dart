import '../../../levels/domain/level_config.dart';
import '../../../rewards/domain/reward_calculator.dart';
import '../../domain/entities/game_state.dart';
import '../../domain/entities/move.dart';
import '../../domain/entities/sheep.dart';
import 'game_clock.dart';

/// Sheep in flight. The board state already has them at their destination.
class HopTransition {
  const HopTransition({
    required this.sheep,
    required this.move,
    required this.fromTopSlot,
    required this.toFirstSlot,
    required this.capacity,
    this.isRaised = true,
  });

  /// In travelling order: the topmost sheep of the old hedge leads.
  final List<Sheep> sheep;
  final Move move;

  /// Slot the leader left; each follower comes from one slot lower.
  final int fromTopSlot;

  /// Slot the leader lands in; each follower lands one slot higher.
  final int toFirstSlot;
  final int capacity;

  /// The leader was already lifted out of the hedge. False when undoing.
  final bool isRaised;

  Set<int> get sheepIds => {for (final s in sheep) s.id};

  Duration get _each =>
      GameTimings.hop + GameTimings.hopPerExtraSlot * (capacity - 4);

  Duration get duration => _each + GameTimings.follow * (sheep.length - 1);

  /// How far sheep number [index] has got after [elapsed], from 0 to 1.
  double progressOf(int index, Duration elapsed) {
    final own = elapsed - GameTimings.follow * index;
    return (own.inMicroseconds / _each.inMicroseconds).clamp(0, 1);
  }
}

/// Something that happens once. A new instance means "again", even if equal.
class ShakeEvent {
  ShakeEvent(this.hedgeId);
  final int hedgeId;
}

class GameMessage {
  GameMessage(this.text);
  final String text;
}

class WinSummary {
  const WinSummary({
    required this.moves,
    required this.reward,
    required this.bestMoves,
    required this.gift,
  });

  final int moves;
  final LevelReward reward;
  final int bestMoves;

  /// Every tenth level first cleared tops up the power-ups.
  final bool gift;
}

/// The game plus what is only true for a moment on screen.
class GameViewState {
  const GameViewState({
    required this.level,
    required this.game,
    this.hop,
    this.shake,
    this.hint,
    this.message,
    this.isThinking = false,
    this.win,
  });

  final LevelConfig level;
  final GameState game;
  final HopTransition? hop;
  final ShakeEvent? shake;
  final Move? hint;
  final GameMessage? message;

  /// The solver is busy with a hint or a shuffle.
  final bool isThinking;
  final WinSummary? win;

  GameViewState copyWith({
    GameState? game,
    HopTransition? Function()? hop,
    ShakeEvent? Function()? shake,
    Move? Function()? hint,
    GameMessage? Function()? message,
    bool? isThinking,
    WinSummary? Function()? win,
  }) => GameViewState(
    level: level,
    game: game ?? this.game,
    hop: hop != null ? hop() : this.hop,
    shake: shake != null ? shake() : this.shake,
    hint: hint != null ? hint() : this.hint,
    message: message != null ? message() : this.message,
    isThinking: isThinking ?? this.isThinking,
    win: win != null ? win() : this.win,
  );
}
