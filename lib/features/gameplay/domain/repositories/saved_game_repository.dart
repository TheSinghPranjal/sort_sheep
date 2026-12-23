import '../entities/game_state.dart';

/// Stores the single unfinished puzzle.
abstract interface class SavedGameRepository {
  GameState? load();
  Future<void> save(GameState state);
  Future<void> clear();
}
