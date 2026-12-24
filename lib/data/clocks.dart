import '../domain/services.dart';

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// A clock the demo can push forward, so the day-after check-in can be
/// seen without waiting a day.
class DemoClock implements AdjustableClock {
  Duration _offset = Duration.zero;

  @override
  DateTime now() => DateTime.now().add(_offset);

  @override
  void advance(Duration by) {
    _offset += by;
  }
}
