import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/core/audio/audio_manager.dart';
import 'package:sort_sheep/core/storage/json_store.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/hedge.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/move.dart';
import 'package:sort_sheep/features/gameplay/domain/services/puzzle_solver_service.dart';
import 'package:sort_sheep/features/gameplay/domain/services/shuffle_service.dart';
import 'package:sort_sheep/features/gameplay/presentation/controllers/game_clock.dart';
import 'package:sort_sheep/features/gameplay/presentation/controllers/game_controller.dart';
import 'package:sort_sheep/features/gameplay/presentation/controllers/game_view_state.dart';
import 'package:sort_sheep/features/levels/domain/level_progress_service.dart';
import 'package:sort_sheep/features/powerups/domain/power_up.dart';
import 'package:sort_sheep/features/powerups/domain/power_up_manager.dart';

import 'support.dart';

/// Time stands still until [tick] lets every pending animation finish.
class ManualClock implements GameClock {
  final _pending = <Completer<void>>[];

  @override
  Future<void> wait(Duration duration) =>
      (_pending..add(Completer())).last.future;

  Future<void> tick() async {
    final due = List.of(_pending);
    _pending.clear();
    for (final c in due) {
      c.complete();
    }
    await pumpEventQueue();
  }
}

class Harness {
  Harness({this.levelId = 1, MemoryStore? store})
    : store = store ?? MemoryStore() {
    container = ProviderContainer(
      overrides: [
        jsonStoreProvider.overrideWithValue(this.store),
        levelRepositoryProvider.overrideWithValue(loadLevels()),
        audioManagerProvider.overrideWithValue(audio),
        shuffleRunnerProvider.overrideWithValue(
          (hedges) async => const ShuffleService().shuffle(hedges, Random(1)),
        ),
        gameClockProvider.overrideWithValue(clock),
        solverRunnerProvider.overrideWithValue(
          (hedges) async => const PuzzleSolverService().solve(hedges),
        ),
      ],
    );
    container.listen(gameControllerProvider(levelId), (_, _) {});
    addTearDown(container.dispose);
  }

  final int levelId;
  final MemoryStore store;
  final clock = ManualClock();
  final audio = SilentAudioManager();
  late final ProviderContainer container;

  GameController get game =>
      container.read(gameControllerProvider(levelId).notifier);
  GameViewState get view => container.read(gameControllerProvider(levelId));
  Wallet get wallet => container.read(powerUpManagerProvider);
  List<String> get board => layout(view.game);

  void tap(int a, [int? b]) {
    game.tapHedge(a);
    if (b != null) game.tapHedge(b);
  }

  Future<void> move(int a, int b) async {
    tap(a, b);
    await clock.tick(); // hop
    await clock.tick(); // gate, if any
  }
}

