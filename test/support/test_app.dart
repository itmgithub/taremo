import 'package:taremo/application/use_cases/after_change.dart';
import 'package:taremo/application/use_cases/backup.dart';
import 'package:taremo/application/use_cases/complete_task.dart';
import 'package:taremo/application/use_cases/save_task.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/drift_unit_of_work.dart';
import 'package:taremo/data/repositories/drift_ladder_repository.dart';
import 'package:taremo/data/repositories/drift_occurrence_repository.dart';
import 'package:taremo/data/repositories/drift_points_repository.dart';
import 'package:taremo/data/repositories/drift_scan_event_repository.dart';
import 'package:taremo/data/repositories/drift_task_repository.dart';
import 'package:taremo/domain/completion/completion_attempt.dart';
import 'package:taremo/domain/completion/completion_outcome.dart';
import 'package:taremo/services/notifications/alarm_planning_policy.dart';
import 'package:taremo/services/notifications/alarm_scheduler.dart';
import 'package:taremo/services/notifications/alarm_texts.dart';
import 'package:taremo/services/occurrence_sync.dart';
import 'package:timezone/timezone.dart' as tz;

import 'fake_clock.dart';
import 'fake_notification_service.dart';

/// Wires the real services to an in-memory database, a fake clock and fake
/// notifications.
class TestApp {
  TestApp(this.clock, this.location, {AlarmPlanningPolicy? policy})
    : db = AppDatabase.memory() {
    tasks = DriftTaskRepository(db, clock);
    occurrences = DriftOccurrenceRepository(db);
    points = DriftPointsRepository(db, clock);
    ladder = DriftLadderRepository(db);
    scanEvents = DriftScanEventRepository(db);
    final unitOfWork = DriftUnitOfWork(db);
    sync = OccurrenceSync(
      tasks: tasks,
      occurrences: occurrences,
      unitOfWork: unitOfWork,
      clock: clock,
      location: () => location,
    );
    alarms = AlarmScheduler(
      tasks: tasks,
      occurrences: occurrences,
      notifications: notifications,
      policy: policy ?? const AndroidAlarmPlanningPolicy(),
      clock: clock,
      location: () => location,
      texts: () => const AlarmTexts(
        defaultBody: 'Time for your task',
        repeatPrefix: 'Reminder: ',
        completeAction: 'Scan',
      ),
    );
    final afterChange = AfterChange(sync: sync, alarms: alarms);
    saveTask = SaveTask(tasks: tasks, clock: clock, afterChange: afterChange);
    exportBackup = ExportBackup(tasks: tasks, ladder: ladder, clock: clock);
    restoreBackup = RestoreBackup(
      tasks: tasks,
      ladder: ladder,
      unitOfWork: unitOfWork,
      afterChange: afterChange,
    );
    completeTask = CompleteTask(
      tasks: tasks,
      occurrences: occurrences,
      points: points,
      scanEvents: scanEvents,
      unitOfWork: unitOfWork,
      sync: sync,
      afterChange: afterChange,
      clock: clock,
      location: () => location,
    );
  }

  final FakeClock clock;
  final tz.Location location;
  final AppDatabase db;
  final notifications = FakeNotificationService();
  late final DriftTaskRepository tasks;
  late final DriftOccurrenceRepository occurrences;
  late final DriftPointsRepository points;
  late final DriftLadderRepository ladder;
  late final DriftScanEventRepository scanEvents;
  late final OccurrenceSync sync;
  late final AlarmScheduler alarms;
  late final SaveTask saveTask;
  late final CompleteTask completeTask;
  late final ExportBackup exportBackup;
  late final RestoreBackup restoreBackup;

  Future<CompletionOutcome> completeScan(String text, {int? expectedTaskId}) =>
      completeTask(ScannedCode(text, expectedTaskId: expectedTaskId));

  Future<void> dispose() => db.close();
}
