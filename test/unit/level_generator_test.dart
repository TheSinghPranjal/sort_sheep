import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/features/levels/domain/level_generator_service.dart';

import 'package:sort_sheep/features/sheep/domain/wool.dart';
import 'package:sort_sheep/features/tutorial/domain/tutorial.dart';

import 'support.dart';

void main() {
  group('generator', () {
    const generator = LevelGeneratorService();

    for (final style in ScrambleStyle.values) {
      test('${style.name} is deterministic and conserves sheep', () {
        var produced = 0;
        for (var seed = 0; seed < 300; seed++) {
          GeneratedPuzzle? make() => generator.generate(
            seed: seed,
            shape: const LevelShape(colors: 4, spareHedges: 2),
            style: style,
          );
          final a = make();
          if (a == null) continue;
          produced++;
          expect(make()!.arrangement, a.arrangement);
          for (var c = 0; c < 4; c++) {
            expect(
              a.arrangement.expand((h) => h).where((x) => x == c),
              hasLength(4),
            );
          }
        }
        expect(produced, greaterThan(20));
      });
    }

    test('canonical key ignores hedge order and colour names', () {
      expect(
        GeneratedPuzzle.canonicalKeyOf([
          [0, 0, 1],
          [1, 1, 0],
          [],
        ]),
        GeneratedPuzzle.canonicalKeyOf([
          [],
          [5, 5, 3],
          [3, 3, 5],
        ]),
      );
    });
  });

  group('the 2000 shipped levels', () {
    final repo = loadLevels();
    final levels = [for (var i = 1; i <= repo.levelCount; i++) repo.level(i)];

    test('there are 2000, numbered in order', () {
      expect(levels.map((l) => l.levelId), List.generate(2000, (i) => i + 1));
    });

    test('match the blueprint taken from Ball Sort', () {
      final blueprint = File(
        'tool/level_blueprint.csv',
      ).readAsLinesSync().skip(1).map((line) => line.split(',')).toList();
      expect(blueprint, hasLength(2000));
      for (final l in levels.skip(tutorialLevels.length)) {
        final plan = blueprint[l.levelId - 1];
        expect(
          [
            l.colorCount,
            l.spareHedges,
            l.hedgeCapacity,
            l.isMystery ? 1 : 0,
            l.timeLimitSeconds == null ? 0 : 1,
          ].join(','),
          [plan[1], plan[2], plan[3], plan[5], plan[6]].join(','),
          reason: 'level ${l.levelId}',
        );
      }
    });

    test('have one full hedge of sheep per colour, and none is finished', () {
      for (final l in levels) {
        final counts = <int, int>{};
        for (final c in l.arrangement.expand((h) => h)) {
          counts[c] = (counts[c] ?? 0) + 1;
        }
        final reason = 'level ${l.levelId}';
        expect(counts.values.toSet(), {l.hedgeCapacity}, reason: reason);
        expect(counts.keys.every((c) => c < Wool.values.length), isTrue);
        expect(
          l.arrangement.every((h) => h.isEmpty || h.length == l.hedgeCapacity),
          isTrue,
          reason: reason,
        );
        expect(engine.startLevel(l).hedges.any((h) => h.isLocked), isFalse);
      }
    });

    test('are all different, even up to recolouring and reordering', () {
      final keys = levels.map(
        (l) => GeneratedPuzzle.canonicalKeyOf(l.arrangement),
      );
      expect(keys.toSet(), hasLength(2000));
    });

    test(
      'are solvable: each solution is replayed through the real engine',
      () {
        const solver = LevelGeneratorService();
        for (final l in levels) {
          // Solutions assume every sheep is visible; hiding only splits groups.
          var state = engine.startLevel(l).copyWith(hidden: const {});
          final result = solver.solver.solve(state.hedges);
          expect(result.isSolved, isTrue, reason: 'level ${l.levelId}');
          for (final m in result.moves) {
            expect(engine.isValidMove(state, m), isTrue);
            state = play(state, m.from, m.to);
          }
          expect(state.isCompleted, isTrue, reason: 'level ${l.levelId}');
          expect(state.moveCount, l.par, reason: 'level ${l.levelId}');
        }
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    test('get harder pack by pack', () {
      double meanPar(int from, int to) {
        final pack = levels.sublist(from - 1, to);
        return pack.map((l) => l.par).reduce((a, b) => a + b) / pack.length;
      }

      // Like Ball Sort, the pack from 101 starts a little below level 100.
      const packs = [(1, 5), (6, 20), (21, 40), (41, 60), (61, 80)];
      const late = [(101, 500), (501, 1000), (1001, 1500), (1501, 2000)];
      for (final group in [packs, late]) {
        for (var i = 1; i < group.length; i++) {
          expect(
            meanPar(group[i].$1, group[i].$2),
            greaterThan(meanPar(group[i - 1].$1, group[i - 1].$2)),
          );
        }
      }
    });
  });
}
