import 'package:flutter/widgets.dart';

import '../../../hedges/presentation/hedge_enclosure_widget.dart';
import '../../../hedges/presentation/pen_geometry.dart';
import '../../../sheep/domain/wool.dart';
import '../../../sheep/presentation/idle_clock.dart';
import '../../../tutorial/domain/tutorial.dart';
import '../board_layout.dart';
import '../controllers/game_view_state.dart';
import 'board_pointers.dart';
import 'celebration.dart';
import 'hop_flight.dart';

/// All pens and everything that moves between them.
class GameBoard extends StatelessWidget {
  const GameBoard({
    super.key,
    required this.view,
    required this.onTapHedge,
    this.tutorial,
  });

  final GameViewState view;
  final ValueChanged<int> onTapHedge;
  final TutorialStep? tutorial;

  @override
  Widget build(BuildContext context) => IdleClockScope(
    child: LayoutBuilder(
      builder: (context, box) {
        final game = view.game;
        final geometry = PenGeometry(view.level.hedgeCapacity);
        final layout = BoardLayout.fit(
          box.biggest,
          game.hedges.length,
          capacity: view.level.hedgeCapacity,
        );
        final ids = [for (final h in game.hedges) h.id];
        Rect penOf(int id) => layout.pens[ids.indexOf(id)];

        return Listener(
          onPointerDown: (_) => IdleClockScope.of(context).touch(),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (i, hedge) in game.hedges.indexed)
                AnimatedPositioned.fromRect(
                  key: ValueKey(hedge.id),
                  rect: layout.pens[i],
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeInOut,
                  child: HedgeEnclosureWidget(
                    hedge: hedge,
                    width: layout.penWidth,
                    onTap: () => onTapHedge(hedge.id),
                    highlight: _highlight(hedge.id),
                    flyingSheepIds: view.hop?.move.to == hedge.id
                        ? view.hop!.sheepIds
                        : const {},
                    hidden: game.hidden,
                    shakeEvent: view.shake?.hedgeId == hedge.id
                        ? view.shake
                        : null,
                    mark: tutorial?.marks[hedge.id],
                    growIn: i >= view.level.hedgeCount,
                    celebrate: game.isCompleted && !hedge.isEmpty,
                  ),
                ),
              if (view.hint case final hint?)
                Positioned.fill(
                  child: HintSheep(
                    key: ValueKey(hint),
                    wool: Wool.of(game.hedge(hint.from).top!.colorId),
                    fromPen: penOf(hint.from),
                    toPen: penOf(hint.to),
                    toSlot: game.hedge(hint.to).sheep.length,
                    geometry: geometry,
                  ),
                ),
              if (view.hop case final hop?)
                Positioned.fill(
                  child: IgnorePointer(
                    child: HopFlight(
                      key: ObjectKey(hop),
                      hop: hop,
                      geometry: geometry,
                      fromPen: penOf(hop.move.from),
                      toPen: penOf(hop.move.to),
                    ),
                  ),
                ),
              if (tutorial?.pointAt case final id?) HandPointer(pen: penOf(id)),
              if (game.isCompleted)
                Positioned.fill(
                  child: Celebration(
                    pens: [
                      for (final h in game.hedges)
                        if (!h.isEmpty) penOf(h.id),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );

  HedgeHighlight _highlight(int id) {
    if (view.game.selectedHedgeId == id) return HedgeHighlight.selected;
    if (view.hint?.from == id) return HedgeHighlight.hintSource;
    if (view.hint?.to == id) return HedgeHighlight.hintTarget;
    return HedgeHighlight.none;
  }
}
