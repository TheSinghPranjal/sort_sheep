// Plays the real app on a device: flutter test integration_test -d <device>
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sort_sheep/main.dart' as game;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('wins level 1, and an unfinished level 2 survives a relaunch', (
    tester,
  ) async {
    final problems = <String>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      if (message != null && message.contains('unavailable')) {
        problems.add(message);
      }
      original(message, wrapWidth: wrapWidth);
    };

    Future<void> settle([int ms = 800]) async {
      for (var t = 0; t < ms; t += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> launch() async {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(game.main);
      await settle(1500);
    }

    Future<void> move(int from, int to) async {
      for (final n in [from, to]) {
        await tester.tap(find.bySemanticsLabel(RegExp('^Hedge $n,')));
        await settle(300);
      }
      await settle(1500);
    }

    await Hive.initFlutter();
    await Hive.deleteBoxFromDisk('sheep_sort');
    await launch();
    await tester.tap(find.bySemanticsLabel('Play level 1'));
    await settle();
    await move(1, 3);
    await move(2, 1);
    await move(3, 2);
    await settle(2500);
    expect(find.text('All tucked in!'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Next level'));
    await settle();
    await move(1, 3);
    expect(find.text('1 move'), findsOneWidget);

    await Hive.close();
    await launch();
    expect(find.text('1 / 2000 levels'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Continue level 2'));
    await settle();
    expect(find.text('1 move'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await settle(3000); // let the last sounds finish
    debugPrint = original;
    expect(problems, isEmpty);
  });
}
