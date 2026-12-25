import 'package:meta/meta.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:timezone/timezone.dart' as tz;

/// When the moment of [task] at [scheduledAt] counts as missed if it is not
/// completed: when it is too late ([Task.lateAfterMinutes]) or at the task's
/// next moment, whichever comes first. `null` if neither exists: the moment
/// then stays open until it is completed.
DateTime? missedAt(Task task, DateTime scheduledAt, tz.Location location) {
  final next = task.schedule.nextAfter(scheduledAt, location);
  final lateAfter = task.lateAfterMinutes;
  if (lateAfter == null) return next;
  final late = scheduledAt.add(Duration(minutes: lateAfter));
  return next != null && next.isBefore(late) ? next : late;
}

/// How far back occurrences are generated when the app has not run for a
/// long time. Older moments are not added to the history. Does not apply to a
/// one-time task: its only moment may still have to be done.
const Duration maxBackfill = Duration(days: 31);

/// What [planSync] wants the caller to persist.
@immutable
final class SyncPlan {
  const SyncPlan({
    required this.newOccurrences,
    required this.missed,
    required this.syncedUntil,
  });

  /// Occurrences to insert (some may already be `missed`).
  final List<Occurrence> newOccurrences;

  /// Existing open occurrences that are now missed.
  final List<Occurrence> missed;

  /// The new value for `Task.syncedUntil`.
  final DateTime syncedUntil;
}

/// Generates the occurrences of [task] that became due since its last sync
/// and decides which open ones are now missed.
///
/// An open occurrence is missed at [missedAt].
SyncPlan planSync({
  required Task task,
  required List<Occurrence> openOccurrences,
  required DateTime now,
  required tz.Location location,
}) {
  final taskId = task.id;
  if (taskId == null) {
    throw ArgumentError.value(task, 'task', 'must be saved first');
  }
  final newOccurrences = <Occurrence>[];
  if (task.isActive) {
    var from = task.syncedUntil ?? now;
    final earliest = now.subtract(maxBackfill);
    if (task.schedule is! OnceSchedule && from.isBefore(earliest)) {
      from = earliest;
    }
    for (final at in task.schedule.occurrencesBetween(from, now, location)) {
      newOccurrences.add(
        Occurrence(
          id: null,
          taskId: taskId,
          taskName: task.name,
          scheduledAt: at,
        ),
      );
    }
  }

  bool isMissed(Occurrence o) {
    final missed = missedAt(task, o.scheduledAt, location);
    return missed != null && !missed.isAfter(now);
  }

  return SyncPlan(
    newOccurrences: newOccurrences
        .map((o) => isMissed(o) ? o.markMissed() : o)
        .toList(),
    missed: [
      for (final o in openOccurrences)
        if (o.isOpen && isMissed(o)) o.markMissed(),
    ],
    syncedUntil: now,
  );
}
