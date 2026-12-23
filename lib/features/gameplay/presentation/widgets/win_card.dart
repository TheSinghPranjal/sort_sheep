import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../home/presentation/glossy.dart';
import '../../../rewards/domain/reward_calculator.dart';
import '../controllers/game_view_state.dart';
import 'candy.dart';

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
            child: _card(context),
          ),
        ),
      ),
    ),
  );

  Widget _card(BuildContext context) {
    final small = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: glossyInk);
    final WinSummary(:reward, :moves, :bestMoves, :gift) = widget.summary;
    return CandyCard(
      children: [
        GlossyText('Level ${widget.levelId}', size: 18),
        const FittedBox(
          fit: BoxFit.scaleDown,
          child: GlossyText('All tucked in!', size: 34),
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
                      const CandyIcon('star_empty', size: 76),
                      if (i < reward.stars)
                        Transform.scale(
                          scale: _phase(.3 + i * .18, .55 + i * .18),
                          child: const HomeImage('icon_star', size: 76),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: GlossyText('$moves moves  ·  best $bestMoves', size: 18),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const HomeImage('icon_coin', size: 32),
            const SizedBox(width: 6),
            GlossyText('+${reward.coins}', size: 24),
          ],
        ),
        if (reward.earnedBell)
          Text(
            'Golden bell! +${RewardCalculator.bellBonus} coins included',
            style: small,
            textAlign: TextAlign.center,
          ),
        if (gift)
          Text(
            'A gift: one more of each helper',
            style: small,
            textAlign: TextAlign.center,
          ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CandyRoundButton(
              icon: const CandyIcon('home', size: 34),
              label: 'Home',
              onPressed: widget.onHome,
            ),
            const SizedBox(width: 10),
            CandyRoundButton(
              icon: const CandyIcon('restart', size: 34),
              label: 'Play again',
              onPressed: widget.onReplay,
            ),
            if (widget.onNext != null) ...[
              const SizedBox(width: 10),
              CandyNextButton(
                title: 'Next',
                label: 'Next level',
                onPressed: widget.onNext,
              ),
            ],
          ],
        ),
      ],
    );
  }
}
