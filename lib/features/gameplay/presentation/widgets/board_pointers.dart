import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../../../core/widgets/sketch.dart';
import '../../../hedges/presentation/pen_geometry.dart';
import '../../../sheep/domain/wool.dart';
import '../../../sheep/presentation/sheep_pose.dart';
import '../../../sheep/presentation/sheep_widget.dart';
import 'hop_flight.dart';

/// A hand tapping on a hedge, for the tutorial.
class HandPointer extends StatefulWidget {
  const HandPointer({super.key, required this.pen});

  final Rect pen;

  @override
  State<HandPointer> createState() => _HandPointerState();
}

class _HandPointerState extends State<HandPointer>
    with SingleTickerProviderStateMixin {
  late final _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.pen.width * .62;
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeInOut,
      left: widget.pen.center.dx - size * .15,
      top: widget.pen.center.dy - size * .1,
      width: size,
      height: size,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _tap,
          builder: (_, child) => Transform.translate(
            offset: Offset(0, _tap.value * size * .22),
            child: Transform.scale(scale: 1 - _tap.value * .1, child: child),
          ),
          child: SketchIcon('hand', size: size),
        ),
      ),
    );
  }
}

/// A little ghost sheep acting out the suggested move, over and over.
class HintSheep extends StatefulWidget {
  const HintSheep({
    super.key,
    required this.wool,
    required this.fromPen,
    required this.toPen,
    required this.toSlot,
    required this.geometry,
  });

  final Wool wool;
  final Rect fromPen;
  final Rect toPen;
  final int toSlot;
  final PenGeometry geometry;

  @override
  State<HintSheep> createState() => _HintSheepState();
}

class _HintSheepState extends State<HintSheep>
    with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _loop,
      builder: (_, _) {
        final at = FlightPath(
          geometry: widget.geometry,
          fromPen: widget.fromPen,
          toPen: widget.toPen,
          toSlot: widget.toSlot,
        ).at(min(1, _loop.value * 1.3));
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fromRect(
              rect: at.box.deflate(at.box.width * .1),
              child: Opacity(
                opacity: .72 * sin(_loop.value * pi).clamp(0, .8) / .8,
                child: SheepWidget(wool: widget.wool, pose: SheepPose.midAir),
              ),
            ),
          ],
        );
      },
    ),
  );
}
