import 'package:flutter/widgets.dart' show Offset;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/json_store.dart';
import '../../powerups/domain/power_up_manager.dart';

/// Things to plant and build. [home] is the centre of the bottom edge and
/// [width] the size, both as a fraction of the scene.
enum Decoration {
  flowerBed('Flower bed', 'flower_bed', 40, Offset(.24, .77), .34),
  path('Garden path', 'path', 60, Offset(.50, .78), .40),
  fence('Wooden fence', 'fence', 80, Offset(.20, .47), .36),
  birdHouse('Bird house', 'bird_house', 100, Offset(.90, .62), .17),
  bench('Bench', 'bench', 130, Offset(.76, .52), .28),
  tree('Apple tree', 'tree', 160, Offset(.14, .63), .34),
  butterflies('Butterflies', 'butterflies', 190, Offset(.50, .44), .24),
  pond('Little pond', 'pond', 240, Offset(.79, .76), .40);

  const Decoration(this.title, this.asset, this.price, this.home, this.width);

  final String title;
  final String asset;
  final int price;
  final Offset home;
  final double width;
}

class PlacedDecoration {
  const PlacedDecoration(this.position, {this.visible = true});

  final Offset position;
  final bool visible;
}

/// Owned decorations only.
typedef Garden = Map<Decoration, PlacedDecoration>;

final gardenProvider = NotifierProvider<GardenController, Garden>(
  GardenController.new,
);

/// Spends coins on decorations. Knows nothing about puzzles.
class GardenController extends Notifier<Garden> {
  static const _key = 'garden';

  @override
  Garden build() =>
      ref
          .read(jsonStoreProvider)
          .read(
            _key,
            (j) => {
              for (final d in Decoration.values)
                if (j[d.name] case final Map<String, dynamic> item)
                  d: PlacedDecoration(
                    Offset(
                      (item['x'] as num).toDouble(),
                      (item['y'] as num).toDouble(),
                    ),
                    visible: item['visible'] as bool,
                  ),
            },
          ) ??
      const {};

  bool buy(Decoration d) {
    if (state.containsKey(d)) return false;
    if (!ref.read(powerUpManagerProvider.notifier).spend(d.price)) return false;
    _set({...state, d: PlacedDecoration(d.home)});
    return true;
  }

  void toggle(Decoration d) {
    final item = state[d];
    if (item == null) return;
    _set({
      ...state,
      d: PlacedDecoration(item.position, visible: !item.visible),
    });
  }

  /// Moves a decoration, keeping it on the lawn.
  void move(Decoration d, Offset to) {
    if (!state.containsKey(d)) return;
    _set({
      ...state,
      d: PlacedDecoration(Offset(to.dx.clamp(.05, .95), to.dy.clamp(.36, .80))),
    });
  }

  void _set(Garden next) {
    state = next;
    ref.read(jsonStoreProvider).write(_key, {
      for (final e in next.entries)
        e.key.name: {
          'x': e.value.position.dx,
          'y': e.value.position.dy,
          'visible': e.value.visible,
        },
    });
  }
}
