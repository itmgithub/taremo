import 'package:taremo/application/use_cases/after_change.dart';
import 'package:taremo/domain/clock.dart';
import 'package:taremo/domain/completion/completion_attempt.dart';
import 'package:taremo/domain/completion/completion_outcome.dart';
import 'package:taremo/domain/completion/scan_decision.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/scan_event.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/repositories/occurrence_repository.dart';
import 'package:taremo/domain/repositories/points_repository.dart';
import 'package:taremo/domain/repositories/scan_event_repository.dart';
import 'package:taremo/domain/repositories/task_repository.dart';
import 'package:taremo/domain/repositories/unit_of_work.dart';
import 'package:taremo/services/occurrence_sync.dart';
import 'package:timezone/timezone.dart' as tz;

/// Completes a task, whatever its type: checks the attempt, then completes
/// the moment that is due or logs why that was not possible.
class CompleteTask {
  CompleteTask({
    required this._tasks,
    required this._occurrences,
    required this._points,
    required this._scanEvents,
    required this._unitOfWork,
    required this._sync,
    required this._afterChange,
    required this._clock,
    required this._location,
  });

  final TaskRepository _tasks;
  final OccurrenceRepository _occurrences;
  final PointsRepository _points;
  final ScanEventRepository _scanEvents;
  final UnitOfWork _unitOfWork;
  final OccurrenceSync _sync;
  final AfterChange _afterChange;
  final Clock _clock;
  final tz.Location Function() _location;

  Future<CompletionOutcome> call(CompletionAttempt attempt) =>
      switch (attempt) {
        ScannedCode() => _scanned(attempt),
        TypedTaskCode() => _typed(attempt),
      };

  Future<CompletionOutcome> _scanned(ScannedCode attempt) async {
    final code = CodePhrase.tryParse(attempt.text);
    final task = code == null
        ? null
        : await _tasks.findByScanKey(QrCodeCompletion.scanKeyFor(code));
    final taskId = task?.id;
    if (task == null || taskId == null) return const UnknownCode();
    final expected = attempt.expectedTaskId;
    if (expected != null && taskId != expected) return const WrongTask();
    return await _complete(task, taskId);
  }

  Future<CompletionOutcome> _typed(TypedTaskCode attempt) async {
    final task = await _tasks.getById(attempt.taskId);
    if (task == null) return const UnknownCode();
    return switch (task.completion) {
      TaskCodeCompletion(:final code) when code.matches(attempt.text) =>
        await _complete(task, attempt.taskId),
      _ => const WrongTaskCode(),
    };
  }

  /// The proof was right; what happens now depends only on the time.
  Future<CompletionOutcome> _complete(Task task, int taskId) async {
    // Make sure missed / newly due moments are up to date first.
    await _sync.run();
    final now = _clock.now();
    final decision = decideScan(
      task: task,
      openOccurrences: await _occurrences.getOpenForTask(taskId),
      latest: await _occurrences.getLatestForTask(taskId),
      now: now,
      location: _location(),
    );

    final CompletionOutcome outcome;
    switch (decision) {
      case CompleteOccurrenceDecision(:final occurrence, :final points):
        await _unitOfWork.run(() async {
          await _occurrences.update(occurrence.complete(now, points));
          await _points.add(points, occurrenceId: occurrence.id);
        });
        outcome = Completed(
          taskName: task.name,
          pointsAwarded: points,
          pointsPossible: task.points ?? 0,
        );
      case IgnoreScanDecision(:final reason, :final relatedAt):
        await _scanEvents.add(
          ScanEvent(
            id: null,
            taskId: taskId,
            taskName: task.name,
            scannedAt: now,
            reason: reason,
            relatedAt: relatedAt,
          ),
        );
        outcome = ScanIgnored(
          taskName: task.name,
          reason: reason,
          relatedAt: relatedAt,
        );
    }
    // Cancels the remaining repeat alarms of a completed moment.
    await _afterChange();
    return outcome;
  }
}
