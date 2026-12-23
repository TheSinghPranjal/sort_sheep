import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/move.dart';

import 'support.dart';

void main() {
  group('movement', () {
    test('moves only the topmost sheep to an empty hedge', () {
      final s = board(['0012', '']);
      final topId = s.hedge(0).top!.id;
      final next = play(s, 0, 1);
      expect(layout(next), ['001', '2']);
      expect(next.hedge(1).top!.id, topId);
      expect(next.moveCount, 1);
    });

    test('moves to a hedge topped by the same colour', () {
      expect(layout(play(board(['001', '21']), 0, 1)), ['00', '211']);
    });

    MoveRejection? reject(List<String> b, int from, int to) =>
        engine.validateMove(board(b), Move(from, to));

    test('rejects illegal moves with the right reason', () {
      expect(reject(['01', '2'], 0, 1), MoveRejection.colorMismatch);
      expect(reject(['01', '2221'], 0, 1), MoveRejection.destinationFull);
      expect(reject(['00', '1111'], 0, 1), MoveRejection.destinationLocked);
      expect(reject(['1111', ''], 0, 1), MoveRejection.sourceLocked);
      expect(reject(['', '1'], 0, 1), MoveRejection.sourceEmpty);
      expect(reject(['0', '1'], 0, 0), MoveRejection.sameHedge);
    });

    test('an illegal move throws and leaves the state untouched', () {
      final s = board(['01', '2']);
      expect(() => engine.moveSheep(s, const Move(0, 1)), throwsStateError);
      expect(layout(s), ['01', '2']);
    });

    test('lists available moves', () {
      expect(engine.getAvailableMoves(board(['01', '1', '2222'])), [
        const Move(0, 1),
        const Move(1, 0),
      ]);
    });
  });

  group('selection', () {
    test('selects the topmost sheep', () {
      final s = engine.selectHedge(board(['012', '']), 0);
      expect(s.selectedHedgeId, 0);
      expect(s.selectedSheepId, s.hedge(0).sheep.last.id);
      expect(engine.deselectHedge(s).selectedHedgeId, isNull);
    });

    test('ignores empty and closed hedges', () {
      final s = board(['', '1111', '01']);
      expect(engine.selectHedge(s, 0).selectedHedgeId, isNull);
      expect(engine.selectHedge(s, 1).selectedHedgeId, isNull);
    });
  });

  test('a board with no useful move is stuck', () {
    expect(engine.isStuck(board(['0101', '1010'])), isTrue);
    expect(engine.isStuck(board(['0101', '1010', ''])), isFalse);
    expect(engine.isStuck(board(['0', '', '1010', '0111'])), isFalse);
    expect(engine.isStuck(board(['2', ''])), isTrue);
  });

  test('adding a hedge leaves every sheep in place', () {
    final s = board(['01', '10']);
    final next = engine.addHedge(s);
    expect(layout(next), ['01', '10', '']);
    expect(next.hedges.map((h) => h.id).toSet(), hasLength(3));
    expect(next.moveCount, 0);
  });
}
