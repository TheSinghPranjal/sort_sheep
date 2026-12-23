import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/audio_manager.dart';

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

/// The feel of every button, whatever it looks like: sinks, clicks, is announced.
class PressableButton extends ConsumerStatefulWidget {
  const PressableButton({
    super.key,
    required this.onPressed,
    required this.label,
    required this.child,
    this.disabledOpacity = .5,
  });

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// Read out by screen readers.
  final String label;
  final Widget child;
  final double disabledOpacity;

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
            opacity: enabled ? 1 : widget.disabledOpacity,
            duration: const Duration(milliseconds: 150),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
