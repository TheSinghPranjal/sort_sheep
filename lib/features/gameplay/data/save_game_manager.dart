import '../../../core/storage/json_store.dart';
import '../domain/entities/game_state.dart';
import '../domain/entities/hedge.dart';
import '../domain/entities/sheep.dart';
import '../domain/repositories/saved_game_repository.dart';
import '../domain/services/puzzle_engine.dart';

/// Saves the unfinished puzzle. Always writes a settled board, so whatever was
/// animating when the app died is simply finished on the next launch.
class SaveGameManager implements SavedGameRepository {
  const SaveGameManager(this._store, [this._engine = const PuzzleEngine()]);

  static const _key = 'savedGame';

  /// Undo steps kept on disk; a running game keeps all of them.
  static const _savedHistory = 100;

  final JsonStore _store;
  final PuzzleEngine _engine;

  @override
  GameState? load() => _store.read(_key, _decode);

  @override
  Future<void> save(GameState state) =>
      _store.write(_key, _encode(_engine.settle(state)));

  @override
  Future<void> clear() => _store.delete(_key);

  Map<String, dynamic> _encode(GameState s) {
    final history = s.undoHistory;
    final skip = history.length > _savedHistory
        ? history.length - _savedHistory
        : 0;
    return {
      'level': s.levelId,
      'moves': s.moveCount,
      'completed': s.isCompleted,
      'hidden': s.hidden.toList(),
      'seconds': s.remainingSeconds,
      'hedges': _encodeHedges(s.hedges),
      'history': [
        for (final h in history.skip(skip))
          {
            'kind': h.kind.name,
            'moves': h.moveCount,
            'hedges': _encodeHedges(h.hedges),
          },
      ],
    };
  }

  GameState _decode(Map<String, dynamic> json) => GameState(
    levelId: json['level'] as int,
    moveCount: json['moves'] as int,
    isCompleted: json['completed'] as bool,
    hidden: {for (final id in json['hidden'] as List) id as int},
    remainingSeconds: json['seconds'] as int?,
    hedges: _decodeHedges(json['hedges'] as List),
    undoHistory: [
      for (final h in json['history'] as List)
        HistoryEntry(
          kind: HistoryKind.values.byName(h['kind'] as String),
          moveCount: h['moves'] as int,
          hedges: _decodeHedges(h['hedges'] as List),
        ),
    ],
  );

  List<Map<String, dynamic>> _encodeHedges(List<Hedge> hedges) => [
    for (final h in hedges)
      {
        'id': h.id,
        'cap': h.capacity,
        'state': h.state.name,
        'sheep': [
          for (final s in h.sheep) [s.id, s.colorId],
        ],
      },
  ];

  List<Hedge> _decodeHedges(List<dynamic> json) => [
    for (final h in json)
      Hedge(
        id: h['id'] as int,
        capacity: h['cap'] as int,
        state: HedgeState.values.byName(h['state'] as String),
        sheep: [
          for (final s in h['sheep'] as List)
            Sheep(id: s[0] as int, colorId: s[1] as int),
        ],
      ),
  ];
}
