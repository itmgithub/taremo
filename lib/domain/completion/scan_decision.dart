import 'package:meta/meta.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/scan_event.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/points/points_calculator.dart';
import 'package:timezone/timezone.dart' as tz;

/// What to do with a scan, or typing, of a task's (valid) code.
@immutable
sealed class ScanDecision {
  const ScanDecision();
}

/// Complete [occurrence], awarding [points].
final class CompleteOccurrenceDecision extends ScanDecision {
  const CompleteOccurrenceDecision(this.occurrence, this.points);

  final Occurrence occurrence;
  final int points;
}

/// Log the scan and otherwise ignore it.
final class IgnoreScanDecision extends ScanDecision {
  const IgnoreScanDecision(this.reason, this.relatedAt);

  final IgnoredScanReason reason;
  final DateTime? relatedAt;
}

/// Decides what a scan of [task]'s code at [now] does.
///
/// [openOccurrences] are the task's open occurrences (after syncing);
/// [latest] is its most recent occurrence of any status.
ScanDecision decideScan({
  required Task task,
  required List<Occurrence> openOccurrences,
  required Occurrence? latest,
  required DateTime now,
  required tz.Location location,
}) {
  final due =
      openOccurrences
          .where((o) => o.isOpen && !o.scheduledAt.isAfter(now))
          .toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  if (task.isActive && due.isNotEmpty) {
    final oldest = due.first;
    return CompleteOccurrenceDecision(
      oldest,
      pointsFor(task, oldest.scheduledAt, now),
    );
  }
  if (!task.isActive) {
    return IgnoreScanDecision(IgnoredScanReason.expired, latest?.scheduledAt);
  }
  if (latest != null && latest.status == OccurrenceStatus.missed) {
    return IgnoreScanDecision(IgnoredScanReason.expired, latest.scheduledAt);
  }
  final next = task.schedule.nextAfter(now, location);
  if (next != null) return IgnoreScanDecision(IgnoredScanReason.tooEarly, next);
  return IgnoreScanDecision(IgnoredScanReason.expired, latest?.scheduledAt);
}
