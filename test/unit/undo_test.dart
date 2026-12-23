import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/game_state.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/hedge.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/move.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/sheep.dart';

import 'package:sort_sheep/features/gameplay/domain/services/shuffle_service.dart';

import 'support.dart';

void main() {
  const shuffler = ShuffleService();

  void expectSame(GameState a, GameState b) {
    expect(a.hedges, b.hedges);
    expect(a.moveCount, b.moveCount);
    expect(a.undoHistory.length, b.undoHistory.length);
  }

  test('undoes several moves back to the exact start', () {
    final s0 = board(['0012', '12', '']);
    final s1 = play(s0, 0, 1);
    final s2 = play(s1, 0, 2);
    expectSame(engine.undoMove(s2), s1);
    expectSame(engine.undoMove(engine.undoMove(s2)), s0);
    expectSame(engine.undoMove(s0), s0);
  });

  test('undo reopens a hedge that had closed', () {
    final s0 = board(['000', '10', '1']);
    final closed = play(s0, 1, 0);
    expect(closed.hedge(0).state, HedgeState.closed);
    final undone = engine.undoMove(closed);
    expect(undone.hedge(0).state, HedgeState.partiallyFilled);
    expectSame(undone, s0);
    expect(engine.isValidMove(undone, const Move(1, 0)), isTrue);
  });

  test('undo waits for the gate', () {
    final pending = engine.moveSheep(
      board(['000', '10', '1']),
      const Move(1, 0),
    );
    expect(pending.canUndo, isFalse);
    expect(engine.undoMove(pending), same(pending));
  });

  test('a snapshot taken while another gate swings is stored closed', () {
    var s = engine.moveSheep(board(['000', '10', '21', '']), const Move(1, 0));
    s = engine.completeHedge(s, 0);
    s = engine.moveSheep(s, const Move(2, 1));
    s = engine.undoMove(engine.closeHedge(s, 0));
    expect(s.hedge(0).state, HedgeState.closed);
  });

  test('undo after an added hedge', () {
    final s0 = board(['01', '10']);
    expectSame(engine.undoMove(engine.addHedge(s0)), s0);
  });

  test('shuffle keeps every sheep, is solvable, and can be undone', () {
    final s0 = play(board(['000', '1230', '2312', '3113', '2', '']), 1, 0);
    final s1 = engine.applyShuffle(s0, shuffler.shuffle(s0.hedges, Random(3))!);
    List<int> flock(GameState s) =>
        [for (final h in s.hedges) ...h.sheep.map((Sheep e) => e.id)]..sort();
    expect(flock(s1), flock(s0));
    expect(layout(s1), isNot(layout(s0)));
    expect(s1.hedge(0), s0.hedge(0), reason: 'closed hedges stay closed');
    expect(
      s1.hedges.map((h) => h.sheep.length),
      s0.hedges.map((h) => h.sheep.length),
    );
    expect(shuffler.shuffle(s1.hedges, Random(4)), isNotNull);
    expectSame(engine.undoMove(s1), s0);
  });

  test('no shuffle is offered when a single colour is left', () {
    expect(
      shuffler.shuffle(board(['000', '0', '1111']).hedges, Random(1)),
      isNull,
    );
  });

  test('even tight boards with one spare hedge can be shuffled', () {
    final levels = loadLevels();
    for (final id in [503, 1007, 1503, 1997]) {
      final start = engine.startLevel(levels.level(id));
      expect(start.hedges.where((h) => h.isEmpty), hasLength(1));
      expect(shuffler.shuffle(start.hedges, Random(id)), isNotNull);
    }
  });
}
