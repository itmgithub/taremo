import 'package:meta/meta.dart';

/// How far ahead, and how many, notifications are scheduled.
///
/// Strategy pattern: one implementation per platform.
@immutable
sealed class AlarmPlanningPolicy {
  const AlarmPlanningPolicy();

  Duration get window;

  int get maxCount;
}

/// Android allows up to 500 alarms per app; we stay well below that.
final class AndroidAlarmPlanningPolicy extends AlarmPlanningPolicy {
  const AndroidAlarmPlanningPolicy();

  @override
  Duration get window => const Duration(days: 7);

  @override
  int get maxCount => 400;
}

/// iOS keeps at most 64 pending notifications per app.
final class IosAlarmPlanningPolicy extends AlarmPlanningPolicy {
  const IosAlarmPlanningPolicy();

  @override
  Duration get window => const Duration(days: 7);

  @override
  int get maxCount => 64;
}
