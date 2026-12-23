import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/json_store.dart';
import 'level_repository.dart';

/// Overridden in `main` once the bundled levels are loaded.
final levelRepositoryProvider = Provider<LevelRepository>(
  (ref) =>
      throw UnimplementedError('levelRepositoryProvider must be overridden'),
);

class LevelRecord {
  const LevelRecord({
    required this.stars,
    required this.bestMoves,
    this.bell = false,
  });

  final int stars;
  final int bestMoves;
  final bool bell;
}

class LevelProgress {
  LevelProgress(this.records, this.levelCount);

  final Map<int, LevelRecord> records;
  final int levelCount;

  int get completedCount => records.length;
  late final int totalStars = records.values.fold(0, (sum, r) => sum + r.stars);

  /// Highest level the player may open.
  late final int highestUnlocked = min(
    levelCount,
    records.keys.fold(0, max) + 1,
  );

  bool isUnlocked(int level) => level <= highestUnlocked;
  bool isCompleted(int level) => records.containsKey(level);
}

final levelProgressProvider =
    NotifierProvider<LevelProgressService, LevelProgress>(
      LevelProgressService.new,
    );

class LevelProgressService extends Notifier<LevelProgress> {
  static const _key = 'progress';

  @override
  LevelProgress build() => LevelProgress(
    ref
            .read(jsonStoreProvider)
            .read(
              _key,
              (j) => {
                for (final e in j.entries)
                  int.parse(e.key): LevelRecord(
                    stars: e.value['stars'] as int,
                    bestMoves: e.value['best'] as int,
                    bell: e.value['bell'] as bool,
                  ),
              },
            ) ??
        const {},
    ref.read(levelRepositoryProvider).levelCount,
  );

  /// Keeps the best of old and new.
  void recordWin(
    int level, {
    required int stars,
    required int moves,
    bool bell = false,
  }) {
    final old = state.records[level];
    final records = {
      ...state.records,
      level: LevelRecord(
        stars: max(stars, old?.stars ?? 0),
        bestMoves: min(moves, old?.bestMoves ?? moves),
        bell: bell || (old?.bell ?? false),
      ),
    };
    state = LevelProgress(records, state.levelCount);
    ref.read(jsonStoreProvider).write(_key, {
      for (final e in records.entries)
        '${e.key}': {
          'stars': e.value.stars,
          'best': e.value.bestMoves,
          'bell': e.value.bell,
        },
    });
  }
}
