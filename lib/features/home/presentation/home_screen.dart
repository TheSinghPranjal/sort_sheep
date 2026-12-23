import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/sketch.dart';
import '../../gameplay/presentation/controllers/game_controller.dart';
import '../../garden/presentation/garden_scene.dart';
import '../../levels/domain/level_progress_service.dart';
import '../../powerups/domain/power_up_manager.dart';
import '../../settings/presentation/settings_dialog.dart';
import '../../sheep/domain/wool.dart';
import '../../sheep/presentation/idle_clock.dart';
import '../../sheep/presentation/sheep_pose.dart';
import '../../sheep/presentation/sheep_sprites.dart';
import '../../sheep/presentation/sheep_widget.dart';
import 'glossy.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void open(String route, {int? level}) =>
        Navigator.of(context).pushNamed(route, arguments: level);

    final progress = ref.watch(levelProgressProvider);
    final saved = ref.watch(savedLevelProvider);
    final next = progress.highestUnlocked;
    final coins = ref.watch(powerUpManagerProvider).coins;

    // Leaves room for the flock below it.
    Widget title(double width) => ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: const HomeImage(
        'sign',
        size: double.infinity,
        label: 'Sheep Sort, a woolly garden puzzle',
      ),
    );

    final menu = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (saved != null) ...[
          GlossyButton(
            icon: 'play',
            primary: true,
            title: 'Continue level $saved',
            style: GlossyStyle.green,
            onPressed: () => open(Routes.game, level: saved),
          ),
          const SizedBox(height: 10),
        ],
        if (saved != next) ...[
          GlossyButton(
            icon: 'play',
            primary: true,
            title: 'Play level $next',
            style: saved == null ? GlossyStyle.green : GlossyStyle.amber,
            onPressed: () => open(Routes.game, level: next),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: GlossyButton(
                icon: 'map',
                title: 'Levels',
                style: GlossyStyle.blue,
                onPressed: () => open(Routes.levels),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GlossyButton(
                icon: 'garden',
                title: 'Garden',
                style: GlossyStyle.pink,
                onPressed: () => open(Routes.garden),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: GlossyPill(
            style: GlossyStyle.cream,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlossyText(
                  '${progress.completedCount} / ${progress.levelCount} levels',
                  size: 18,
                ),
                const SizedBox(width: 16),
                const HomeImage('icon_star', size: 26),
                const SizedBox(width: 5),
                GlossyText('${progress.totalStars}', size: 18),
              ],
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      body: IdleClockScope(
        child: Stack(
          children: [
            const Positioned.fill(child: GardenScene(background: _Backdrop())),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Semantics(
                          label: '$coins coins',
                          excludeSemantics: true,
                          child: GlossyPill(
                            style: GlossyStyle.cream,
                            padding: const EdgeInsets.fromLTRB(9, 8, 16, 8),
                            child: Row(
                              children: [
                                const HomeImage('icon_coin', size: 28),
                                const SizedBox(width: 7),
                                GlossyText('$coins'),
                              ],
                            ),
                          ),
                        ),
                        PressableButton(
                          label: 'Settings',
                          onPressed: () => showSettings(context),
                          child: const GlossyPill(
                            style: GlossyStyle.cream,
                            padding: EdgeInsets.all(9),
                            child: HomeImage('icon_settings', size: 30),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) =>
                            box.maxWidth > box.maxHeight * 1.1
                            ? Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      children: [
                                        title(box.maxHeight * 1.05),
                                        const Expanded(child: _Flock()),
                                      ],
                                    ),
                                  ),
                                  Expanded(child: _menuBox(menu)),
                                ],
                              )
                            : Column(
                                children: [
                                  const SizedBox(height: 8),
                                  title(box.maxHeight * .55),
                                  const Expanded(child: _Flock()),
                                  _menuBox(menu),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuBox(Widget menu) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: SingleChildScrollView(child: menu),
    ),
  );
}

/// Sunny lawn with planting in the bottom corners, whatever the screen's shape.
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final landscape = box.maxWidth > box.maxHeight;
      final corner = (box.biggest.shortestSide * .3).clamp(0.0, 200.0);
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/home/garden_${landscape ? 'landscape' : 'portrait'}.webp',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            excludeFromSemantics: true,
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: HomeImage('corner', size: corner),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Transform.flip(
              flipX: true,
              child: HomeImage('corner', size: corner),
            ),
          ),
          ColoredBox(color: AppColors.of(context).night),
        ],
      );
    },
  );
}

/// A pyramid of sheep. Tap one and it hops.
class _Flock extends ConsumerStatefulWidget {
  const _Flock();

  @override
  ConsumerState<_Flock> createState() => _FlockState();
}

class _FlockState extends ConsumerState<_Flock> {
  // Horizontal centre, height off the ground, in sheep widths.
  static const _places = [
    (Wool.purple, -.82, .0),
    (Wool.yellow, .0, .0),
    (Wool.cyan, .82, .0),
    (Wool.pink, -.41, .62),
    (Wool.white, .41, .62),
  ];
  int? _happy;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = (box.maxWidth / 2.6)
          .clamp(0.0, box.maxHeight / 1.7)
          .clamp(0.0, 260.0);
      final height = width / SheepSprites.aspectRatio;
      final sprites = ref.watch(homeSheepSpritesProvider);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: box.maxWidth / 2 - width * 1.42,
            bottom: 4,
            child: HomeImage('meadow', size: width * 2.1),
          ),
          for (final i in const [3, 4, 0, 1, 2])
            Positioned(
              left: box.maxWidth / 2 + _places[i].$2 * width - width / 2,
              bottom: 12 + _places[i].$3 * width,
              width: width,
              height: height,
              child: GestureDetector(
                onTap: () => setState(() => _happy = _happy == i ? null : i),
                child: SheepWidget(
                  wool: _places[i].$1,
                  seed: i,
                  sprites: sprites,
                  pose: _happy == i ? SheepPose.celebrating : null,
                  joy: _happy == i ? .16 : 0,
                ),
              ),
            ),
        ],
      );
    },
  );
}
