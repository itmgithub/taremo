import 'package:taremo/domain/clock.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/occurrence_planner.dart';
import 'package:taremo/domain/repositories/occurrence_repository.dart';
import 'package:taremo/domain/repositories/task_repository.dart';
import 'package:taremo/services/notifications/alarm_planning_policy.dart';
import 'package:taremo/services/notifications/alarm_request.dart';
import 'package:taremo/services/notifications/alarm_texts.dart';
import 'package:taremo/services/notifications/notification_service.dart';
import 'package:timezone/timezone.dart' as tz;

/// The single place that schedules notifications.
///
/// Facade + reconciliation: [resync] computes the desired set of
/// notifications, compares it with what the OS has pending, and only applies
/// the difference. It is idempotent and safe to call often.
class AlarmScheduler {
  AlarmScheduler({
    required this._tasks,
    required this._occurrences,
    required this._notifications,
    required this._policy,
    required this._clock,
    required this._location,
    required this._texts,
  });

  final TaskRepository _tasks;
  final OccurrenceRepository _occurrences;
  final NotificationService _notifications;
  final AlarmPlanningPolicy _policy;
  final Clock _clock;
  final tz.Location Function() _location;
  final AlarmTexts Function() _texts;

  Future<void>? _running;
  bool _again = false;

  /// Reconciles scheduled notifications with the current tasks.
  ///
  /// Calls made while a resync runs trigger exactly one more run afterwards.
  Future<void> resync() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    do {
      _again = false;
      await _resyncOnce();
    } while (_again);
  }

  Future<void> _resyncOnce() async {
    final texts = _texts();
    final desired = {for (final r in await desiredAlarms(texts)) r.id: r};
    final pending = {for (final p in await _notifications.pending()) p.id: p};

    for (final p in pending.values.toList()) {
      final want = desired[p.id];
      if (want == null ||
          want.title != p.title ||
          want.body != p.body ||
          want.payload != p.payload) {
        await _notifications.cancel(p.id);
        pending.remove(p.id);
      }
    }
    for (final request in desired.values) {
      if (!pending.containsKey(request.id)) {
        await _notifications.schedule(
          request,
          completeAction: texts.completeAction,
        );
      }
    }
  }

  /// The notifications that should be pending right now, soonest first.
  Future<List<AlarmRequest>> desiredAlarms(AlarmTexts texts) async =>
      (await _allAlarms(texts)).take(_policy.maxCount).toList();

  /// When the platform's limit ([AlarmPlanningPolicy.maxCount], 64 on iOS)
  /// cuts the planned alarms short: the moment of the last alarm that still
  /// fits. `null` when every alarm in the window fits.
  ///
  /// Later alarms are planned when the app runs again.
  Future<DateTime?> limitedUntil(AlarmTexts texts) async {
    final all = await _allAlarms(texts);
    return all.length > _policy.maxCount ? all[_policy.maxCount - 1].at : null;
  }

  /// The alarms in the window, soonest first; at least the first
  /// [AlarmPlanningPolicy.maxCount] are exact, beyond that it may stop early.
  Future<List<AlarmRequest>> _allAlarms(AlarmTexts texts) async {
    final now = _clock.now();
    final until = now.add(_policy.window);
    final location = _location();
    final open = await _occurrences.watchOpen().first;
    final requests = <AlarmRequest>[];

    for (final task in await _tasks.getAll()) {
      final id = task.id;
      if (!task.isActive || id == null) continue;
      // Repeats of moments that are already due but still open.
      for (final o in open.where((o) => o.taskId == id)) {
        requests.addAll(
          _requestsFor(task, id, o, now, location, texts, onlyRepeats: true),
        );
      }
      // Upcoming moments. One task never needs more than the limit; the
      // limit applies per task, so a busy task cannot crowd out the others
      // before sorting.
      final start = requests.length;
      var cursor = now;
      while (true) {
        final next = task.schedule.nextAfter(cursor, location);
        if (next == null || next.isAfter(until)) break;
        final moment = Occurrence(
          id: null,
          taskId: id,
          taskName: task.name,
          scheduledAt: next,
        );
        requests.addAll(_requestsFor(task, id, moment, now, location, texts));
        cursor = next;
        if (requests.length - start > _policy.maxCount) break;
      }
    }
    requests.sort((a, b) => a.at.compareTo(b.at));
    return requests;
  }

  Iterable<AlarmRequest> _requestsFor(
    Task task,
    int taskId,
    Occurrence occurrence,
    DateTime now,
    tz.Location location,
    AlarmTexts texts, {
    bool onlyRepeats = false,
  }) sync* {
    final description = task.description?.trim();
    final body = description == null || description.isEmpty
        ? texts.defaultBody
        : description;
    // Index 0 is the alarm itself, then the repeats. A repeat at or after the
    // moment the occurrence counts as missed is useless: it could no longer
    // be completed.
    final offsets = [Duration.zero, ...task.repeatOffsets];
    final missed = missedAt(task, occurrence.scheduledAt, location);
    for (var repeatIndex = 0; repeatIndex < offsets.length; repeatIndex++) {
      if (onlyRepeats && repeatIndex == 0) continue;
      final at = occurrence.scheduledAt.add(offsets[repeatIndex]);
      if (!at.isAfter(now)) continue;
      if (repeatIndex > 0 && missed != null && !at.isBefore(missed)) break;
      final payload = AlarmPayload(
        taskId: taskId,
        scheduledAt: occurrence.scheduledAt,
        repeatIndex: repeatIndex,
        firesAt: at,
      );
      yield AlarmRequest(
        id: alarmId(payload),
        at: at,
        title: repeatIndex == 0
            ? task.name
            : '${texts.repeatPrefix}${task.name}',
        body: body,
        payload: payload.encode(),
      );
    }
  }
}
