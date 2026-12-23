import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/audio_manager.dart';
import '../theme/app_colors.dart';
import '../theme/palette.dart';

/// A rounded rectangle as a hand would draw it: slightly off, every time the same for a [seed].
Path sketchRRect(
  Rect rect,
  double radius, {
  int seed = 1,
  double wobble = 1.6,
}) {
  final random = Random(seed);
  final r = min(radius, rect.shortestSide / 2);
  Offset jitter(Offset p) =>
      p +
      Offset(
        (random.nextDouble() - .5) * 2 * wobble,
        (random.nextDouble() - .5) * 2 * wobble,
      );
  final outline = Path()
    ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)));
  final metric = outline.computeMetrics().first;
  final count = max(18, metric.length ~/ 20);
  final points = [
    for (var i = 0; i < count; i++)
      jitter(metric.getTangentForOffset(metric.length * i / count)!.position),
  ];
  final path = Path();
  Offset middle(int i) => (points[i % count] + points[(i + 1) % count]) / 2;
  path.moveTo(middle(0).dx, middle(0).dy);
  for (var i = 1; i <= count; i++) {
    final c = points[i % count], m = middle(i);
    path.quadraticBezierTo(c.dx, c.dy, m.dx, m.dy);
  }
  return path..close();
}

/// Fill, a little shading and an outline gone over twice.
class SketchBoxPainter extends CustomPainter {
  const SketchBoxPainter({
    required this.color,
    this.radius = 22,
    this.seed = 1,
    this.strokeWidth = 2.2,
    this.ink = Palette.ink,
    this.shadow = true,
  });

  final Color color;
  final double radius;
  final int seed;
  final double strokeWidth;
  final Color ink;
  final bool shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(3);
    final body = sketchRRect(rect, radius, seed: seed);
    if (shadow) {
      canvas.drawPath(
        body.shift(const Offset(1.5, 4)),
        Paint()..color = ink.withValues(alpha: .22),
      );
    }
    canvas.drawPath(body, Paint()..color = color);
    canvas
      ..save()
      ..clipPath(body);
    final shade = Paint()
      ..color = ink.withValues(alpha: .07)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var x = rect.left; x < rect.right + 20; x += 7) {
      canvas.drawLine(
        Offset(x, rect.bottom),
        Offset(x + 12, rect.bottom - min(16, rect.height * .3)),
        shade,
      );
    }
    canvas.restore();
    final pencil = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..color = ink
      ..strokeWidth = strokeWidth;
    canvas
      ..drawPath(body, pencil)
      ..drawPath(
        sketchRRect(rect, radius, seed: seed + 7, wobble: 2.2),
        pencil
          ..color = ink.withValues(alpha: .4)
          ..strokeWidth = strokeWidth * .55,
      );
  }

  @override
  bool shouldRepaint(SketchBoxPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.seed != seed ||
      old.ink != ink;
}

class SketchPanel extends StatelessWidget {
  const SketchPanel({
    super.key,
    required this.child,
    this.color = Palette.paper,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    this.radius = 22,
    this.seed = 1,
  });

  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final double radius;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return CustomPaint(
      painter: SketchBoxPainter(
        color: colors.resolve(color),
        radius: radius,
        seed: seed,
        ink: colors.ink,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// One of the drawings in `assets/images/icons`.
class SketchIcon extends StatelessWidget {
  const SketchIcon(this.name, {super.key, this.size = 30});

  /// Plain pencil lines without any fill, which would vanish on dark paper.
  static const _lineDrawings = {
    'back',
    'close',
    'next',
    'restart',
    'shuffle',
    'undo',
  };

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/icons/$name.webp',
    color:
        Theme.of(context).brightness == Brightness.dark &&
            _lineDrawings.contains(name)
        ? AppColors.of(context).ink
        : null,
    width: size,
    height: size,
    excludeFromSemantics: true,
    filterQuality: FilterQuality.medium,
  );
}

/// Every tappable thing outside the board: presses down, clicks, has a label.
class SketchButton extends StatelessWidget {
  const SketchButton({
    super.key,
    required this.onPressed,
    required this.label,
    required this.child,
    this.color = Palette.paper,
    this.padding = const EdgeInsets.all(10),
    this.radius = 20,
    this.seed = 1,
  });

  /// A square button with just a drawing.
  factory SketchButton.icon(
    String icon, {
    Key? key,
    required VoidCallback? onPressed,
    required String label,
    double size = 28,
    Color color = Palette.paper,
  }) => SketchButton(
    key: key,
    onPressed: onPressed,
    label: label,
    color: color,
    seed: icon.length,
    child: SketchIcon(icon, size: size),
  );

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Read out by screen readers.
  final String label;
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final double radius;
  final int seed;

  @override
  Widget build(BuildContext context) => PressableButton(
    onPressed: onPressed,
    label: label,
    child: SketchPanel(
      color: color,
      padding: padding,
      radius: radius,
      seed: seed,
      child: child,
    ),
  );
}

/// The feel of every button, whatever it looks like: sinks, clicks, is announced.
class PressableButton extends ConsumerStatefulWidget {
  const PressableButton({
    super.key,
    required this.onPressed,
    required this.label,
    required this.child,
  });

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Read out by screen readers.
  final String label;
  final Widget child;

  @override
  ConsumerState<PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends ConsumerState<PressableButton> {
  var _down = false;

  void _press(bool down) {
    if (widget.onPressed != null) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: enabled
            ? () {
                ref.read(audioManagerProvider).play(Sfx.click);
                widget.onPressed!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? .93 : 1,
          duration: const Duration(milliseconds: 90),
          child: AnimatedOpacity(
            opacity: enabled ? 1 : .5,
            duration: const Duration(milliseconds: 150),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Coin count on a small tag.
class CoinTag extends StatelessWidget {
  const CoinTag(this.coins, {super.key});

  final int coins;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$coins coins',
    excludeSemantics: true,
    child: SketchPanel(
      seed: 4,
      padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SketchIcon('coin', size: 26),
          const SizedBox(width: 6),
          Text('$coins', style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    ),
  );
}
