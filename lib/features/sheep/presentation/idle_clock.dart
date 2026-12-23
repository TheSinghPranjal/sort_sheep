import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Seconds since the scene opened. Stands still when the system asks for less motion.
class IdleClock extends ChangeNotifier {
  var _seconds = 0.0;
  var _touchedAt = 0.0;

  double get seconds => _seconds;
  double get sinceTouch => _seconds - _touchedAt;

  /// Wakes any dozing sheep.
  void touch() => _touchedAt = _seconds;

  void _advance(double seconds) {
    _seconds = seconds;
    notifyListeners();
  }
}

/// Gives every sheep below it the same clock.
class IdleClockScope extends StatefulWidget {
  const IdleClockScope({super.key, required this.child});

  final Widget child;

  static IdleClock of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_InheritedClock>()!.clock;

  @override
  State<IdleClockScope> createState() => _IdleClockScopeState();
}

class _IdleClockScopeState extends State<IdleClockScope>
    with SingleTickerProviderStateMixin {
  final _clock = IdleClock();
  late final Ticker _ticker = createTicker(
    (elapsed) => _clock._advance(elapsed.inMicroseconds / 1e6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still && _ticker.isActive) _ticker.stop();
    if (!still && !_ticker.isActive) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _InheritedClock(clock: _clock, child: widget.child);
}

class _InheritedClock extends InheritedWidget {
  const _InheritedClock({required this.clock, required super.child});

  final IdleClock clock;

  @override
  bool updateShouldNotify(_InheritedClock old) => old.clock != clock;
}
