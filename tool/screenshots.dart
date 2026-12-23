// Renders real screens to PNG for a visual check:
//   flutter test tool/screenshots.dart --dart-define=OUT=/some/folder
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sort_sheep/app/app.dart';
import 'package:sort_sheep/app/router.dart';
import 'package:sort_sheep/core/audio/audio_manager.dart';
import 'package:sort_sheep/core/storage/json_store.dart';
import 'package:sort_sheep/features/garden/domain/garden_controller.dart'
    as garden;
import 'package:sort_sheep/features/gameplay/domain/services/puzzle_solver_service.dart';
import 'package:sort_sheep/features/gameplay/domain/services/shuffle_service.dart';
import 'package:sort_sheep/features/gameplay/presentation/controllers/game_controller.dart';
import 'package:sort_sheep/features/gameplay/presentation/widgets/time_up_card.dart';
import 'package:sort_sheep/features/garden/presentation/garden_scene.dart';
import 'package:sort_sheep/features/levels/domain/level_progress_service.dart';
import 'package:sort_sheep/features/powerups/domain/power_up_manager.dart';
import 'package:sort_sheep/features/settings/domain/settings_controller.dart';
import 'package:sort_sheep/features/sheep/presentation/sheep_sprites.dart';

import '../test/unit/support.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/screenshots');

void main() {
  const sizes = {
    'phone': Size(402, 874),
    'landscape': Size(874, 402),
    'tablet': Size(820, 1180),
  };
  sizes.forEach(
    (name, size) => testWidgets(name, (tester) => _shoot(tester, name, size)),
  );
}

Future<void> _shoot(WidgetTester tester, String name, Size size) async {
  tester.view
    ..physicalSize = size * 2
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  for (final (family, file) in const [
    ('PatrickHand', 'PatrickHand-Regular'),
    ('FrederickaTheGreat', 'FrederickatheGreat-Regular'),
    ('Grandstander', 'Grandstander'),
  ]) {
    final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
  final sprites = (await tester.runAsync(SheepSprites.load))!;
  final homeSprites = (await tester.runAsync(SheepSprites.loadHome))!;
  final boundary = GlobalKey();
  final container = ProviderContainer(
    overrides: [
      jsonStoreProvider.overrideWithValue(MemoryStore()),
      levelRepositoryProvider.overrideWithValue(loadLevels()),
      audioManagerProvider.overrideWithValue(SilentAudioManager()),
      sheepSpritesProvider.overrideWithValue(sprites),
      homeSheepSpritesProvider.overrideWithValue(homeSprites),
      shuffleRunnerProvider.overrideWithValue(
        (hedges) async => const ShuffleService().shuffle(hedges, Random(1)),
      ),
      solverRunnerProvider.overrideWithValue(
        (h) async => const PuzzleSolverService().solve(h),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(key: boundary, child: const SheepSortApp()),
    ),
  );
  await tester.runAsync(() async {
    for (final f in Directory(
      'assets/images',
    ).listSync(recursive: true).whereType<File>()) {
      if (f.path.endsWith('.webp') && !f.path.contains('/sheep/')) {
        await precacheImage(AssetImage(f.path), boundary.currentContext!);
      }
    }
  });

  Future<void> wait(int ms) async {
    for (var t = 0; t < ms; t += 25) {
      await tester.pump(const Duration(milliseconds: 25));
    }
  }

  Future<void> shot(String title) => tester.runAsync(() async {
    final image =
        await (boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$out/${name}_$title.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });

  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  Future<void> open(String route, [int? level]) async {
    navigator.pushNamed(route, arguments: level);
    await wait(700);
  }

  GameController game(int level) =>
      container.read(gameControllerProvider(level).notifier);
  Future<void> move(int level, int from, int to) async {
    game(level).tapHedge(from);
    await wait(250);
    game(level).tapHedge(to);
  }

  await wait(500);
  await shot('home');
  await open(Routes.game, 1);
  await shot('level1');
  game(1).tapHedge(0);
  await wait(300);
  await shot('level1_raised');
  game(1).tapHedge(2);
  await wait(150);
  await shot('level1_crossing');
  await wait(200);
  await shot('level1_dropping');
  await wait(600);
  await move(1, 1, 0);
  await wait(900);
  await shot('level1_closing');
  await wait(800);
  await move(1, 2, 1);
  await wait(2000);
  await shot('level1_celebration');
  await wait(2500);
  await shot('level1_win');
  navigator.pop();
  await open(Routes.game, 2);
  game(2).tapHedge(0);
  await wait(300);
  await shot('level2_marks');
  navigator.pop();
  await wait(400);
  await open(Routes.game, 25);
  await game(25).hint();
  await wait(600);
  await shot('level25_hint');
  navigator.pop();
  await wait(400);
  for (final level in [6, 17, 30, 100, 990, 1495, 1501, 1995, 2000]) {
    await open(Routes.game, level);
    await shot('level$level');
    navigator.pop();
    await wait(400);
  }
  await open(Routes.game, 2);
  await move(2, 0, 2);
  await wait(230);
  await shot('level2_pair');
  navigator.pop();
  await wait(400);

  final progress = container.read(levelProgressProvider.notifier);
  for (var i = 2; i < 24; i++) {
    progress.recordWin(i, stars: 1 + i % 3, moves: 20);
  }
  container.read(powerUpManagerProvider.notifier).earn(2000);
  await open(Routes.levels);
  await shot('levels');
  navigator.pop();
  await wait(400);
  progress.recordWin(1203, stars: 2, moves: 50);
  await open(Routes.levels);
  await shot('levels_far');
  navigator.pop();
  await wait(400);
  garden.Decoration.values.forEach(
    container.read(garden.gardenProvider.notifier).buy,
  );
  await open(Routes.garden);
  await shot('garden');
  navigator.pop();
  await wait(400);
  await open(Routes.game, 40);
  await tester.tap(find.bySemanticsLabel('Settings').last);
  await wait(600);
  await shot('settings');
  navigator.pop();
  await wait(400);
  navigator.push(
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const GardenScene(calm: true),
            TimeUpCard(onHome: () {}, onRetry: () {}),
          ],
        ),
      ),
    ),
  );
  await wait(700);
  await shot('time_up');
  navigator.pop();
  await wait(400);
  navigator.pop();
  await wait(400);
  await open(Routes.game, 35);
  await shot('level35_decorated');
  navigator.pop();
  await wait(400);
  await shot('home_progress');
  container.read(settingsProvider.notifier).setTheme(ThemePreference.dark);
  await open(Routes.game, 6);
  await shot('level6_dark');
  navigator.pop();
  await wait(400);
  await open(Routes.levels);
  await shot('levels_dark');
  navigator.pop();
  await wait(400);
  await open(Routes.garden);
  await shot('garden_dark');
  navigator.pop();
  await wait(400);
  await tester.pumpWidget(const SizedBox());
}
