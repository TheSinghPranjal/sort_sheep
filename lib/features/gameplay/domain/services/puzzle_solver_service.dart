import 'dart:math';

import '../entities/hedge.dart';
import '../entities/move.dart';

enum SolveStatus { solved, unsolvable, gaveUp }

class SolveResult {
  const SolveResult(this.status, [this.moves = const [], this.visited = 0]);

  final SolveStatus status;

  /// One entry per tap: each moves a whole run of one colour. Refers to hedge ids.
  final List<Move> moves;

  /// Boards examined; a rough measure of how hard the puzzle is to see through.
  final int visited;

  bool get isSolved => status == SolveStatus.solved;
}

/// Weighted A* over canonical board positions, with the moves of the real game:
/// one tap carries as much of the top run as fits, and closed hedges are locked.
///
/// A stack is a string of colour characters, bottom to top. Boards that differ
/// only by hedge order share a key.
class PuzzleSolverService {
  const PuzzleSolverService({this.nodeLimit = 60000, this.weight = 2});

  final int nodeLimit;

  /// Higher is faster, lower gives shorter solutions.
  final double weight;

  SolveResult solve(List<Hedge> hedges) {
    final result = solveStacks([
      for (final h in hedges)
        String.fromCharCodes(h.sheep.map((s) => _firstChar + s.colorId)),
    ], hedges.first.capacity);
    return SolveResult(result.status, [
      for (final m in result.moves) Move(hedges[m.from].id, hedges[m.to].id),
    ], result.visited);
  }

  static const _firstChar = 0x41; // 'A'

  /// As [solve], for stacks given as strings. Moves refer to list positions.
  SolveResult solveStacks(List<String> start, int capacity) {
    final open = _BucketQueue();
    final best = <String, int>{_key(start): 0};
    open.add(_Node(start, 0, null, 0, 0), _priority(0, start));

    var visited = 0;
    while (open.isNotEmpty) {
      final node = open.removeFirst();
      if (best[_key(node.stacks)]! < node.cost) continue;
      if (node.stacks.every((s) => s.isEmpty || _isClosed(s, capacity))) {
        return SolveResult(SolveStatus.solved, _trace(node), visited);
      }
      if (++visited > nodeLimit) {
        return SolveResult(SolveStatus.gaveUp, const [], visited);
      }
      _expand(node, capacity, (next) {
        final key = _key(next.stacks);
        final known = best[key];
        if (known != null && known <= next.cost) return;
        best[key] = next.cost;
        open.add(next, _priority(next.cost, next.stacks));
      });
    }
    return SolveResult(SolveStatus.unsolvable, const [], visited);
  }

  void _expand(_Node node, int capacity, void Function(_Node) emit) {
    final stacks = node.stacks;
    for (var from = 0; from < stacks.length; from++) {
      final source = stacks[from];
      if (source.isEmpty || _isClosed(source, capacity)) continue;
      final run = _topRun(source);
      final top = source.codeUnitAt(source.length - 1);
      var triedEmpty = false;
      for (var to = 0; to < stacks.length; to++) {
        if (to == from) continue;
        final target = stacks[to];
        if (target.isEmpty) {
          // Empty hedges are interchangeable, and moving a whole hedge is pointless.
          if (triedEmpty || run == source.length) continue;
          triedEmpty = true;
        } else if (target.length == capacity ||
            target.codeUnitAt(target.length - 1) != top) {
          continue;
        }
        final count = min(run, capacity - target.length);
        final cut = source.length - count;
        final next = List<String>.of(stacks, growable: false);
        next[from] = source.substring(0, cut);
        next[to] = target + source.substring(cut);
        emit(_Node(next, node.cost + 1, node, from, to));
      }
    }
  }

  /// Runs still to merge, plus a nudge for sheep buried under other colours.
  int _priority(int cost, List<String> stacks) {
    var runs = 0;
    var buried = 0;
    var colors = 0; // bit set
    for (final s in stacks) {
      if (s.isEmpty) continue;
      var firstRun = 0;
      for (var i = 0; i < s.length; i++) {
        final c = s.codeUnitAt(i);
        colors |= 1 << (c & 31);
        if (i > 0 && c == s.codeUnitAt(i - 1)) continue;
        runs++;
        if (i > 0 && firstRun == 0) firstRun = i;
      }
      if (firstRun > 0) buried += s.length - firstRun;
    }
    var kinds = 0;
    for (; colors > 0; colors &= colors - 1) {
      kinds++;
    }
    return (cost * 10 + weight * 10 * (runs - kinds + buried * .25)).round();
  }

  static int _topRun(String s) {
    var n = 1;
    while (n < s.length &&
        s.codeUnitAt(s.length - 1 - n) == s.codeUnitAt(s.length - 1)) {
      n++;
    }
    return n;
  }

  static bool _isClosed(String s, int capacity) =>
      s.length == capacity && _topRun(s) == capacity;

  static String _key(List<String> stacks) =>
      (List<String>.of(stacks)..sort()).join('|');

  static List<Move> _trace(_Node end) {
    final moves = <Move>[];
    for (_Node? n = end; n!.parent != null; n = n.parent) {
      moves.add(Move(n.from, n.to));
    }
    return moves.reversed.toList();
  }
}

class _Node {
  _Node(this.stacks, this.cost, this.parent, this.from, this.to);

  final List<String> stacks;
  final int cost;
  final _Node? parent;
  final int from;
  final int to;
}

/// Priority queue for small integer priorities. Last in, first out within a bucket.
class _BucketQueue {
  final _buckets = <List<_Node>>[];
  var _first = 0;
  var _length = 0;

  bool get isNotEmpty => _length > 0;

  void add(_Node node, int priority) {
    while (_buckets.length <= priority) {
      _buckets.add([]);
    }
    _buckets[priority].add(node);
    if (priority < _first) _first = priority;
    _length++;
  }

  _Node removeFirst() {
    while (_buckets[_first].isEmpty) {
      _first++;
    }
    _length--;
    return _buckets[_first].removeLast();
  }
}
