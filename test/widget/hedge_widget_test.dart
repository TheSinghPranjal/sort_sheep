import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/hedge.dart';
import 'package:sort_sheep/features/gameplay/domain/entities/sheep.dart';
import 'package:sort_sheep/features/hedges/presentation/hedge_enclosure_widget.dart';
import 'package:sort_sheep/features/sheep/presentation/idle_clock.dart';
import 'package:sort_sheep/features/sheep/presentation/sheep_widget.dart';

import 'support.dart';

void main() {
  Hedge make(HedgeState state, int count) => Hedge(
    id: 0,
    capacity: 4,
    state: state,
    sheep: [for (var i = 0; i < count; i++) Sheep(id: i, colorId: 0)],
  );

  Widget host(HedgeEnclosureWidget pen) => ProviderScope(
    child: MaterialApp(
      home: IdleClockScope(child: Center(child: pen)),
    ),
  );

  Finder art(String name) => find.byWidgetPredicate(
    (w) =>
        w is Image &&
        w.image is AssetImage &&
        (w.image as AssetImage).assetName.endsWith('$name.webp'),
  );

  testWidgets('the gate appears when closing and is gone after reopening', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        HedgeEnclosureWidget(
          width: 100,
          hedge: make(HedgeState.completePending, 4),
        ),
      ),
    );
    expect(art('gate'), findsNothing);

    await tester.pumpWidget(
      host(
        HedgeEnclosureWidget(width: 100, hedge: make(HedgeState.closing, 4)),
      ),
    );
    await settle(tester, 400);
    expect(art('gate'), findsOneWidget);
    expect(art('heart'), findsWidgets);

    await tester.pumpWidget(
      host(HedgeEnclosureWidget(width: 100, hedge: make(HedgeState.closed, 4))),
    );
    await settle(tester, 1000);
    expect(art('gate'), findsOneWidget);
    expect(art('badge'), findsOneWidget);
    expect(art('heart'), findsNothing);
    expect(
      find.byType(SheepWidget),
      findsNWidgets(4),
      reason: 'the flock stays visible',
    );

    await tester.pumpWidget(
      host(
        HedgeEnclosureWidget(
          width: 100,
          hedge: make(HedgeState.partiallyFilled, 3),
        ),
      ),
    );
    await settle(tester, 600);
    expect(art('gate'), findsNothing);
  });

  testWidgets(
    'a chosen sheep rises out of the top of the hedge from any depth',
    (tester) async {
      for (final count in [1, 4]) {
        await tester.pumpWidget(
          host(
            HedgeEnclosureWidget(
              key: ValueKey(count),
              width: 100,
              hedge: make(HedgeState.partiallyFilled, count),
              highlight: HedgeHighlight.selected,
            ),
          ),
        );
        await settle(tester, 300);
        final pen = tester.getRect(find.byType(HedgeEnclosureWidget));
        final chosen = tester.getRect(find.byKey(ValueKey(count - 1)).last);
        expect(chosen.top, lessThan(pen.top));
        expect(chosen.bottom, lessThan(pen.top + pen.height * .16));
      }
    },
  );
}
