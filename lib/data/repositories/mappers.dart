import 'dart:convert';

import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/db/tables.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/scan_event.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';

// Converts between drift rows and domain models. Drift types never leave
// the data layer (DEVELOPER.md §4).

Task taskFromRow(TaskRow row) => Task(
  id: row.id,
  name: row.name,
  description: row.description,
  completion: CompletionMethod.fromJson(
    (jsonDecode(row.completionJson) as Map).cast<String, Object?>(),
  ),
  schedule: Schedule.fromJson(
    (jsonDecode(row.scheduleJson) as Map).cast<String, Object?>(),
  ),
  points: row.points,
  pointsWindowMinutes: row.pointsWindowMinutes,
  repeatAlarm: row.repeatAlarm,
  repeatIntervalMinutes: row.repeatIntervalMinutes,
  repeatCount: row.repeatCount,
  lateAfterMinutes: row.lateAfterMinutes,
  isActive: row.isActive,
  syncedUntil: row.syncedUntil?.toUtc(),
);

Occurrence occurrenceFromRow(OccurrenceRow row) => Occurrence(
  id: row.id,
  taskId: row.taskId,
  taskName: row.taskName,
  scheduledAt: row.scheduledAt.toUtc(),
  completedAt: row.completedAt?.toUtc(),
  status: OccurrenceStatus.values.byName(row.status.name),
  pointsAwarded: row.pointsAwarded,
);

OccurrenceStatusColumn statusToColumn(OccurrenceStatus status) =>
    OccurrenceStatusColumn.values.byName(status.name);

LadderStep ladderStepFromRow(LadderStepRow row) => LadderStep(
  id: row.id,
  points: row.points,
  name: row.name,
  description: row.description,
);

ScanEvent scanEventFromRow(ScanEventRow row) => ScanEvent(
  id: row.id,
  taskId: row.taskId,
  taskName: row.taskName,
  scannedAt: row.scannedAt.toUtc(),
  reason: IgnoredScanReason.values.byName(row.reason.name),
  relatedAt: row.relatedAt?.toUtc(),
);
