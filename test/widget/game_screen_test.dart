import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/app/router.dart';
import 'package:sort_sheep/features/gameplay/presentation/widgets/hop_flight.dart';
import 'package:sort_sheep/features/sheep/presentation/sheep_widget.dart';

import '../unit/support.dart' show loadLevels;
import 'support.dart';

void main() {
  Future<void> openLevel(WidgetTester tester, int level) async {
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed(Routes.game, arguments: level);
    await settle(tester);
  }

  Future<void> move(WidgetTester tester, int from, int to) async {
    await tester.tap(hedge(from));
    await settle(tester, 250);
    await tester.tap(hedge(to));
    await settle(tester, 1500);
  }

  testWidgets('plays level 1 from home to the win card and on to level 2', (
    tester,
  ) async {
    await launchApp(tester);
    await tester.tap(button('Play level 1'));
    await settle(tester);
    expect(find.text('Tap a hedge to pick up the top sheep.'), findsOneWidget);

    await tester.tap(hedge(1));
    await settle(tester, 250);
    expect(find.text('Move it to another empty hedge.'), findsOneWidget);
    await tester.tap(hedge(3));
    await settle(tester, 1500);
    expect(find.text('1 move'), findsOneWidget);

    await move(tester, 2, 1);
    expect(find.bySemanticsLabel(RegExp('^Hedge 1, closed')), findsOneWidget);
    await move(tester, 3, 2);
    await settle(tester, 2500);
    expect(find.text('All tucked in!'), findsOneWidget);
    await tester.tap(button('Next level'));
    await settle(tester);
    expect(find.text('Level 2'), findsOneWidget);
  });

  testWidgets('the sheep visibly travels above the hedges and drops in', (
    tester,
  ) async {
    await launchApp(tester);
    await openLevel(tester, 1);
    final penTop = tester.getRect(hedge(1)).top;
    await tester.tap(hedge(1));
    await settle(tester, 250);
    await tester.tap(hedge(3));
    await tester.pump();

    final flying = find.descendant(
      of: find.byType(HopFlight),
      matching: find.byType(SheepWidget),
    );
    final path = <Offset>[];
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      path.add(tester.getCenter(flying));
    }
    for (var i = 1; i < path.length; i++) {
      expect(path[i].dx, greaterThanOrEqualTo(path[i - 1].dx - .01));
    }
    expect(path.last.dx, closeTo(tester.getCenter(hedge(3)).dx, 1));
    expect(path[2].dy, lessThan(penTop), reason: 'crosses over the hedge tops');
    expect(path.last.dy, greaterThan(path[4].dy), reason: 'then drops in');
    await settle(tester, 300);
    expect(flying, findsNothing);
  });

  testWidgets('undo, restart, leaving and continuing', (tester) async {
    await launchApp(tester);
    await openLevel(tester, 1);
    await move(tester, 1, 3);
    await tester.tap(button('Undo'));
    await settle(tester);
    expect(find.text('0 moves'), findsOneWidget);
    await move(tester, 1, 3);
    await tester.tap(button('Restart level'));
    await settle(tester);
    expect(find.text('0 moves'), findsOneWidget);
    await move(tester, 1, 3);
    await tester.tap(button('Back'));
    await settle(tester);
    await tester.tap(button('Continue level 1'));
    await settle(tester);
    expect(find.text('1 move'), findsOneWidget);
  });

  testWidgets('skipping the tutorial hides it for good', (tester) async {
    final store = await launchApp(tester);
    await openLevel(tester, 1);
    await tester.tap(find.text('Skip'));
    await settle(tester);
    expect(find.text('Skip'), findsNothing);
    await launchApp(tester, store: store);
    await openLevel(tester, 2);
    expect(find.text('Skip'), findsNothing);
  });

  testWidgets('hint, shuffle and add hedge do their job', (tester) async {
    await launchApp(tester);
    await openLevel(tester, 35);
    await tester.tap(button('Hint, 5 left'));
    await settle(tester);
    expect(button('Hint, 4 left'), findsOneWidget);
    await tester.tap(button('Add hedge, 3 left'));
    await settle(tester, 1000);
    expect(hedge(loadLevels().level(35).hedgeCount + 1), findsOneWidget);
    await tester.tap(button('Shuffle, 2 left'));
    await settle(tester);
    expect(button('Shuffle, 1 left'), findsOneWidget);
  });

  testWidgets('settings toggle, and levels and garden open', (tester) async {
    await launchApp(tester);
    await tester.tap(button('Settings'));
    await settle(tester);
    await tester.tap(button('Music, on'));
    await settle(tester);
    expect(button('Music, off'), findsOneWidget);
    await tester.tap(button('Theme, Dark'));
    await settle(tester);
    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.dark,
    );
    await tester.tap(button('Theme, Light'));
    await settle(tester);
    expect(
      Theme.of(tester.element(find.text('Settings'))).brightness,
      Brightness.light,
    );
    await tester.tap(button('Close settings'));
    await settle(tester);
    await tester.tap(button('Levels'));
    await settle(tester);
    expect(button('Level 1, not finished'), findsOneWidget);
    expect(button('Level 2, locked'), findsOneWidget);
    await tester.tap(button('Back'));
    await settle(tester);
    await tester.tap(button('Garden'));
    await settle(tester);
    expect(find.text('My garden'), findsOneWidget);
  });

  const screens = {
    'small phone': Size(320, 568),
    'phone': Size(390, 844),
    'phone landscape': Size(844, 390),
    'tablet': Size(1024, 1366),
  };
  screens.forEach((name, size) {
    testWidgets('nothing overflows on a $name', (tester) async {
      await launchApp(tester, size: size);
      for (final level in [1, 17, 50, 100, 990, 1501, 1995, 2000]) {
        await openLevel(tester, level);
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await settle(tester);
      }
      for (final route in [Routes.levels, Routes.garden]) {
        tester.state<NavigatorState>(find.byType(Navigator)).pushNamed(route);
        await settle(tester);
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await settle(tester);
      }
      expect(tester.takeException(), isNull);
    });
  });
}
