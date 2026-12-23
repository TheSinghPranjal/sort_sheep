import 'hedge.dart';

enum HistoryKind { move, addHedge, shuffle }

/// The settled board as it was just before an action.
class HistoryEntry {
  HistoryEntry({
    required this.kind,
    required List<Hedge> hedges,
    required this.moveCount,
  }) : hedges = List.unmodifiable(hedges);

  final HistoryKind kind;
  final List<Hedge> hedges;
  final int moveCount;
}

class GameState {
  GameState({
    required this.levelId,
    required List<Hedge> hedges,
    this.selectedHedgeId,
    this.moveCount = 0,
    List<HistoryEntry> undoHistory = const [],
    this.isAnimating = false,
    this.isCompleted = false,
    this.isPaused = false,
    Set<int> hidden = const {},
    this.remainingSeconds,
  }) : hidden = Set.unmodifiable(hidden),
       hedges = List.unmodifiable(hedges),
       undoHistory = List.unmodifiable(undoHistory);

  final int levelId;
  final List<Hedge> hedges;
  final int? selectedHedgeId;
  final int moveCount;
  final List<HistoryEntry> undoHistory;

  /// A sheep is in the air.
  final bool isAnimating;
  final bool isCompleted;
  final bool isPaused;

  /// Mystery levels: sheep whose colour the player has not seen yet. Only ever
  /// shrinks; undo does not make anyone forget.
  final Set<int> hidden;

  /// Timed levels only.
  final int? remainingSeconds;

  bool get isTimeUp => remainingSeconds == 0 && !isCompleted;

  int? get selectedSheepId =>
      selectedHedgeId == null ? null : hedge(selectedHedgeId!).top?.id;

  /// Nothing is hopping and no gate is moving.
  bool get isSettled =>
      !isAnimating && !hedges.any((h) => h.state.isTransitional);

  bool get canUndo => undoHistory.isNotEmpty && isSettled && !isCompleted;

  Hedge hedge(int id) => hedges.firstWhere((h) => h.id == id);

  GameState copyWith({
    List<Hedge>? hedges,
    int? Function()? selectedHedgeId,
    int? moveCount,
    List<HistoryEntry>? undoHistory,
    bool? isAnimating,
    bool? isCompleted,
    bool? isPaused,
    Set<int>? hidden,
    int? remainingSeconds,
  }) => GameState(
    levelId: levelId,
    hedges: hedges ?? this.hedges,
    selectedHedgeId: selectedHedgeId != null
        ? selectedHedgeId()
        : this.selectedHedgeId,
    moveCount: moveCount ?? this.moveCount,
    undoHistory: undoHistory ?? this.undoHistory,
    isAnimating: isAnimating ?? this.isAnimating,
    isCompleted: isCompleted ?? this.isCompleted,
    isPaused: isPaused ?? this.isPaused,
    hidden: hidden ?? this.hidden,
    remainingSeconds: remainingSeconds ?? this.remainingSeconds,
  );
}
