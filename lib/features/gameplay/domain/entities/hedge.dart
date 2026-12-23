import 'sheep.dart';

/// Life cycle of a hedge. See ARCHITECTURE.md, section 5.
enum HedgeState {
  /// No sheep. Always open.
  empty,

  /// Full, but the colours are mixed.
  open,

  /// Some sheep, with room for more.
  partiallyFilled,

  /// Four of a kind have just been gathered; the gate has not moved yet.
  completePending,

  /// The gate is swinging shut.
  closing,

  /// Done and locked.
  closed;

  bool get isLocked => index >= completePending.index;
  bool get isTransitional => this == completePending || this == closing;
}

class Hedge {
  Hedge({
    required this.id,
    required List<Sheep> sheep,
    required this.capacity,
    required this.state,
  }) : sheep = List.unmodifiable(sheep);

  final int id;

  /// Bottom to top.
  final List<Sheep> sheep;
  final int capacity;
  final HedgeState state;

  bool get isEmpty => sheep.isEmpty;
  bool get isFull => sheep.length >= capacity;
  bool get isLocked => state.isLocked;
  Sheep? get top => sheep.isEmpty ? null : sheep.last;
  bool get isUniform => sheep.every((s) => s.colorId == sheep.first.colorId);

  /// The colour this hedge was completed with, or null while it is open.
  int? get completionColor => isLocked ? sheep.first.colorId : null;

  Hedge copyWith({List<Sheep>? sheep, HedgeState? state}) => Hedge(
    id: id,
    sheep: sheep ?? this.sheep,
    capacity: capacity,
    state: state ?? this.state,
  );

  @override
  bool operator ==(Object other) {
    if (other is! Hedge ||
        other.id != id ||
        other.capacity != capacity ||
        other.state != state ||
        other.sheep.length != sheep.length) {
      return false;
    }
    for (var i = 0; i < sheep.length; i++) {
      if (sheep[i] != other.sheep[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(id, capacity, state, Object.hashAll(sheep));

  @override
  String toString() =>
      'Hedge($id, ${state.name}, ${sheep.map((s) => s.colorId).toList()})';
}
