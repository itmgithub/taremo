import 'package:flutter/widgets.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/features/settings/tasks/schedule_draft.dart';

/// Applies an edit to the draft and shows the result.
typedef DraftUpdate = void Function([VoidCallback? update]);

/// What is filled in in the task editor. May be incomplete or not valid; see
/// [toTask].
class TaskDraft {
  /// A new task, with the defaults. [now] is local time.
  TaskDraft(DateTime now) : schedule = ScheduleDraft.initial(now);

  final name = TextEditingController();
  final description = TextEditingController();
  final code = TextEditingController();
  final points = TextEditingController(text: '1');
  final window = TextEditingController(text: '30');

  ScheduleDraft schedule;
  bool earnPoints = false;
  bool timeLimit = false;
  bool repeatAlarm = false;
  int repeatInterval = 5;
  int repeatCount = 3;

  /// The chosen "too late" time (`null` = never). Until the user chooses, the
  /// default follows the reminders.
  int? chosenLateAfter;
  bool lateAfterChosen = false;
  TaskType type = TaskType.qrCode;
  bool active = true;

  /// Fills in the values of an existing [task]. [now] is local time.
  void load(Task task, DateTime now) {
    name.text = task.name;
    description.text = task.description ?? '';
    type = task.completion.type;
    code.text = switch (task.completion) {
      QrCodeCompletion(:final code) => code.value,
      TaskCodeCompletion(:final code) => code.value,
    };
    schedule = ScheduleDraft.fromSchedule(task.schedule, now);
    earnPoints = task.points != null;
    points.text = '${task.points ?? 1}';
    timeLimit = task.pointsWindowMinutes != null;
    window.text = '${task.pointsWindowMinutes ?? 30}';
    repeatAlarm = task.repeatAlarm;
    repeatInterval = task.repeatIntervalMinutes;
    repeatCount = task.repeatCount;
    chosenLateAfter = task.lateAfterMinutes;
    lateAfterChosen = true;
    active = task.isActive;
  }

  void dispose() {
    for (final c in [name, description, code, points, window]) {
      c.dispose();
    }
  }

  /// When the last reminder goes off, with the choices made so far.
  Duration get lastReminder => repeatAlarm
      ? Duration(minutes: repeatInterval * repeatCount)
      : Duration.zero;

  /// The "too late" time as it will be saved: never before the last reminder.
  int? get lateAfter {
    if (!lateAfterChosen) return Task.suggestedLateAfter(lastReminder);
    final chosen = chosenLateAfter;
    return chosen == null
        ? null
        : Task.suggestedLateAfter(lastReminder, chosen);
  }

  /// The type with its settings, or `null` while they are not valid.
  CompletionMethod? toCompletion() {
    final phrase = CodePhrase.tryParse(code.text);
    if (phrase == null) return null;
    return switch (type) {
      TaskType.qrCode => QrCodeCompletion(phrase),
      TaskType.taskCode => TaskCodeCompletion(phrase),
    };
  }

  /// The task as filled in, or `null` while the code or the schedule is not
  /// valid.
  Task? toTask({required int? id, required DateTime? syncedUntil}) {
    final completion = toCompletion();
    final planned = schedule.toSchedule();
    if (completion == null || planned == null) return null;
    final about = description.text.trim();
    return Task(
      id: id,
      name: name.text.trim(),
      description: about.isEmpty ? null : about,
      completion: completion,
      schedule: planned,
      points: earnPoints ? (int.tryParse(points.text.trim()) ?? 0) : null,
      pointsWindowMinutes: earnPoints && timeLimit
          ? (int.tryParse(window.text.trim()) ?? 0)
          : null,
      repeatAlarm: repeatAlarm,
      repeatIntervalMinutes: repeatInterval,
      repeatCount: repeatCount,
      lateAfterMinutes: lateAfter,
      isActive: active,
      syncedUntil: syncedUntil,
    );
  }
}
