import 'package:taremo/domain/models/task.dart';

/// Points earned by completing [task]'s occurrence scheduled at [scheduledAt]
/// at [completedAt].
int pointsFor(Task task, DateTime scheduledAt, DateTime completedAt) {
  final points = task.points;
  if (points == null || points <= 0) return 0;
  final window = task.pointsWindowMinutes;
  if (window == null) return points;
  final deadline = scheduledAt.add(Duration(minutes: window));
  return completedAt.isAfter(deadline) ? 0 : points;
}