// Level 1 is 0001 / 1110 / empty.
void main() {
  group('tapping works like Ball Sort', () {
    test('lift, lower again, and swap to another hedge', () {
      final h = Harness()..tap(0);
      expect(h.view.game.selectedHedgeId, 0);
      h.tap(0);
      expect(h.view.game.selectedHedgeId, isNull);
      h.tap(0, 1); // colours differ: no move, hedge 1 is lifted instead
      expect(h.view.game.selectedHedgeId, 1);
      expect(h.view.game.moveCount, 0);
      expect(h.view.shake!.hedgeId, 1);
    });

    test('an empty hedge cannot be lifted from', () {
      expect((Harness()..tap(2)).view.game.selectedHedgeId, isNull);
    });

    test('a matching run hops together, one sheep behind the other', () async {
      final h = Harness(levelId: 2)..tap(0, 2); // 0011 / 1100 / empty
      expect(h.board, ['00', '1100', '11']);
      final hop = h.view.hop!;
      expect((hop.move.from, hop.move.to), (0, 2));
      expect((hop.fromTopSlot, hop.toFirstSlot), (3, 0));
      expect(hop.sheep, hasLength(2));
      expect(
        hop.progressOf(1, GameTimings.hop),
        lessThan(hop.progressOf(0, GameTimings.hop)),
      );
      expect(h.view.game.moveCount, 1, reason: 'one tap is one move');
      await h.clock.tick();
      expect(h.view.hop, isNull);
      expect(h.view.game.isAnimating, isFalse);
      h.game.undo();
      expect(h.board, ['0011', '1100', '']);
      expect(h.view.hop!.sheep, hasLength(2), reason: 'they walk back');
    });

    test('a closed hedge shakes and the sheep stays in hand', () async {
      final h = Harness();
      await h.move(0, 2);
      await h.move(1, 0);
      expect(h.view.game.hedge(0).state, HedgeState.closed);
      h.tap(1, 0);
      expect(h.view.shake!.hedgeId, 0);
      expect(h.view.game.selectedHedgeId, 1);
      expect(h.audio.played, contains(Sfx.invalid));
    });
  });

  group('animations and rapid input', () {
    test('the gate closes in two steps, and tools wait for it', () async {
      final h = Harness();
      await h.move(0, 2);
      h.tap(1, 0);
      expect(h.view.game.hedge(0).state, HedgeState.completePending);
      await h.clock.tick();
      expect(h.view.game.hedge(0).state, HedgeState.closing);
      h.game.undo();
      expect(h.view.game.moveCount, 2, reason: 'undo is ignored while closing');
      await h.clock.tick();
      expect(h.view.game.hedge(0).state, HedgeState.closed);
      h.game.undo();
      expect(h.view.game.hedge(0).state, HedgeState.partiallyFilled);
      expect(h.audio.played.last, Sfx.gateOpen);
    });

    test(
      'a tap during a hop lands the sheep at once and then counts',
      () async {
        final h = Harness()..tap(0, 2);
        expect(h.view.hop, isNotNull);
        h.tap(1);
        expect(h.view.hop, isNull);
        expect(h.view.game.selectedHedgeId, 1);
        expect(h.view.game.moveCount, 1);
        await h.clock.tick(); // the old flight ends without any effect
        expect(h.view.game.selectedHedgeId, 1);
      },
    );

    test('tapping as fast as possible still wins cleanly, once', () async {
      final h = Harness()
        ..tap(0, 2)
        ..tap(1, 0)
        ..tap(2, 1);
      for (var i = 0; i < 6; i++) {
        await h.clock.tick();
      }
      expect(h.view.win, isNotNull);
      expect(h.wallet.coins, 25);
    });

    test('restart during a hop wins over the hop', () async {
      final h = Harness()..tap(0, 2);
      h.game.restart();
      await h.clock.tick();
      await h.clock.tick();
      expect(h.board, ['0001', '1110', '']);
      expect(h.view.game.moveCount, 0);
      expect(h.view.game.undoHistory, isEmpty);
      expect(h.view.hop, isNull);
    });

    test('two gates can swing at once and both finish', () async {
      final h = Harness();
      await h.move(0, 2);
      h.tap(1, 0);
      await h.clock.tick(); // hedge 0 starts closing
      h.tap(2, 1); // completes hedge 1 meanwhile
      for (var i = 0; i < 4; i++) {
        await h.clock.tick();
      }
      expect(h.view.game.isCompleted, isTrue);
      expect(h.view.win, isNotNull);
    });
  });

  group('winning', () {
    test('pays once, unlocks the next level and frees the save slot', () async {
      final h = Harness();
      await h.move(0, 2);
      await h.move(1, 0);
      await h.move(2, 1);
      await h.clock.tick();
      expect(h.view.win!.reward.stars, 3);
      expect(h.wallet.coins, 25);
      expect(h.container.read(levelProgressProvider).highestUnlocked, 2);
      expect(h.store.entries.containsKey('savedGame'), isFalse);
      h.tap(2, 0);
      expect(h.view.game.moveCount, 3);
    });

    test('closing the app before the win card still pays', () async {
      final first = Harness();
      await first.move(0, 2);
      await first.move(1, 0);
      first.tap(2, 1); // app dies while the last sheep is in the air
      final second = Harness(store: first.store);
      second.view;
      await pumpEventQueue();
      await second.clock.tick();
      expect(second.view.win, isNotNull);
      expect(second.wallet.coins, 25);
    });
  });

  group('resuming', () {
    test(
      'a move still in the air is restored as finished, with its history',
      () async {
        final first = Harness();
        await first.move(0, 2);
        first.tap(1, 0); // closing not even begun
        final second = Harness(store: first.store);
        expect(second.board, ['0000', '111', '1']);
        expect(second.view.game.hedge(0).state, HedgeState.closed);
        expect(second.view.game.moveCount, 2);
        second.game.undo();
        second.game.undo();
        expect(second.board, ['0001', '1110', '']);
      },
    );

    test('another level starts fresh', () async {
      final first = Harness();
      await first.move(0, 2);
      expect(Harness(levelId: 2, store: first.store).view.game.moveCount, 0);
    });
  });

  group('helpers', () {
    test('a hint shows a move without making it, and costs one', () async {
      final h = Harness(levelId: 20);
      final before = h.board;
      await h.game.hint();
      expect(engine.isValidMove(h.view.game, h.view.hint!), isTrue);
      expect(h.board, before);
      expect(h.wallet.count(PowerUp.hint), PowerUp.hint.startCount - 1);
      h.tap(h.view.hint!.from);
      expect(h.view.hint, isNull);
    });

    test('following hints alone solves the last level', () async {
      final h = Harness(levelId: 2000);
      h.container.read(powerUpManagerProvider.notifier).earn(10000);
      var guard = 0;
      while (!h.view.game.isCompleted && guard++ < 250) {
        await h.game.hint();
        final m = h.view.hint!;
        await h.move(m.from, m.to);
      }
      expect(h.view.game.isCompleted, isTrue);
    });

    test('an added hedge can be used, undone and refunded, up to a limit', () {
      final h = Harness(levelId: 20);
      final count = h.view.game.hedges.length;
      h.game.addHedge();
      expect(h.view.game.hedges, hasLength(count + 1));
      h.game.undo();
      expect(h.view.game.hedges, hasLength(count));
      expect(h.wallet.count(PowerUp.addHedge), PowerUp.addHedge.startCount);
      for (var i = 0; i < 5; i++) {
        h.game.addHedge();
      }
      expect(
        h.view.game.hedges,
        hasLength(count + GameController.maxExtraHedges),
      );
      expect(h.wallet.count(PowerUp.addHedge), PowerUp.addHedge.startCount - 2);
    });

    test('shuffle changes the board and undo brings it back', () async {
      final h = Harness(levelId: 35);
      final before = h.board;
      await h.game.shuffle();
      expect(h.board, isNot(before));
      h.game.undo();
      expect(h.board, before);
      expect(h.wallet.count(PowerUp.shuffle), PowerUp.shuffle.startCount);
    });
  });

  group('shy sheep', () {
    test(
      'only tops are shown; seen sheep stay seen, even after undo',
      () async {
        final h = Harness(levelId: 22);
        final start = h.view.game;
        final full = start.hedges.where((x) => !x.isEmpty);
        expect(start.hidden, isNot(contains(full.first.top!.id)));
        expect(
          start.hidden,
          hasLength(full.length * (h.view.level.hedgeCapacity - 1)),
        );
        final move = engine.getAvailableMoves(start).first;
        await h.move(move.from, move.to);
        final seen = h.view.game.hidden;
        expect(seen.length, lessThan(start.hidden.length));
        h.game.undo();
        expect(h.view.game.hidden, seen);
        expect(Harness(levelId: 22, store: h.store).view.game.hidden, seen);
      },
    );

    test('a hidden sheep does not travel with its group', () {
      final s = board(['0011', '1100', '']);
      final second = s.hedge(0).sheep[2].id;
      expect(engine.movableCount(s, const Move(0, 2)), 2);
      expect(
        engine.movableCount(s.copyWith(hidden: {second}), const Move(0, 2)),
        1,
      );
    });
  });

  group('timed levels', () {
    test('count down, wait while paused, and can be retried', () {
      final h = Harness(levelId: 30);
      final limit = h.view.level.timeLimitSeconds!;
      h.game.tick();
      expect(h.view.game.remainingSeconds, limit - 1);
      h.game
        ..setPaused('settings', true)
        ..setPaused('background', true)
        ..setPaused('background', false)
        ..tick();
      expect(h.view.game.remainingSeconds, limit - 1);
      h.game.setPaused('settings', false);
      for (var i = 1; i < limit; i++) {
        h.game.tick();
      }
      expect(h.view.game.isTimeUp, isTrue);
      h.tap(0);
      expect(h.view.game.selectedHedgeId, isNull);
      h.game.restart();
      expect(h.view.game.isTimeUp, isFalse);
      expect(h.view.game.remainingSeconds, limit);
    });

    test('the rest of the time is saved with the game', () {
      final h = Harness(levelId: 30)..game.tick();
      h.game.setPaused('background', true);
      final again = Harness(levelId: 30, store: h.store);
      expect(
        again.view.game.remainingSeconds,
        h.view.level.timeLimitSeconds! - 1,
      );
      expect(again.view.game.isPaused, isFalse);
    });
  });
}
