import 'package:flutter/widgets.dart';

/// The bright garden behind the puzzle and the player's own garden.
class GameBackdrop extends StatelessWidget {
  const GameBackdrop({super.key});

  static const _path = 'assets/images/game';

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final landscape = box.maxWidth > box.maxHeight;
      final corner = Image.asset(
        '$_path/corner.webp',
        width: box.biggest.shortestSide * .2,
        excludeFromSemantics: true,
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            '$_path/garden_${landscape ? 'landscape' : 'portrait'}.webp',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
          Positioned(left: 0, bottom: 0, child: corner),
          Positioned(
            right: 0,
            bottom: 0,
            child: Transform.flip(flipX: true, child: corner),
          ),
        ],
      );
    },
  );
}
