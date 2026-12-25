import 'package:taremo/services/notifications/alarm_scheduler.dart';
import 'package:taremo/services/occurrence_sync.dart';

/// Brings occurrences and alarms up to date after data changed.
class AfterChange {
  AfterChange({required this._sync, required this._alarms});

  final OccurrenceSync _sync;
  final AlarmScheduler _alarms;

  Future<void> call() async {
    await _sync.run();
    await _alarms.resync();
  }
}
