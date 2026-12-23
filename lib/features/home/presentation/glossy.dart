import 'package:flutter/material.dart';

import '../../../core/widgets/sketch.dart';

/// Colours of one glossy pill, from its outer rim inwards.
class GlossyStyle {
  const GlossyStyle({
    required this.rim,
    required this.edge,
    required this.top,
    required this.bottom,
  });

  final Color rim;
  final Color edge;
  final Color top;
  final Color bottom;

  static const green = GlossyStyle(
    rim: Color(0xFFFFE436),
    edge: Color(0xFF0F7A12),
    top: Color(0xFF5FE021),
    bottom: Color(0xFF12A30F),
  );
  static const amber = GlossyStyle(
    rim: Color(0xFFFFF3A8),
    edge: Color(0xFFB85600),
    top: Color(0xFFFFC928),
    bottom: Color(0xFFFF8A00),
  );
  static const blue = GlossyStyle(
    rim: Color(0xFFFFFFFF),
    edge: Color(0xFF0B63D6),
    top: Color(0xFFA6E2FF),
    bottom: Color(0xFF3FAEFF),
  );
  static const pink = GlossyStyle(
    rim: Color(0xFFFFFFFF),
    edge: Color(0xFFD81E72),
    top: Color(0xFFFFC2DE),
    bottom: Color(0xFFFF74B1),
  );
  static const cream = GlossyStyle(
    rim: Color(0xFFFFFFFF),
    edge: Color(0xFFB5652B),
    top: Color(0xFFFFFDF2),
    bottom: Color(0xFFFFE9C4),
  );
}

/// Near-black brown of the lettering on light pills.
const glossyInk = Color(0xFF4A1407);

/// A shiny candy pill. Bright in light and dark mode alike, like the scene behind it.
class GlossyPill extends StatelessWidget {
  const GlossyPill({
    super.key,
    required this.style,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
  });

  final GlossyStyle style;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GlossyPainter(style),
    child: Padding(padding: padding, child: child),
  );
}

class _GlossyPainter extends CustomPainter {
  const _GlossyPainter(this.style);

  final GlossyStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    RRect pill(double inset) => RRect.fromRectAndRadius(
      box.deflate(inset),
      Radius.circular(size.height / 2),
    );
    canvas
      ..drawRRect(
        pill(0).shift(const Offset(0, 4)),
        Paint()
          ..color = const Color(0x660B4A08)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawRRect(pill(0), Paint()..color = style.edge)
      ..drawRRect(pill(1.2), Paint()..color = style.rim)
      ..drawRRect(pill(3.4), Paint()..color = style.edge);
    final face = pill(5.4);
    canvas
      ..drawRRect(
        face,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [style.top, style.bottom],
          ).createShader(face.outerRect),
      )
      ..save()
      ..clipRRect(face);
    // Light along the top edge and a glint in the top corners.
    final shine = Rect.fromLTWH(
      face.left + size.height * .28,
      face.top + 2,
      face.width - size.height * .56,
      size.height * .2,
    );
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(shine, Radius.circular(shine.height)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xA6FFFFFF), Color(0x00FFFFFF)],
          ).createShader(shine),
      )
      ..restore();
    if (size.width < size.height * 1.5) return;
    final glint = Paint()..color = const Color(0xE6FFFFFF);
    for (final side in const [-1, 1]) {
      canvas
        ..save()
        ..translate(
          size.width / 2 + side * (size.width / 2 - size.height * .34),
          size.height * .25,
        )
        ..rotate(side * .6)
        ..drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: size.height * .17,
            height: size.height * .08,
          ),
          glint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_GlossyPainter old) => old.style != style;
}

/// Chunky rounded lettering, optionally white with a dark outline.
class GlossyText extends StatelessWidget {
  const GlossyText(
    this.text, {
    super.key,
    this.size = 20,
    this.outline,
    this.color = glossyInk,
  });

  final String text;
  final double size;
  final Color? outline;

  /// Of the lettering, when it has no outline.
  final Color color;

  @override
  Widget build(BuildContext context) {
    TextStyle style({Color? color, Paint? foreground}) => TextStyle(
      fontFamily: 'Grandstander',
      fontVariations: const [FontVariation.weight(750)],
      fontSize: size,
      height: 1.1,
      color: color,
      foreground: foreground,
    );
    final outline = this.outline;
    // The font sits high in its line, so nudge it to look centred.
    return Padding(
      padding: EdgeInsets.only(top: size * .14),
      child: outline == null
          ? Text(text, maxLines: 1, style: style(color: color))
          : Stack(
              children: [
                Text(
                  text,
                  maxLines: 1,
                  style: style(
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = size * .22
                      ..strokeJoin = StrokeJoin.round
                      ..color = outline,
                  ),
                ),
                Text(text, maxLines: 1, style: style(color: Colors.white)),
              ],
            ),
    );
  }
}

/// One of the drawings in `assets/images/home`.
class HomeImage extends StatelessWidget {
  const HomeImage(this.name, {super.key, this.size, this.label});

  final String name;
  final double? size;

  /// Read out by screen readers; without it the drawing is mere decoration.
  final String? label;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/home/$name.webp',
    width: size,
    fit: BoxFit.contain,
    semanticLabel: label,
    excludeFromSemantics: label == null,
    filterQuality: FilterQuality.medium,
  );
}

class GlossyButton extends StatelessWidget {
  const GlossyButton({
    super.key,
    required this.icon,
    required this.title,
    required this.style,
    required this.onPressed,
    this.primary = false,
  });

  final String icon;
  final String title;
  final GlossyStyle style;
  final VoidCallback onPressed;

  /// Bigger, with outlined white lettering and leaves at both ends.
  final bool primary;

  @override
  Widget build(BuildContext context) => PressableButton(
    label: title,
    onPressed: onPressed,
    child: GlossyPill(
      style: style,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: SizedBox(
        height: primary ? 60 : 56,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (primary) const HomeImage('icon_sprig', size: 22),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    HomeImage('icon_$icon', size: primary ? 32 : 36),
                    const SizedBox(width: 12),
                    GlossyText(
                      title,
                      size: primary ? 25 : 22,
                      outline: primary ? style.edge : null,
                    ),
                  ],
                ),
              ),
            ),
            if (primary)
              Transform.flip(
                flipX: true,
                child: const HomeImage('icon_sprig', size: 22),
              ),
          ],
        ),
      ),
    ),
  );
}
