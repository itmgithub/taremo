import 'package:meta/meta.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/recurrence/schedule.dart';

/// Choices for [Task.repeatIntervalMinutes].
const List<int> repeatIntervalOptions = [1, 2, 5, 10, 15];

/// Choices for [Task.repeatCount].
const List<int> repeatCountOptions = [1, 2, 3, 4, 5];

/// Choices for [Task.lateAfterMinutes], next to "never".
const List<int> lateAfterOptions = [
  5, 10, 15, 30, 45, 60, 90, 120, 240, 480, 1440, //
];

/// A task the user has to do, one or more times.
@immutable
final class Task {
  const Task({
    required this.id,
    required this.name,
    required this.completion,
    required this.schedule,
    this.description,
    this.points,
    this.pointsWindowMinutes,
    this.repeatAlarm = false,
    this.repeatIntervalMinutes = defaultRepeatIntervalMinutes,
    this.repeatCount = defaultRepeatCount,
    this.lateAfterMinutes = defaultLateAfterMinutes,
    this.isActive = true,
    this.syncedUntil,
  });

  static const defaultRepeatIntervalMinutes = 5;
  static const defaultRepeatCount = 3;

  /// See [suggestedLateAfter] for a task whose reminders go on longer.
  static const defaultLateAfterMinutes = 60;

  /// The shortest choice of at least [minutes] that is not before
  /// [lastReminder]. Without [minutes]: the default for a new task.
  static int suggestedLateAfter(
    Duration lastReminder, [
    int minutes = defaultLateAfterMinutes,
  ]) {
    final last = lastReminder.inMinutes;
    if (minutes >= last) return minutes;
    return lateAfterOptions.firstWhere((o) => o >= last, orElse: () => last);
  }

  /// `null` for a task that has not been saved yet.
  final int? id;
  final String name;
  final String? description;

  /// The type of task: how it is completed.
  final CompletionMethod completion;
  final Schedule schedule;

  /// Points earned on completion; `null` means the task earns no points.
  final int? points;

  /// Points are only earned within this many minutes after the scheduled
  /// time; `null` means no time limit.
  final int? pointsWindowMinutes;

  /// Repeat the alarm [repeatCount] times, every [repeatIntervalMinutes].
  final bool repeatAlarm;
  final int repeatIntervalMinutes;
  final int repeatCount;

  /// The task is too late, and counts as missed, this many minutes after its
  /// scheduled moment. `null` means never: any time after the scheduled
  /// moment is fine (for a recurring task until its next moment). Never
  /// shorter than [lastReminder].
  final int? lateAfterMinutes;
  final bool isActive;

  /// Occurrences have been generated up to this instant (UTC).
  final DateTime? syncedUntil;

  bool get isRecurring => schedule is RecurringSchedule;

  /// When the repeated alarms go off, after the scheduled moment. Empty when
  /// the alarm does not repeat.
  List<Duration> get repeatOffsets => [
    if (repeatAlarm)
      for (var i = 1; i <= repeatCount; i++)
        Duration(minutes: repeatIntervalMinutes * i),
  ];

  /// When the last repeated alarm goes off, after the scheduled moment; zero
  /// when the alarm does not repeat.
  Duration get lastReminder => repeatOffsets.lastOrNull ?? Duration.zero;

  /// Whether the task would be too late while reminders are still to come.
  bool get isLateBeforeLastReminder => switch (lateAfterMinutes) {
    final minutes? => minutes < lastReminder.inMinutes,
    null => false,
  };

  Task copyWith({
    int? id,
    String? name,
    String? Function()? description,
    CompletionMethod? completion,
    Schedule? schedule,
    int? Function()? points,
    int? Function()? pointsWindowMinutes,
    bool? repeatAlarm,
    int? repeatIntervalMinutes,
    int? repeatCount,
    int? Function()? lateAfterMinutes,
    bool? isActive,
    DateTime? Function()? syncedUntil,
  }) {
    return Task(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description != null ? description() : this.description,
      completion: completion ?? this.completion,
      schedule: schedule ?? this.schedule,
      points: points != null ? points() : this.points,
      pointsWindowMinutes: pointsWindowMinutes != null
          ? pointsWindowMinutes()
          : this.pointsWindowMinutes,
      repeatAlarm: repeatAlarm ?? this.repeatAlarm,
      repeatIntervalMinutes:
          repeatIntervalMinutes ?? this.repeatIntervalMinutes,
      repeatCount: repeatCount ?? this.repeatCount,
      lateAfterMinutes: lateAfterMinutes != null
          ? lateAfterMinutes()
          : this.lateAfterMinutes,
      isActive: isActive ?? this.isActive,
      syncedUntil: syncedUntil != null ? syncedUntil() : this.syncedUntil,
    );
  }
}
