import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/sketch.dart';
import '../../gameplay/presentation/widgets/candy.dart';
import '../../gameplay/domain/entities/hedge.dart';
import '../../gameplay/domain/entities/sheep.dart';
import '../../gameplay/presentation/controllers/game_clock.dart';
import '../../sheep/domain/wool.dart';
import '../../sheep/presentation/sheep_pose.dart';
import '../../sheep/presentation/sheep_widget.dart';
import 'pen_geometry.dart';

enum HedgeHighlight { none, selected, hintSource, hintTarget }

/// A garden pen with its sheep. Draws what it is told; knows no rules.
class HedgeEnclosureWidget extends StatefulWidget {
  const HedgeEnclosureWidget({
    super.key,
    required this.hedge,
    required this.width,
    this.onTap,
    this.highlight = HedgeHighlight.none,
    this.flyingSheepIds = const {},
    this.hidden = const {},
    this.shakeEvent,
    this.mark,
    this.growIn = false,
    this.celebrate = false,
  });

  final Hedge hedge;
  final double width;
  final VoidCallback? onTap;
  final HedgeHighlight highlight;

  /// Sheep that belong here but are still in the air, so they are not drawn.
  final Set<int> flyingSheepIds;

  /// Shy sheep: drawn without giving their colour away.
  final Set<int> hidden;

  /// A new object means "shake once".
  final Object? shakeEvent;

  /// Tutorial: true shows a check, false a cross.
  final bool? mark;

  /// Sprout out of the ground on first appearance.
  final bool growIn;
  final bool celebrate;

  @override
  State<HedgeEnclosureWidget> createState() => _HedgeEnclosureWidgetState();
}

