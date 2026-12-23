import 'dart:math';

import 'package:flutter/widgets.dart';

/// Butterflies rise, petals and leaves fall, and flowers bloom at each pen.
class Celebration extends StatefulWidget {
  const Celebration({super.key, required this.pens});

  final List<Rect> pens;

  @override
  State<Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<Celebration>
    with SingleTickerProviderStateMixin {
  static const _falling = ['petal', 'leaf', 'flower', 'petal', 'leaf', 'heart'];
  static const _pieces = 34;

  late final _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  )..forward();
  final _random = Random(11);
  late final _seeds = List.generate(_pieces, (_) => _random.nextDouble());

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  Widget _image(String name, double size) => Image.asset(
    'assets/images/effects/$name.webp',
    width: size,
    height: size,
    excludeFromSemantics: true,
  );

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, box) => AnimatedBuilder(
        animation: _time,
        builder: (_, _) => Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, pen) in widget.pens.indexed) ..._bloom(i, pen),
            for (var i = 0; i < _pieces; i++) _piece(i, box.biggest),
          ],
        ),
      ),
    ),
  );

  Iterable<Widget> _bloom(int i, Rect pen) sync* {
    for (var k = 0; k < 3; k++) {
      final p = ((_time.value - .02 * i - .04 * k) / .12).clamp(0.0, 1.0);
      final size = pen.width * (.24 + .05 * (k % 2));
      yield Positioned(
        left: pen.left + pen.width * (.08 + .34 * k),
        top: pen.bottom - size * .55,
        child: Transform.scale(
          scale: Curves.elasticOut.transform(p),
          child: _image(k == 1 ? 'flower' : 'heart', size),
        ),
      );
    }
  }

  Widget _piece(int i, Size area) {
    final seed = _seeds[i];
    final butterfly = i % 4 == 0;
    final p = ((_time.value - seed * .35) / .65).clamp(0.0, 1.0);
    final sway = sin(p * 9 + seed * 20) * 26;
    final y = butterfly
        ? area.height * (1 - p * 1.2)
        : area.height * (p * 1.2 - .15);
    final flap = butterfly ? .55 + .45 * sin(_time.value * 130 + i).abs() : 1.0;
    return Positioned(
      left: area.width * ((seed * 7.3) % 1) + sway - 14,
      top: y,
      child: Opacity(
        opacity: p <= 0 || p >= 1 ? 0 : 1,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..rotateZ(butterfly ? sway * .012 : p * 6 * (seed - .5))
            ..scaleByDouble(flap, 1, 1, 1),
          child: _image(
            butterfly
                ? (i % 8 == 0 ? 'butterfly' : 'butterfly_blue')
                : _falling[i % 6],
            butterfly ? 38 : 20 + seed * 12,
          ),
        ),
      ),
    );
  }
}
