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
  FixedClock(this.current);

  DateTime current;

  void advance(Duration delta) {
    current = current.add(delta);
  }

  @override
  DateTime now() => current;

  @override
  DateTime nowUtc() => current.toUtc();
}

/// Alias for [FixedClock] used in tests and domain specs.
typedef FakeClock = FixedClock;
