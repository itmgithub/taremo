/// Source of the current time.
///
/// Code never calls `DateTime.now()` directly; it asks a [Clock], so tests can
/// control time with a fake implementation.
abstract interface class Clock {
  /// The current instant, in UTC.
  DateTime now();
}
