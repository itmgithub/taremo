import 'package:taremo/application/use_cases/after_change.dart';
import 'package:taremo/domain/clock.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/repositories/task_repository.dart';

/// Why a task could not be saved.
enum SaveTaskError {
  nameRequired,
  codeTaken,
  invalidSchedule,
  onceInPast,
  invalidPoints,
  invalidWindow,

  /// The task would be too late before its last reminder.
  lateBeforeLastReminder,
}

/// Validates and stores a task, then updates occurrences and alarms.
class SaveTask {
  SaveTask({
    required this._tasks,
    required this._clock,
    required this._afterChange,
  });

  final TaskRepository _tasks;
  final Clock _clock;
  final AfterChange _afterChange;

  /// Returns the errors found; an empty list means the task was saved.
  Future<List<SaveTaskError>> call(Task task) async {
    final errors = await validate(task);
    if (errors.isNotEmpty) return errors;

    final now = _clock.now();
    final id = task.id;
    final existing = id == null ? null : await _tasks.getById(id);
    // A new task, or a changed schedule, starts counting from now: moments
    // in the past are not added to the history.
    final scheduleChanged =
        existing == null || existing.schedule != task.schedule;
    await _tasks.save(
      task.copyWith(
        syncedUntil: () => scheduleChanged ? now : existing.syncedUntil,
      ),
    );
    await _afterChange();
    return const [];
  }

  Future<List<SaveTaskError>> validate(Task task) async {
    final errors = <SaveTaskError>[];
    if (task.name.trim().isEmpty) errors.add(SaveTaskError.nameRequired);
    final scanKey = task.completion.scanKey;
    final owner = scanKey == null ? null : await _tasks.findByScanKey(scanKey);
    if (owner != null && owner.id != task.id) {
      errors.add(SaveTaskError.codeTaken);
    }
    switch (task.schedule) {
      case OnceSchedule(:final at):
        final id = task.id;
        final existing = id == null ? null : await _tasks.getById(id);
        final unchanged = existing?.schedule == task.schedule;
        if (!unchanged && !at.isAfter(_clock.now())) {
          errors.add(SaveTaskError.onceInPast);
        }
      case RecurringSchedule(:final preset, :final startsAt, :final endsAt):
        if (!preset.isValid || (endsAt != null && !endsAt.isAfter(startsAt))) {
          errors.add(SaveTaskError.invalidSchedule);
        }
    }
    final points = task.points;
    if (points != null && points <= 0) errors.add(SaveTaskError.invalidPoints);
    final window = task.pointsWindowMinutes;
    if (window != null && window <= 0) errors.add(SaveTaskError.invalidWindow);
    if (task.isLateBeforeLastReminder) {
      errors.add(SaveTaskError.lateBeforeLastReminder);
    }
    return errors;
  }
}
