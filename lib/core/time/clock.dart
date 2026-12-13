/// Pure Dart clock abstraction so domain logic and repositories never call
/// `DateTime.now()` directly and tests can deterministically control "now".
abstract interface class Clock {
  DateTime now();

  DateTime nowUtc() => now().toUtc();
}

/// Production [Clock] backed by the device's system clock.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();
}

/// Deterministic [Clock] for unit tests.
class FixedClock implements Clock {
  FixedClock(this._current);

  DateTime _current;

  set current(DateTime value) => _current = value;

  void advance(Duration delta) {
    _current = _current.add(delta);
  }

  @override
  DateTime now() => _current;

  @override
  DateTime nowUtc() => _current.toUtc();
}
