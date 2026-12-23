import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/features/gameplay/domain/services/puzzle_solver_service.dart';

import 'support.dart';

void main() {
  const solver = PuzzleSolverService();

  test('finds the shortest way with weight 1', () {
    final r = const PuzzleSolverService(
      weight: 1,
    ).solve(board(['0001', '1110', '']).hedges);
    expect(r.isSolved, isTrue);
    expect(r.moves, hasLength(3));
  });

  test('reports an unsolvable board', () {
    expect(
      solver.solve(board(['0101', '1010']).hedges).status,
      SolveStatus.unsolvable,
    );
  });

  test('a solved board needs no moves', () {
    final r = solver.solve(board(['0000', '']).hedges);
    expect(r.isSolved, isTrue);
    expect(r.moves, isEmpty);
  });

  test('respects its node budget', () {
    final r = const PuzzleSolverService(
      nodeLimit: 2,
    ).solve(engine.startLevel(loadLevels().level(100)).hedges);
    expect(r.status, SolveStatus.gaveUp);
  });
}
