import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/core/storage/json_store.dart';
import 'package:sort_sheep/features/garden/domain/garden_controller.dart';
import 'package:sort_sheep/features/gameplay/data/save_game_manager.dart';
import 'package:sort_sheep/features/levels/domain/level_config.dart';
import 'package:sort_sheep/features/levels/domain/level_progress_service.dart';
import 'package:sort_sheep/features/powerups/domain/power_up.dart';
import 'package:sort_sheep/features/powerups/domain/power_up_manager.dart';
import 'package:sort_sheep/features/rewards/domain/reward_calculator.dart';
import 'package:sort_sheep/features/settings/domain/settings_controller.dart';
import 'package:sort_sheep/features/tutorial/domain/tutorial.dart';

import 'support.dart';

void main() {
  ProviderContainer launch(MemoryStore store) {
    final c = ProviderContainer(
      overrides: [
        jsonStoreProvider.overrideWithValue(store),
        levelRepositoryProvider.overrideWithValue(loadLevels()),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('everything the player owns survives a relaunch', () {
    final store = MemoryStore();
    final a = launch(store);
    a.read(levelProgressProvider.notifier)
      ..recordWin(1, stars: 3, moves: 3)
      ..recordWin(1, stars: 1, moves: 9);
    a.read(powerUpManagerProvider.notifier)
      ..earn(100)
      ..consume(PowerUp.hint);
    final garden = a.read(gardenProvider.notifier);
    expect(garden.buy(Decoration.flowerBed), isTrue);
    expect(garden.buy(Decoration.pond), isFalse, reason: 'too expensive');
    garden
      ..move(Decoration.flowerBed, const Offset(.5, .1))
      ..toggle(Decoration.flowerBed);
    a.read(settingsProvider.notifier)
      ..toggleMusic()
      ..setTheme(ThemePreference.dark);
    a.read(tutorialProvider.notifier).complete(1);

    final b = launch(store);
    final record = b.read(levelProgressProvider).records[1]!;
    expect((record.stars, record.bestMoves), (3, 3), reason: 'keeps the best');
    expect(b.read(powerUpManagerProvider).coins, 60);
    expect(b.read(powerUpManagerProvider).count(PowerUp.hint), 4);
    final bed = b.read(gardenProvider)[Decoration.flowerBed]!;
    expect(bed.visible, isFalse);
    expect(bed.position.dy, .36, reason: 'kept on the lawn');
    expect(b.read(settingsProvider).music, isFalse);
    expect(b.read(settingsProvider).sound, isTrue);
    expect(b.read(settingsProvider).theme, ThemePreference.dark);
    expect(b.read(tutorialProvider.notifier).isActive(1), isFalse);
    expect(b.read(tutorialProvider.notifier).isActive(2), isTrue);
  });

  test('older settings without a theme stay on light', () {
    final store = MemoryStore()
      ..entries['settings'] =
          '{"schema":1,"data":{"sound":true,"music":false,"haptics":true}}';
    expect(launch(store).read(settingsProvider).theme, ThemePreference.light);
    expect(launch(store).read(settingsProvider).music, isFalse);
  });

  test('corrupt or newer saves are ignored instead of crashing', () {
    final store = MemoryStore()
      ..entries['savedGame'] = '{not json'
      ..entries['wallet'] = '{"schema": 99, "data": {}}';
    expect(SaveGameManager(store).load(), isNull);
    expect(launch(store).read(powerUpManagerProvider).coins, 0);
  });

  test('empty stock is bought with coins, or refused', () {
    final wallet = launch(MemoryStore()).read(powerUpManagerProvider.notifier);
    for (var i = 0; i < PowerUp.shuffle.startCount; i++) {
      expect(wallet.consume(PowerUp.shuffle), isTrue);
    }
    expect(wallet.consume(PowerUp.shuffle), isFalse);
    wallet.earn(PowerUp.shuffle.price);
    expect(wallet.consume(PowerUp.shuffle), isTrue);
    expect(wallet.consume(PowerUp.undo), isTrue);
  });

  test('stars are generous and the bell pays once', () {
    const rewards = RewardCalculator();
    const plain = LevelConfig(levelId: 50, arrangement: [], par: 20);
    const shy = LevelConfig(
      levelId: 50,
      arrangement: [],
      par: 20,
      isMystery: true,
    );
    expect(rewards.starsFor(20, plain), 3);
    expect(rewards.starsFor(31, plain), 2);
    expect(rewards.starsFor(31, shy), 3, reason: 'peeking costs moves');
    expect(rewards.starsFor(500, plain), 1);
    final level = loadLevels().level(55);
    final first = rewards.rewardFor(level, level.par);
    expect(first.earnedBell, isTrue);
    final again = rewards.rewardFor(
      level,
      level.par,
      previousStars: 3,
      hadBell: true,
    );
    expect(again.earnedBell, isFalse);
    expect(again.coins, lessThan(first.coins));
  });

  test('the tutorial always points at a useful, legal hedge', () {
    for (final id in tutorialLevels) {
      var state = engine.startLevel(loadLevels().level(id));
      for (var i = 0; i < 20 && !state.isCompleted; i++) {
        final from = const TutorialGuide().stepFor(state)!.pointAt!;
        final to = const TutorialGuide()
            .stepFor(engine.selectHedge(state, from))!
            .pointAt!;
        state = play(state, from, to);
      }
      expect(state.isCompleted, isTrue);
    }
  });
}
