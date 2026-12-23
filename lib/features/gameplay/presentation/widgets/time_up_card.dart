import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/sketch.dart';

/// Shown when a timed level runs out.
class TimeUpCard extends StatelessWidget {
  const TimeUpCard({super.key, required this.onHome, required this.onRetry});

  final VoidCallback onHome;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ColoredBox(
      color: AppColors.of(context).barrier,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 350),
            child: SketchPanel(
              seed: 12,
              radius: 34,
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SketchIcon('timer', size: 72),
                  Text(
                    'The sun has set',
                    style: text.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'A few sheep are still out. Have another go!',
                    style: text.titleMedium,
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
                        onPressed: onHome,
                      ),
                      const SizedBox(width: 10),
                      SketchButton(
                        label: 'Try again',
                        onPressed: onRetry,
                        color: AppColors.of(context).lightLeaf,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 14,
                        ),
                        child: Text('Try again', style: text.titleLarge),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
