import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/sketch.dart';
import '../../../garden/presentation/garden_scene.dart';
import '../../../levels/domain/level_config.dart';
import '../../../levels/domain/level_progress_service.dart';
import '../../../powerups/domain/power_up_manager.dart';
import '../../../settings/presentation/settings_dialog.dart';
import '../../../tutorial/domain/tutorial.dart';
import '../controllers/game_clock.dart';
import '../controllers/game_controller.dart';
import '../controllers/game_view_state.dart';
import '../widgets/game_board.dart';
import '../widgets/time_up_card.dart';
import '../widgets/tool_bar.dart';
import '../widgets/win_card.dart';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key, required this.levelId});

  final int levelId;

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  /// A timed level waits while the app is in the background.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final game = ref.read(gameControllerProvider(widget.levelId).notifier);
    _lifecycle = AppLifecycleListener(
      onHide: () => game.setPaused('background', true),
      onShow: () => game.setPaused('background', false),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final levelId = widget.levelId;
    final provider = gameControllerProvider(levelId);
    final view = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final navigator = Navigator.of(context);

    ref.watch(tutorialProvider);
    final inTutorial = ref.read(tutorialProvider.notifier).isActive(levelId);
    final step = inTutorial ? const TutorialGuide().stepFor(view.game) : null;

    void goHome() => navigator.popUntil((route) => route.isFirst);
    void openLevels() =>
        navigator.pushNamedAndRemoveUntil(Routes.levels, (r) => r.isFirst);
    Future<void> openSettings() async {
      controller.setPaused('settings', true);
      await showSettings(context, onHome: goHome, onLevels: openLevels);
      if (context.mounted) controller.setPaused('settings', false);
    }

    final hasNext = levelId < ref.read(levelRepositoryProvider).levelCount;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: GardenScene(calm: true)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
              child: Column(
                children: [
                  _Header(
                    view: view,
                    onBack: () => navigator.maybePop(),
                    onRestart: view.game.isCompleted
                        ? null
                        : controller.restart,
                    onSettings: openSettings,
                  ),
                  SizedBox(
                    height: 64,
                    child: Center(
                      child: _Notice(
                        message: view.message,
                        fallback: step?.text ?? _about(view.level),
                        onSkip: inTutorial && view.message == null
                            ? ref.read(tutorialProvider.notifier).skipAll
                            : null,
                      ),
                    ),
                  ),
                  Expanded(
                    child: GameBoard(
                      view: view,
                      onTapHedge: controller.tapHedge,
                      tutorial: step,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ToolBar(view: view, controller: controller),
                ],
              ),
            ),
          ),
          if (view.game.isTimeUp)
            Positioned.fill(
              child: TimeUpCard(onHome: goHome, onRetry: controller.restart),
            ),
          if (view.win case final win?)
            Positioned.fill(
              child: WinCard(
                levelId: levelId,
                summary: win,
                onHome: goHome,
                onReplay: () => ref.invalidate(provider),
                onNext: hasNext
                    ? () => navigator.pushReplacementNamed(
                        Routes.game,
                        arguments: levelId + 1,
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }

  /// What is special about this level. New ideas are explained in the first
  /// hundred levels; after that the player knows them.
  String? _about(LevelConfig level) {
    final isNew = level.levelId <= 100;
    if (level.timeLimitSeconds != null) {
      return 'Tuck everyone in before the sun sets!';
    }
    if (isNew && level.isMystery) {
      return 'Shy sheep show their color once on top.';
    }
    if (isNew && level.hedgeCapacity > 4) {
      return 'Tall hedges! Each one holds ${level.hedgeCapacity} matching sheep.';
    }
    return switch (level.optionalMoveLimit) {
      final limit? => 'Golden bell: finish in $limit moves or fewer',
      null => null,
    };
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.view,
    required this.onBack,
    required this.onRestart,
    required this.onSettings,
  });

  final GameViewState view;
  final VoidCallback onBack;
  final VoidCallback? onRestart;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        SketchButton.icon('back', label: 'Back', size: 24, onPressed: onBack),
        const SizedBox(width: 8),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Level ${view.level.levelId}',
                  style: text.titleLarge?.copyWith(height: 1),
                ),
                Row(
                  children: [
                    Text(
                      view.game.moveCount == 1
                          ? '1 move'
                          : '${view.game.moveCount} moves',
                      style: text.bodyMedium?.copyWith(height: 1.1),
                    ),
                    if (view.game.remainingSeconds case final left?) ...[
                      const SizedBox(width: 8),
                      const SketchIcon('timer', size: 18),
                      const SizedBox(width: 3),
                      Text(
                        '${left ~/ 60}:${'${left % 60}'.padLeft(2, '0')}',
                        style: text.bodyMedium?.copyWith(
                          height: 1.1,
                          color: left <= 20
                              ? AppColors.of(context).alarm
                              : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        CoinTag(ref.watch(powerUpManagerProvider).coins),
        const SizedBox(width: 6),
        SketchButton.icon(
          'restart',
          label: 'Restart level',
          size: 24,
          onPressed: onRestart,
        ),
        const SizedBox(width: 6),
        SketchButton.icon(
          'settings',
          label: 'Settings',
          size: 24,
          onPressed: onSettings,
        ),
      ],
    );
  }
}

/// One line of help: a short-lived message, otherwise the [fallback].
class _Notice extends StatefulWidget {
  const _Notice({
    required this.message,
    required this.fallback,
    required this.onSkip,
  });

  final GameMessage? message;
  final String? fallback;
  final VoidCallback? onSkip;

  @override
  State<_Notice> createState() => _NoticeState();
}

class _NoticeState extends State<_Notice> {
  Timer? _timer;
  GameMessage? _visible;

  @override
  void didUpdateWidget(_Notice old) {
    super.didUpdateWidget(old);
    if (identical(widget.message, old.message)) return;
    _timer?.cancel();
    _visible = widget.message;
    if (_visible != null) {
      _timer = Timer(
        GameTimings.message,
        () => setState(() => _visible = null),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = _visible?.text ?? widget.fallback;
    final colors = AppColors.of(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: line == null
          ? const SizedBox.shrink()
          : Semantics(
              key: ValueKey(line),
              liveRegion: true,
              child: SketchPanel(
                seed: 3,
                color: _visible != null ? colors.butter : colors.paper,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 9,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        line,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyLarge?.copyWith(height: 1.05),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                      ),
                    ),
                    if (widget.onSkip != null)
                      TextButton(
                        onPressed: widget.onSkip,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 36),
                          padding: const EdgeInsets.only(left: 10),
                          foregroundColor: colors.darkLeaf,
                        ),
                        child: const Text('Skip'),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
