import '../entities/hedge.dart';
import '../entities/sheep.dart';
import 'hedge_completion_service.dart';

/// Operations on the whole row of hedges.
class HedgeManager {
  const HedgeManager([this._completion = const HedgeCompletionService()]);

  final HedgeCompletionService _completion;

  /// Builds hedges from colour ids, bottom to top. Sheep ids run in order.
  List<Hedge> build(List<List<int>> arrangement, int capacity) {
    var nextId = 0;
    return [
      for (var i = 0; i < arrangement.length; i++)
        _completion.settle(
          _completion.refresh(
            Hedge(
              id: i,
              capacity: capacity,
              state: HedgeState.empty,
              sheep: [
                for (final color in arrangement[i])
                  Sheep(id: nextId++, colorId: color),
              ],
            ),
          ),
        ),
    ];
  }

  List<Hedge> replace(List<Hedge> hedges, Iterable<Hedge> changed) {
    final byId = {for (final h in changed) h.id: h};
    return [for (final h in hedges) byId[h.id] ?? h];
  }

  List<Hedge> addEmpty(List<Hedge> hedges) => [
    ...hedges,
    Hedge(
      id: hedges.map((h) => h.id).reduce((a, b) => a > b ? a : b) + 1,
      capacity: hedges.first.capacity,
      sheep: const [],
      state: HedgeState.empty,
    ),
  ];

  List<Hedge> settle(List<Hedge> hedges) =>
      hedges.map(_completion.settle).toList();

  /// Every hedge is either empty or closed.
  bool isSolved(List<Hedge> hedges) =>
      hedges.every((h) => h.isEmpty || h.state == HedgeState.closed);
}
