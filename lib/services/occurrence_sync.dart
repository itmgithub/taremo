import 'package:taremo/domain/clock.dart';
import 'package:taremo/domain/recurrence/occurrence_planner.dart';
import 'package:taremo/domain/repositories/occurrence_repository.dart';
import 'package:taremo/domain/repositories/task_repository.dart';
import 'package:taremo/domain/repositories/unit_of_work.dart';
import 'package:timezone/timezone.dart' as tz;

/// Brings the stored occurrences up to date with the current time:
/// adds moments that became due and marks missed ones.
///
/// Idempotent: running it twice in a row changes nothing the second time.
class OccurrenceSync {
  OccurrenceSync({
    required this._tasks,
    required this._occurrences,
    required this._unitOfWork,
    required this._clock,
    required this._location,
  });

  final TaskRepository _tasks;
  final OccurrenceRepository _occurrences;
  final UnitOfWork _unitOfWork;
  final Clock _clock;
  final tz.Location Function() _location;

  Future<void>? _running;

  /// Runs a sync; concurrent calls share the same run.
  Future<void> run() => _running ??= _run().whenComplete(() => _running = null);

  Future<void> _run() async {
    final now = _clock.now();
    final location = _location();
    for (final task in await _tasks.getAll()) {
      final id = task.id;
      if (id == null) continue;
      await _unitOfWork.run(() async {
        final plan = planSync(
          task: task,
          openOccurrences: await _occurrences.getOpenForTask(id),
          now: now,
          location: location,
        );
        await _occurrences.insertAll(plan.newOccurrences);
        for (final missed in plan.missed) {
          await _occurrences.update(missed);
        }
        await _tasks.setSyncedUntil(id, plan.syncedUntil);
      });
    }
  }
}
