import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/sketch.dart';
import '../../../rewards/domain/reward_calculator.dart';
import '../controllers/game_view_state.dart';

class WinCard extends StatefulWidget {
  const WinCard({
    super.key,
    required this.levelId,
    required this.summary,
    required this.onHome,
    required this.onReplay,
    required this.onNext,
  });

  final int levelId;
  final WinSummary summary;
  final VoidCallback onHome;
  final VoidCallback onReplay;

  /// Null after the last level.
  final VoidCallback? onNext;

  @override
  State<WinCard> createState() => _WinCardState();
}

class _WinCardState extends State<WinCard> with SingleTickerProviderStateMixin {
  late final _show = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void dispose() {
    _show.dispose();
    super.dispose();
  }

  double _phase(double from, double to) => Curves.easeOutBack.transform(
    ((_show.value - from) / (to - from)).clamp(0, 1),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.of(context).barrier,
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: AnimatedBuilder(
          animation: _show,
          builder: (context, _) => Transform.scale(
            scale: .7 + .3 * _phase(0, .35),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 350),
              child: _card(context),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _card(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final WinSummary(:reward, :moves, :bestMoves, :gift) = widget.summary;
    return SketchPanel(
      seed: 9,
      radius: 34,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Level ${widget.levelId}', style: text.titleMedium),
          Text(
            'All tucked in!',
            style: text.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Semantics(
            label: '${reward.stars} of 3 stars',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: i == 1 ? 14 : 0),
                    child: Stack(
                      children: [
                        const SketchIcon('star_empty', size: 76),
                        if (i < reward.stars)
                          Transform.scale(
                            scale: _phase(.3 + i * .18, .55 + i * .18),
                            child: const SketchIcon('star', size: 76),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text('$moves moves  ·  best $bestMoves', style: text.titleMedium),
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SketchIcon('coin', size: 32),
              const SizedBox(width: 6),
              Text('+${reward.coins}', style: text.titleLarge),
            ],
          ),
          if (reward.earnedBell)
            Text(
              'Golden bell! +${RewardCalculator.bellBonus} coins included',
              style: text.bodyMedium,
              textAlign: TextAlign.center,
            ),
          if (gift)
            Text(
              'A gift: one more of each helper',
              style: text.bodyMedium,
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SketchButton.icon(
                'home',
                label: 'Home',
                size: 34,
                onPressed: widget.onHome,
              ),
              const SizedBox(width: 10),
              SketchButton.icon(
                'restart',
                label: 'Play again',
                size: 34,
                onPressed: widget.onReplay,
              ),
              if (widget.onNext != null) ...[
                const SizedBox(width: 10),
                SketchButton(
                  label: 'Next level',
                  onPressed: widget.onNext,
                  color: AppColors.of(context).lightLeaf,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                  child: Text('Next', style: text.titleLarge),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
