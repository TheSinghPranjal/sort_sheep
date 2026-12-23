import 'package:flutter/material.dart' hide Decoration;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_manager.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/sketch.dart';
import '../../powerups/domain/power_up_manager.dart';
import '../domain/garden_controller.dart';
import 'garden_scene.dart';

/// Spend coins on the garden and arrange it by dragging.
class GardenScreen extends ConsumerWidget {
  const GardenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final garden = ref.watch(gardenProvider);
    final coins = ref.watch(powerUpManagerProvider).coins;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: GardenScene(editable: true)),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      SketchButton.icon(
                        'back',
                        label: 'Back',
                        onPressed: () => Navigator.maybePop(context),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text('My garden', style: text.headlineMedium),
                        ),
                      ),
                      CoinTag(coins),
                    ],
                  ),
                ),
                const Spacer(),
                SketchPanel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 9,
                  ),
                  child: Text(
                    garden.isEmpty
                        ? 'Solve puzzles to earn coins for your garden'
                        : 'Drag things where you like them',
                    style: text.bodyLarge,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 158,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    itemCount: Decoration.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final d = Decoration.values[i];
                      return _ShopCard(
                        d,
                        placed: garden[d],
                        affordable: coins >= d.price,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopCard extends ConsumerWidget {
  const _ShopCard(
    this.decoration, {
    required this.placed,
    required this.affordable,
  });

  final Decoration decoration;
  final PlacedDecoration? placed;
  final bool affordable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final shop = ref.read(gardenProvider.notifier);
    final owned = placed != null;
    final status = !owned
        ? '${decoration.price}'
        : placed!.visible
        ? 'Put away'
        : 'Put out';
    return SizedBox(
      width: 128,
      child: SketchButton(
        label: owned
            ? '${decoration.title}, $status'
            : 'Buy ${decoration.title} for ${decoration.price} coins',
        seed: decoration.index + 1,
        color: owned
            ? AppColors.of(context).lightLeaf
            : AppColors.of(context).paper,
        onPressed: owned
            ? () => shop.toggle(decoration)
            : affordable
            ? () {
                if (shop.buy(decoration)) {
                  ref.read(audioManagerProvider).play(Sfx.bloom);
                }
              }
            : null,
        child: Column(
          children: [
            Expanded(
              child: Image.asset(
                'assets/images/decorations/${decoration.asset}.webp',
                fit: BoxFit.contain,
              ),
            ),
            FittedBox(child: Text(decoration.title, style: text.bodyMedium)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!owned) const SketchIcon('coin', size: 20),
                const SizedBox(width: 4),
                Text(status, style: text.titleMedium?.copyWith(height: 1.1)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
