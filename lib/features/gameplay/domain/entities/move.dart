/// Moving the top sheep of hedge [from] to hedge [to].
class Move {
  const Move(this.from, this.to);

  final int from;
  final int to;

  @override
  bool operator ==(Object other) =>
      other is Move && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);

  @override
  String toString() => 'Move($from -> $to)';
}

/// Why a move is not allowed.
enum MoveRejection {
  sameHedge,
  sourceEmpty,
  sourceLocked,
  destinationLocked,
  destinationFull,
  colorMismatch,
}
