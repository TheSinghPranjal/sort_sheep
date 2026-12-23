import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/features/gameplay/presentation/board_layout.dart';
import 'package:sort_sheep/features/hedges/presentation/pen_geometry.dart';

void main() {
  test('a handful of pens stay side by side on a phone', () {
    final tops = BoardLayout.fit(
      const Size(370, 629),
      3,
    ).pens.map((p) => p.top);
    expect(tops.toSet(), hasLength(1));
  });

  const boards = {
    'small phone': Size(300, 380),
    'phone': Size(370, 560),
    'phone landscape': Size(780, 190),
    'tablet': Size(1000, 1050),
    'tablet landscape': Size(1340, 760),
  };
  boards.forEach((name, size) {
    test(
      '$name: pens fit, never overlap, and leave room for a raised sheep',
      () {
        for (final (count, capacity) in [
          for (var n = 3; n <= 17; n++) (n, 4),
          for (var n = 12; n <= 15; n++) (n, 5),
          for (var n = 7; n <= 16; n++) (n, 6),
          for (var n = 7; n <= 9; n++) (n, 8),
          for (var n = 7; n <= 11; n++) (n, 10),
        ]) {
          final pens = BoardLayout.fit(size, count, capacity: capacity).pens;
          expect(pens, hasLength(count));
          final headroom =
              pens.first.width * PenGeometry.headroom / PenGeometry.width;
          for (final (i, a) in pens.indexed) {
            expect(a.left, greaterThanOrEqualTo(-.01));
            expect(a.right, lessThanOrEqualTo(size.width + .01));
            expect(a.top - headroom, greaterThanOrEqualTo(-.01));
            expect(a.bottom, lessThanOrEqualTo(size.height + .01));
            expect(a.width, greaterThan(16), reason: '$count x $capacity');
            for (final b in pens.skip(i + 1)) {
              expect(a.overlaps(b), isFalse);
            }
          }
        }
      },
    );
  });
}
