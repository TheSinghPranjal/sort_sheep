import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/wool.dart';
import 'idle_clock.dart';
import 'sheep_pose.dart';
import 'sheep_sprites.dart';

/// One sheep, drawn to fill its box with its hooves near the bottom edge.
/// Needs an [IdleClockScope] above it.
class SheepWidget extends ConsumerWidget {
  const SheepWidget({
    super.key,
    required this.wool,
    this.seed = 0,
    this.pose,
    this.squash = 0,
    this.joy = 0,
    this.isShy = false,
    this.sprites,
  });

  final Wool wool;

  /// Varies the idle behaviour between sheep.
  final int seed;

  /// Null lets the sheep idle.
  final SheepPose? pose;

  /// Positive flattens, negative stretches.
  final double squash;

  /// Height of continuous happy bouncing, as a fraction of the sheep.
  final double joy;

  /// Hides the colour behind a question mark.
  final bool isShy;

  /// Draws from these sheets instead of the usual ones.
  final SheepSprites? sprites;

  @override
  Widget build(BuildContext context, WidgetRef ref) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _SheepPainter(
        sprites: sprites ?? ref.watch(sheepSpritesProvider),
        clock: IdleClockScope.of(context),
        sheep: this,
      ),
    ),
  );
}

class _SheepPainter extends CustomPainter {
  _SheepPainter({
    required this.sprites,
    required this.clock,
    required this.sheep,
  }) : super(repaint: clock);

  final SheepSprites sprites;
  final IdleClock clock;
  final SheepWidget sheep;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.seconds;
    final pose =
        sheep.pose ?? idlePose(t, sheep.seed, sinceTouch: clock.sinceTouch);
    final breath = sin(t * 2.2 + sheep.seed) * .012;
    final hop = sin(t * 7 + sheep.seed * .9).abs() * sheep.joy;
    final ground = size.height * .96;
    canvas
      ..translate(size.width / 2, ground - hop * size.height)
      ..scale(1 + sheep.squash * .7 - breath * .5, 1 - sheep.squash + breath)
      ..translate(-size.width / 2, -ground);
    if (sheep.isShy) {
      sprites.drawShy(canvas, Offset.zero & size);
    } else {
      sprites.draw(canvas, Offset.zero & size, sheep.wool, pose);
    }
  }

  @override
  bool shouldRepaint(_SheepPainter old) =>
      old.sprites != sprites ||
      old.sheep.wool != sheep.wool ||
      old.sheep.pose != sheep.pose ||
      old.sheep.isShy != sheep.isShy ||
      old.sheep.squash != sheep.squash ||
      old.sheep.joy != sheep.joy;
}
