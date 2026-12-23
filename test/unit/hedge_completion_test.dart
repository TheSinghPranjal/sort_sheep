import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/hedge.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/move.dart';

import 'support.dart';

void main() {
  test('four matching sheep go pending, closing, closed, and lock at once', () {
    var s = engine.moveSheep(board(['000', '10', '1']), const Move(1, 0));
    expect(s.hedge(0).state, HedgeState.completePending);
    expect(s.hedge(0).isLocked, isTrue);
    expect(s.hedge(0).completionColor, 0);

    // Cannot jump straight to closed.
    expect(engine.closeHedge(s, 0).hedge(0).state, HedgeState.completePending);
    s = engine.completeHedge(s, 0);
    expect(s.hedge(0).state, HedgeState.closing);
    s = engine.closeHedge(s, 0);
    expect(s.hedge(0).state, HedgeState.closed);
    expect(s.isCompleted, isFalse);
  });

  test('three matching, mixed and empty hedges stay open', () {
    final s = board(['000', '0001', '']);
    expect(s.hedges.map((h) => h.state), [
      HedgeState.partiallyFilled,
      HedgeState.open,
      HedgeState.empty,
    ]);
    for (final h in s.hedges) {
      expect(h.isLocked, isFalse);
      expect(engine.completeHedge(s, h.id).hedge(h.id).state, h.state);
    }
  });

  test('the level is complete once each colour has one closed hedge', () {
    var s = board(['0001', '1110', '']);
    s = play(s, 0, 2);
    s = play(s, 1, 0);
    expect(s.isCompleted, isFalse);
    s = play(s, 2, 1);
    expect(s.isCompleted, isTrue);
    expect(s.hedge(2).state, HedgeState.empty);
    expect(
      s.hedges.map((h) => h.completionColor).whereType<int>().toList()..sort(),
      [0, 1],
    );
  });
}
