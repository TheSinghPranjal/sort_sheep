import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/app/app.dart';
import 'package:sort_sheep/core/audio/audio_manager.dart';
import 'package:sort_sheep/core/storage/json_store.dart';
import 'package:sort_sheep/features/gameplay/domain/services/puzzle_solver_service.dart';
import 'package:sort_sheep/features/gameplay/domain/services/shuffle_service.dart';
import 'package:sort_sheep/features/gameplay/presentation/controllers/game_controller.dart';
import 'package:sort_sheep/features/levels/domain/level_progress_service.dart';

import '../unit/support.dart';

/// Starts the real app on a fake phone with silent audio and in-memory storage.
Future<MemoryStore> launchApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  MemoryStore? store,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final memory = store ?? MemoryStore();
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        jsonStoreProvider.overrideWithValue(memory),
        levelRepositoryProvider.overrideWithValue(loadLevels()),
        audioManagerProvider.overrideWithValue(SilentAudioManager()),
        shuffleRunnerProvider.overrideWithValue(
          (hedges) async => const ShuffleService().shuffle(hedges, Random(1)),
        ),
        solverRunnerProvider.overrideWithValue(
          (hedges) async => const PuzzleSolverService().solve(hedges),
        ),
      ],
      child: const SheepSortApp(),
    ),
  );
  await settle(tester);
  return memory;
}

/// The scene never stops moving, so `pumpAndSettle` would never return.
Future<void> settle(WidgetTester tester, [int ms = 600]) async {
  for (var t = 0; t < ms; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Finder button(String label) => find.bySemanticsLabel(label);
Finder hedge(int n) => find.bySemanticsLabel(RegExp('^Hedge $n,'));
