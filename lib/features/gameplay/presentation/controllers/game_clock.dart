import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared by the controller, which waits, and the widgets, which animate.
abstract final class GameTimings {
  static const lift = Duration(milliseconds: 170);

  /// One sheep's way to a hedge for four; taller hedges take [hopPerExtraSlot] more.
  static const hop = Duration(milliseconds: 450);
  static const hopPerExtraSlot = Duration(milliseconds: 25);

  /// How long after the first sheep of a group the next one sets off.
  static const follow = Duration(milliseconds: 95);
  static const close = Duration(milliseconds: 850);
  static const reopen = Duration(milliseconds: 420);
  static const shake = Duration(milliseconds: 320);
  static const grow = Duration(milliseconds: 600);
  static const beforeWinCard = Duration(milliseconds: 1500);
  static const message = Duration(milliseconds: 2400);
}

abstract interface class GameClock {
  Future<void> wait(Duration duration);
}

class RealGameClock implements GameClock {
  const RealGameClock();

  @override
  Future<void> wait(Duration duration) => Future.delayed(duration);
}

final gameClockProvider = Provider<GameClock>((ref) => const RealGameClock());
