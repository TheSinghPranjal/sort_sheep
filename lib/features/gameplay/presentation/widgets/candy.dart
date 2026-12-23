import 'package:flutter/material.dart';

import '../../../../core/widgets/sketch.dart';
import '../../../home/presentation/glossy.dart';

/// Face colours of buttons, signs and cards. The same in light and
/// dark mode, like the garden behind them.
enum CandyColor {
  cream(Color(0xFFFFFDF3), Color(0xFFFBEFD3)),
  sky(Color(0xFFCDE9FF), Color(0xFF9CC9FB)),
  butter(Color(0xFFFFE84A), Color(0xFFFCC61C)),
  lilac(Color(0xFFF6D8FC), Color(0xFFDFA9F8)),
  leaf(Color(0xFFD6F96A), Color(0xFF9FE032)),
  peach(Color(0xFFFFDDB0), Color(0xFFFFB566)),
  stone(Color(0xFFF6F1E4), Color(0xFFD5CBB4));

  const CandyColor(this.top, this.bottom);

  final Color top;
  final Color bottom;
}

const candyAlarm = Color(0xFFD3202A);
const _outline = Color(0xFF5A2413);

/// A glossy tile: brown outline, light rim, soft shine.
class CandyPanel extends StatelessWidget {
  const CandyPanel({
    super.key,
    required this.child,
    this.color = CandyColor.cream,
    this.padding = const EdgeInsets.all(10),
    this.radius = 24,
  });

  final Widget child;
  final CandyColor color;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _CandyPainter(color, radius),
    child: Padding(padding: padding, child: child),
  );
}

class _CandyPainter extends CustomPainter {
  const _CandyPainter(this.color, this.radius);

  final CandyColor color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius.clamp(0, size.shortestSide / 2)),
    );
    final face = body.deflate(4);
    canvas
      ..drawRRect(
        body.shift(const Offset(0, 4)),
        Paint()
          ..color = const Color(0x66295A06)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawRRect(body, Paint()..color = _outline)
      ..drawRRect(
        body.deflate(2.2),
        Paint()..color = Color.lerp(color.top, Colors.white, .65)!,
      )
      ..drawRRect(
        face,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.top, color.bottom],
          ).createShader(face.outerRect),
      );
  }

  @override
  bool shouldRepaint(_CandyPainter old) =>
      old.color != color || old.radius != radius;
}

/// One of the drawings in `assets/images/game`.
class CandyIcon extends StatelessWidget {
  const CandyIcon(this.name, {super.key, this.size = 24});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/game/icon_$name.webp',
    width: size,
    height: size,
    excludeFromSemantics: true,
    filterQuality: FilterQuality.medium,
  );
}

/// A round button with just a drawing.
class CandyRoundButton extends StatelessWidget {
  const CandyRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color = CandyColor.cream,
  });

  static const iconSize = 26.0;

  final Widget icon;
  final String label;
  final VoidCallback? onPressed;
  final CandyColor color;

  @override
  Widget build(BuildContext context) => PressableButton(
    label: label,
    onPressed: onPressed,
    child: CandyPanel(radius: 40, color: color, child: icon),
  );
}

/// A coloured tile to press. When disabled only its contents fade, so the
/// lawn never shines through.
class CandyButton extends StatelessWidget {
  const CandyButton({
    super.key,
    required this.color,
    required this.label,
    required this.onPressed,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(8, 9, 8, 8),
    this.radius = 24,
    this.fade = .45,
  });

  final CandyColor color;
  final String label;
  final VoidCallback? onPressed;
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  /// Opacity of the contents when disabled.
  final double fade;

  @override
  Widget build(BuildContext context) => PressableButton(
    label: label,
    onPressed: onPressed,
    disabledOpacity: 1,
    child: CandyPanel(
      color: color,
      padding: padding,
      radius: radius,
      child: AnimatedOpacity(
        opacity: onPressed == null ? fade : 1,
        duration: const Duration(milliseconds: 150),
        child: child,
      ),
    ),
  );
}

/// The player's coins.
class CandyCoins extends StatelessWidget {
  const CandyCoins(this.coins, {super.key});

  final int coins;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$coins coins',
    excludeSemantics: true,
    child: CandyPanel(
      radius: 40,
      padding: const EdgeInsets.fromLTRB(10, 9, 14, 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const HomeImage('icon_coin', size: 28),
          const SizedBox(width: 6),
          GlossyText('$coins'),
        ],
      ),
    ),
  );
}

/// A cream sign wrapped in leaves, with the way back at its left end.
class LeafSign extends StatelessWidget {
  const LeafSign({super.key, required this.onBack, required this.child});

  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const leaves = Image(
      image: AssetImage('assets/images/game/plaque.webp'),
      fit: BoxFit.fill,
      width: 40,
      excludeFromSemantics: true,
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned(left: -8, top: -5, bottom: -7, child: leaves),
        Positioned(
          right: -8,
          top: -5,
          bottom: -7,
          child: Transform.flip(flipX: true, child: leaves),
        ),
        CandyPanel(
          radius: 26,
          padding: const EdgeInsets.fromLTRB(3, 3, 18, 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CandyRoundButton(
                icon: const CandyIcon('back', size: CandyRoundButton.iconSize),
                label: 'Back',
                onPressed: onBack,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: FittedBox(fit: BoxFit.scaleDown, child: child),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What pops up over the garden: a big cream panel with a column in it.
class CandyCard extends StatelessWidget {
  const CandyCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 350),
    child: CandyPanel(
      radius: 34,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    ),
  );
}

/// The way on from a card: a green pill like the play button at home.
class CandyNextButton extends StatelessWidget {
  const CandyNextButton({
    super.key,
    required this.title,
    required this.label,
    required this.onPressed,
  });

  final String title;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => PressableButton(
    label: label,
    onPressed: onPressed,
    child: GlossyPill(
      style: GlossyStyle.green,
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 13),
      child: GlossyText(title, size: 24, outline: GlossyStyle.green.edge),
    ),
  );
}
