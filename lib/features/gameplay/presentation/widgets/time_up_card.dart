import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../home/presentation/glossy.dart';
import 'candy.dart';

/// Shown when a timed level runs out.
class TimeUpCard extends StatelessWidget {
  const TimeUpCard({super.key, required this.onHome, required this.onRetry});

  final VoidCallback onHome;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.of(context).barrier,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: CandyCard(
            children: [
              const CandyIcon('timer', size: 72),
              const SizedBox(height: 6),
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: GlossyText('The sun has set', size: 32),
              ),
              const SizedBox(height: 6),
              Text(
                'A few sheep are still out. Have another go!',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: glossyInk),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    CandyRoundButton(
                      icon: const CandyIcon('home', size: 34),
                      label: 'Home',
                      onPressed: onHome,
                    ),
                    const SizedBox(width: 10),
                    CandyNextButton(
                      title: 'Try again',
                      label: 'Try again',
                      onPressed: onRetry,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
