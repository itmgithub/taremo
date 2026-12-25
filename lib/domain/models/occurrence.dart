import 'package:meta/meta.dart';

/// Status of an [Occurrence]. Transitions: `open → done`, `open → missed`.
enum OccurrenceStatus { open, done, missed }

/// One scheduled moment of a task.
@immutable
final class Occurrence {
  const Occurrence({
    required this.id,
    required this.taskId,
    required this.taskName,
    required this.scheduledAt,
    this.status = OccurrenceStatus.open,
    this.completedAt,
    this.pointsAwarded = 0,
  });

  final int? id;

  /// `null` once the task has been deleted; [taskName] keeps history readable.
  final int? taskId;
  final String taskName;
  final DateTime scheduledAt;
  final OccurrenceStatus status;
  final DateTime? completedAt;
  final int pointsAwarded;

  bool get isOpen => status == OccurrenceStatus.open;

  /// Marks this occurrence as done at [at], earning [points].
  Occurrence complete(DateTime at, int points) {
    _requireOpen();
    return _copy(
      status: OccurrenceStatus.done,
      completedAt: at.toUtc(),
      pointsAwarded: points,
    );
  }

  /// Marks this occurrence as missed.
  Occurrence markMissed() {
    _requireOpen();
    return _copy(status: OccurrenceStatus.missed);
  }

  void _requireOpen() {
    if (!isOpen) {
      throw StateError('Occurrence $id is already ${status.name}');
    }
  }

  Occurrence _copy({
    required OccurrenceStatus status,
    DateTime? completedAt,
    int pointsAwarded = 0,
  }) => Occurrence(
    id: id,
    taskId: taskId,
    taskName: taskName,
    scheduledAt: scheduledAt,
    status: status,
    completedAt: completedAt,
    pointsAwarded: pointsAwarded,
  );
}
