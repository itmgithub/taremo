import 'package:taremo/domain/clock.dart';

/// A [Clock] whose time is set by the test.
class FakeClock implements Clock {
  FakeClock(DateTime now) : _now = now.toUtc();

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration duration) => _now = _now.add(duration);
}
