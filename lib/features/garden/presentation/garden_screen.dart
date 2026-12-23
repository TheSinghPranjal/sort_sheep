import 'package:flutter/material.dart' hide Decoration;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/audio_manager.dart';
import '../../gameplay/presentation/widgets/candy.dart';
import '../../home/presentation/glossy.dart';
import '../../powerups/domain/power_up_manager.dart';
import '../domain/garden_controller.dart';
import 'garden_scene.dart';

/// Spend coins on the garden and arrange it by dragging.
class GardenScreen extends ConsumerWidget {
  const GardenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: LeafSign(
                            onBack: () => Navigator.maybePop(context),
                            child: const GlossyText('My garden', size: 26),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      CandyCoins(coins),
                    ],
                  ),
                ),
                const Spacer(),
                CandyPanel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 9,
                  ),
                  child: Text(
                    garden.isEmpty
                        ? 'Solve puzzles to earn coins for your garden'
                        : 'Drag things where you like them',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: glossyInk),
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
    final shop = ref.read(gardenProvider.notifier);
    final owned = placed != null;
    final status = !owned
        ? '${decoration.price}'
        : placed!.visible
        ? 'Put away'
        : 'Put out';
    return SizedBox(
      width: 128,
      child: CandyButton(
        label: owned
            ? '${decoration.title}, $status'
            : 'Buy ${decoration.title} for ${decoration.price} coins',
        color: owned ? CandyColor.leaf : CandyColor.cream,
        fade: .6,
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: GlossyText(decoration.title, size: 16),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!owned) const HomeImage('icon_coin', size: 20),
                const SizedBox(width: 4),
                GlossyText(status, size: owned ? 15 : 19),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
