import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../../hedges/presentation/pen_geometry.dart';
import '../../../sheep/domain/wool.dart';
import '../../../sheep/presentation/sheep_pose.dart';
import '../../../sheep/presentation/sheep_widget.dart';
import '../controllers/game_view_state.dart';

/// The way from one pen to another: up out of the top, across above the hedges
/// in an arc, and straight down into place.
class FlightPath {
  FlightPath({
    required PenGeometry geometry,
    required Rect fromPen,
    required Rect toPen,
    required int toSlot,

    /// Null when the sheep is already raised.
    int? fromSlot,
  }) : _arc = fromPen.width * .38 {
    Rect inPen(Rect local, Rect pen) =>
        PenGeometry.scale(local, pen.width).shift(pen.topLeft);
    _above = inPen(geometry.raised, fromPen);
    _start = fromSlot == null
        ? _above
        : inPen(geometry.slot(fromSlot), fromPen);
    _aboveTarget = inPen(geometry.raised, toPen);
    _end = inPen(geometry.slot(toSlot), toPen);

    // Time follows distance, but a hop next door still gets to show its arc.
    final rise = _start.top - _above.top;
    final across = max(
      (_aboveTarget.center - _above.center).distance,
      fromPen.width * 1.4,
    );
    final drop = (_end.top - _aboveTarget.top) * .85;
    _risen = rise / (rise + across + drop);
    _crossed = (rise + across) / (rise + across + drop);
  }

  final double _arc;
  late final Rect _start, _above, _aboveTarget, _end;
  late final double _risen, _crossed;

  ({Rect box, double tilt, bool dropping}) at(double t) {
    if (t < _risen) {
      final p = Curves.easeOut.transform(t / _risen);
      return (box: Rect.lerp(_start, _above, p)!, tilt: 0, dropping: false);
    }
    if (t < _crossed) {
      final p = Curves.easeInOut.transform((t - _risen) / (_crossed - _risen));
      final direction = (_aboveTarget.left - _above.left).sign;
      return (
        box: Rect.lerp(
          _above,
          _aboveTarget,
          p,
        )!.translate(0, -sin(p * pi) * _arc),
        tilt: direction * sin(p * pi) * .16,
        dropping: false,
      );
    }
    final p = Curves.easeIn.transform((t - _crossed) / (1 - _crossed));
    return (box: Rect.lerp(_aboveTarget, _end, p)!, tilt: 0, dropping: p < 1);
  }
}

/// The travelling sheep, one close behind the other, above every hedge.
class HopFlight extends StatefulWidget {
  const HopFlight({
    super.key,
    required this.hop,
    required this.geometry,
    required this.fromPen,
    required this.toPen,
  });

  final HopTransition hop;
  final PenGeometry geometry;
  final Rect fromPen;
  final Rect toPen;

  @override
  State<HopFlight> createState() => _HopFlightState();
}

class _HopFlightState extends State<HopFlight>
    with SingleTickerProviderStateMixin {
  late final _flight = AnimationController(
    vsync: this,
    duration: widget.hop.duration,
  )..forward();

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hop = widget.hop;
    final paths = [
      for (var i = 0; i < hop.sheep.length; i++)
        FlightPath(
          geometry: widget.geometry,
          fromPen: widget.fromPen,
          toPen: widget.toPen,
          fromSlot: i == 0 && hop.isRaised ? null : hop.fromTopSlot - i,
          toSlot: hop.toFirstSlot + i,
        ),
    ];
    return AnimatedBuilder(
      animation: _flight,
      builder: (context, _) {
        final elapsed = hop.duration * _flight.value;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = hop.sheep.length - 1; i >= 0; i--)
              _sheep(hop, i, paths[i], hop.progressOf(i, elapsed)),
          ],
        );
      },
    );
  }

  Widget _sheep(HopTransition hop, int i, FlightPath path, double t) {
    final at = path.at(t);
    return Positioned.fromRect(
      rect: at.box,
      child: Transform.rotate(
        angle: at.tilt,
        child: SheepWidget(
          wool: Wool.of(hop.sheep[i].colorId),
          seed: hop.sheep[i].id,
          pose: switch (t) {
            0 => null,
            < .08 => SheepPose.hopStart,
            1 => SheepPose.happy,
            _ => SheepPose.midAir,
          },
          squash: at.dropping ? -.06 : 0,
        ),
      ),
    );
  }
}