class _HedgeEnclosureWidgetState extends State<HedgeEnclosureWidget>
    with TickerProviderStateMixin {
  late final _gate = AnimationController(
    vsync: this,
    duration: GameTimings.close,
    reverseDuration: GameTimings.reopen,
    value: widget.hedge.state == HedgeState.closed ? 1 : 0,
  );
  late final _shake = AnimationController(
    vsync: this,
    duration: GameTimings.shake,
    value: 1,
  );
  late final _land = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
    value: 1,
  );
  late final _grow = AnimationController(
    vsync: this,
    duration: GameTimings.grow,
    value: widget.growIn ? 0 : 1,
  );
  late final _geometry = PenGeometry(widget.hedge.capacity);
  var _landed = const <int>{};
  late final _all = Listenable.merge([_gate, _shake, _land, _grow]);

  @override
  void initState() {
    super.initState();
    if (widget.hedge.state == HedgeState.closing) _gate.forward();
    _grow.forward();
  }

  @override
  void didUpdateWidget(HedgeEnclosureWidget old) {
    super.didUpdateWidget(old);
    switch (widget.hedge.state) {
      case HedgeState.closing:
        if (old.hedge.state != HedgeState.closing) _gate.forward(from: 0);
      case HedgeState.closed:
        // Normally already there; otherwise finish whatever is left.
        if (!_gate.isAnimating) _gate.value = 1;
      default:
        if (_gate.value > 0 && _gate.status != AnimationStatus.reverse) {
          _gate.reverse();
        }
    }
    if (widget.shakeEvent != null &&
        !identical(widget.shakeEvent, old.shakeEvent)) {
      _shake.forward(from: 0);
    }
    if (widget.flyingSheepIds.isEmpty &&
        old.flyingSheepIds.contains(widget.hedge.top?.id)) {
      _landed = old.flyingSheepIds;
      _land.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _gate.dispose();
    _shake.dispose();
    _land.dispose();
    _grow.dispose();
    super.dispose();
  }

  bool get _isSelected => widget.highlight == HedgeHighlight.selected;

  String get _semanticLabel {
    final sheep = widget.hedge.sheep.reversed.map(
      (s) => widget.hidden.contains(s.id) ? 'shy' : Wool.of(s.colorId).name,
    );
    final content = sheep.isEmpty
        ? 'empty'
        : 'from the top: ${sheep.join(', ')}';
    return 'Hedge ${widget.hedge.id + 1}, ${widget.hedge.isLocked ? 'closed, ' : ''}$content';
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    return Semantics(
      button: true,
      selected: _isSelected,
      label: _semanticLabel,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: SizedBox(
          width: width,
          height: width / _geometry.aspectRatio,
          child: AnimatedBuilder(
            animation: _all,
            builder: (context, _) {
              final shake =
                  sin(_shake.value * pi * 6) * (1 - _shake.value) * width * .05;
              final grown = Curves.easeOutBack.transform(_grow.value);
              return Transform.translate(
                offset: Offset(shake, 0),
                child: Transform.scale(
                  scaleX: .6 + .4 * grown,
                  scaleY: grown,
                  alignment: Alignment.bottomCenter,
                  child: Stack(clipBehavior: Clip.none, children: _layers()),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _layers() {
    final sheep = widget.hedge.sheep;
    return [
      if (widget.highlight != HedgeHighlight.none)
        Positioned.fill(child: _Halo(widget.highlight, seed: widget.hedge.id)),
      Positioned.fill(child: _PenImage('pen_back_${_geometry.capacity}')),
      // Top first, so each lower sheep's fleece overlaps the hooves above it.
      for (var i = sheep.length - 1; i >= 0; i--)
        if (!widget.flyingSheepIds.contains(sheep[i].id)) _sheepAt(i, sheep[i]),
      Positioned.fill(child: _PenImage('pen_front_${_geometry.capacity}')),
      if (_gate.value > 0) ..._closingLayers(),
      if (widget.mark case final ok?)
        Align(
          alignment: const Alignment(0, -.95),
          child: CandyIcon(ok ? 'check' : 'cross', size: widget.width * .42),
        ),
    ];
  }

  Widget _sheepAt(int slot, Sheep sheep) {
    final isTop = slot == widget.hedge.sheep.length - 1;
    final lifted = isTop && _isSelected;
    final box = PenGeometry.scale(
      lifted ? _geometry.raised : _geometry.slot(slot),
      widget.width,
    );
    final land = _land.value;
    final landing = land < 1 && _landed.contains(sheep.id);
    final closing =
        _gate.isAnimating && _gate.status == AnimationStatus.forward;
    // The happy bounce comes first; the gate swings after it.
    final bounce = closing
        ? sin(min(1, _gate.value / .5) * pi * 2).abs() * .10
        : 0.0;

    return AnimatedPositioned.fromRect(
      key: ValueKey(sheep.id),
      rect: box.translate(0, -bounce * box.height),
      duration: lifted || (isTop && !landing && !closing)
          ? GameTimings.lift
          : Duration.zero,
      curve: Curves.easeOut,
      child: SheepWidget(
        wool: Wool.of(sheep.colorId),
        seed: sheep.id,
        isShy: widget.hidden.contains(sheep.id),
        squash: landing ? sin(land * pi * 2.5) * (1 - land) * .20 : 0,
        joy: widget.celebrate ? .10 : 0,
        pose: switch (null) {
          _ when widget.celebrate => SheepPose.celebrating,
          _ when closing =>
            sheep.id.isEven ? SheepPose.celebrating : SheepPose.happy,
          _ when lifted => SheepPose.selected,
          _ when landing => land < .35 ? SheepPose.landing : SheepPose.bouncing,
          _ when isTop && _shake.isAnimating => SheepPose.surprised,
          _ when widget.hedge.isLocked => SheepPose.happy,
          _ => null,
        },
      ),
    );
  }

  List<Widget> _closingLayers() {
    final t = _gate.value;
    final width = widget.width;
    double phase(double from, double to, Curve curve) =>
        curve.transform(((t - from) / (to - from)).clamp(0, 1));
    final grow = phase(.15, .7, Curves.easeOutBack);
    final swing = phase(.4, .85, Curves.easeOutBack);
    final badge = phase(.75, 1, Curves.easeOutBack);

    return [
      // Branches reach up from both sides and meet in an arch.
      Positioned.fromRect(
        rect: PenGeometry.scale(_geometry.arch, width),
        child: Transform.scale(
          scaleX: .8 + .2 * grow,
          scaleY: grow,
          alignment: Alignment.bottomCenter,
          child: const _PenImage('arch'),
        ),
      ),
      // Hinged on the left post.
      Positioned.fromRect(
        rect: PenGeometry.scale(_geometry.gate, width),
        child: Transform(
          alignment: Alignment.centerLeft,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .6 / width)
            ..rotateY((1 - swing) * -pi * .49),
          child: const _PenImage('gate'),
        ),
      ),
      Positioned.fromRect(
        rect: PenGeometry.scale(_geometry.badge, width),
        child: Transform.rotate(
          angle: (1 - badge) * -1.2,
          child: Transform.scale(scale: badge, child: const _PenImage('badge')),
        ),
      ),
      if (_gate.status == AnimationStatus.forward && t < 1)
        for (var i = 0; i < 7; i++) _floater(i, t),
    ];
  }

  /// Hearts and leaves drifting up out of the pen.
  Widget _floater(int i, double t) {
    final p = ((t - i * .05) / .65).clamp(0.0, 1.0);
    final size = widget.width * (i.isEven ? .17 : .14);
    final height = widget.width / _geometry.aspectRatio;
    return Positioned(
      left:
          widget.width * (.12 + i * .11) + sin(p * 5 + i) * widget.width * .06,
      top: height * (.55 - p * (.55 + i % 3 * .08)),
      child: Opacity(
        opacity: sin(p * pi),
        child: Transform.rotate(
          angle: sin(p * 4 + i) * .5,
          child: Image.asset(
            'assets/images/effects/${i.isEven ? 'heart' : 'leaf'}.webp',
            width: size,
          ),
        ),
      ),
    );
  }
}

class _PenImage extends StatelessWidget {
  const _PenImage(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/hedges/$name.webp',
    fit: BoxFit.fill,
    filterQuality: FilterQuality.medium,
    gaplessPlayback: true,
    excludeFromSemantics: true,
  );
}

/// A soft glow with a pencilled ring.
class _Halo extends StatelessWidget {
  const _Halo(this.highlight, {required this.seed});

  final HedgeHighlight highlight;
  final int seed;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _HaloPainter(
      highlight == HedgeHighlight.hintTarget
          ? const Color(0xFF12B5FF)
          : AppColors.of(context).gold,
      seed,
    ),
  );
}

class _HaloPainter extends CustomPainter {
  const _HaloPainter(this.color, this.seed);

  final Color color;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTRB(
      0,
      size.width * .15,
      size.width,
      size.height - size.width * .03,
    );
    final path = sketchRRect(
      rect.inflate(size.width * .03),
      size.width * .3,
      seed: seed,
    );
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: .75)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * .07),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(2, size.width * .03)
          ..color = color,
      );
  }

  @override
  bool shouldRepaint(_HaloPainter old) => old.color != color;
}
