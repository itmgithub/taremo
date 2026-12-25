import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/occurrence_planner.dart';

/// One row on the home screen.
@immutable
class HomeItem {
  const HomeItem({
    required this.task,
    required this.at,
    this.isDue = false,
    this.lateAt,
  });

  final Task task;

  /// The due moment (UTC).
  final DateTime at;

  /// The moment has come and the task can be completed now.
  final bool isDue;

  /// For a due task: when it is too late; `null` if it never is.
  final DateTime? lateAt;
}

/// Due moments first (oldest first), then each active task's next
/// moment, soonest first.
final homeItemsProvider = Provider<AsyncValue<List<HomeItem>>>((ref) {
  final tasks = ref.watch(tasksProvider);
  final open = ref.watch(openOccurrencesProvider);
  final now =
      ref.watch(minuteTickProvider).value ?? ref.watch(clockProvider).now();
  final location = ref.watch(locationProvider)();

  if (tasks is AsyncLoading || open is AsyncLoading) {
    return const AsyncLoading();
  }
  final byId = {
    for (final t in tasks.value ?? const <Task>[])
      if (t case Task(isActive: true, :final id?)) id: t,
  };
  final due = <HomeItem>[];
  for (final o in open.value ?? const <Occurrence>[]) {
    final task = byId[o.taskId];
    if (task != null && !o.scheduledAt.isAfter(now)) {
      due.add(
        HomeItem(
          task: task,
          at: o.scheduledAt,
          isDue: true,
          lateAt: task.lateAfterMinutes == null
              ? null
              : missedAt(task, o.scheduledAt, location),
        ),
      );
    }
  }
  final upcoming = <HomeItem>[];
  for (final task in byId.values) {
    final next = task.schedule.nextAfter(now, location);
    if (next != null) {
      upcoming.add(HomeItem(task: task, at: next));
    }
  }
  due.sort((a, b) => a.at.compareTo(b.at));
  upcoming.sort((a, b) => a.at.compareTo(b.at));
  return AsyncData([...due, ...upcoming]);
});
