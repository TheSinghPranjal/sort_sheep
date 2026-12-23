import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/sketch.dart';
import '../../../powerups/domain/power_up.dart';
import '../../../powerups/domain/power_up_manager.dart';
import '../controllers/game_controller.dart';
import '../controllers/game_view_state.dart';

/// Undo, hint, shuffle and add hedge.
class ToolBar extends ConsumerWidget {
  const ToolBar({super.key, required this.view, required this.controller});

  final GameViewState view;
  final GameController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(powerUpManagerProvider);
    final colors = AppColors.of(context);
    final game = view.game;
    final ready = game.isSettled && !game.isCompleted;

    Widget tool(
      PowerUp p,
      String icon,
      String title,
      Color color,
      VoidCallback onTap, {
      bool enabled = true,
    }) {
      if (!controller.isAvailable(p)) return const SizedBox.shrink();
      return Flexible(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: _Tool(
            icon: icon,
            title: title,
            color: color,
            badge: p.isUnlimited ? null : wallet.count(p),
            price: p.price,
            onTap: ready && enabled ? onTap : null,
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        tool(
          PowerUp.undo,
          'undo',
          'Undo',
          colors.sky,
          controller.undo,
          enabled: game.canUndo,
        ),
        tool(
          PowerUp.hint,
          'hint',
          'Hint',
          colors.butter,
          controller.hint,
          enabled: !view.isThinking,
        ),
        tool(
          PowerUp.shuffle,
          'shuffle',
          'Shuffle',
          colors.shuffle,
          controller.shuffle,
        ),
        tool(
          PowerUp.addHedge,
          'add_hedge',
          'Add hedge',
          colors.lightLeaf,
          controller.addHedge,
        ),
      ],
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.title,
    required this.color,
    required this.badge,
    required this.price,
    required this.onTap,
  });

  final String icon;
  final String title;
  final Color color;

  /// Uses left; null means unlimited, zero shows the price instead.
  final int? badge;
  final int price;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final stock = switch (badge) {
      null => '',
      0 => ', costs $price coins',
      final n => ', $n left',
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 120),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            width: double.infinity,
            child: SketchButton(
              label: '$title$stock',
              onPressed: onTap,
              color: color,
              seed: title.length,
              padding: const EdgeInsets.fromLTRB(4, 9, 4, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SketchIcon(icon, size: 34),
                  FittedBox(child: Text(title, style: text.bodyMedium)),
                ],
              ),
            ),
          ),
          if (badge != null)
            Positioned(
              right: -3,
              top: -7,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: SketchPanel(
                    radius: 14,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (badge == 0) const SketchIcon('coin', size: 14),
                        Text(
                          '${badge == 0 ? price : badge}',
                          style: text.bodyMedium?.copyWith(height: 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
