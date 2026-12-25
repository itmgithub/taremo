import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/domain/completion/scan_decision.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/scan_event.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/occurrence_planner.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  late tz.Location ams;

  setUpAll(() {
    tzdata.initializeTimeZones();
    ams = tz.getLocation('Europe/Amsterdam');
  });

  DateTime local(int y, int m, int d, [int h = 0, int min = 0]) =>
      tz.TZDateTime(ams, y, m, d, h, min).toUtc();

  Task daily({DateTime? syncedUntil, bool active = true, int? points}) => Task(
    id: 1,
    name: 'Plants',
    completion: QrCodeCompletion(CodePhrase.tryParse('plants')!),
    schedule: RecurringSchedule(
      preset: DailyPreset(const [ClockTime(8, 0)]),
      startsAt: local(2026, 1, 1),
    ),
    syncedUntil: syncedUntil,
    isActive: active,
    points: points,
    pointsWindowMinutes: points == null ? null : 30,
  );

  Occurrence occ(DateTime at, [OccurrenceStatus s = OccurrenceStatus.open]) =>
      Occurrence(
        id: 7,
        taskId: 1,
        taskName: 'Plants',
        scheduledAt: at,
        status: s,
      );

  group('planSync', () {
    test('a new task does not backfill the past', () {
      final now = local(2026, 1, 5, 9);
      final plan = planSync(
        task: daily(),
        openOccurrences: const [],
        now: now,
        location: ams,
      );
      expect(plan.newOccurrences, isEmpty);
      expect(plan.syncedUntil, now);
    });

    test('generates due moments; only the latest stays open', () {
      final plan = planSync(
        task: daily(syncedUntil: local(2026, 1, 2, 12)),
        openOccurrences: const [],
        now: local(2026, 1, 5, 8, 30),
        location: ams,
      );
      expect(plan.newOccurrences.map((o) => o.scheduledAt), [
        local(2026, 1, 3, 8),
        local(2026, 1, 4, 8),
        local(2026, 1, 5, 8),
      ]);
      expect(plan.newOccurrences.map((o) => o.status), [
        OccurrenceStatus.missed,
        OccurrenceStatus.missed,
        OccurrenceStatus.open,
      ]);
    });

    test('an open occurrence is missed when the next one arrives', () {
      final plan = planSync(
        task: daily(syncedUntil: local(2026, 1, 5, 9)),
        openOccurrences: [occ(local(2026, 1, 5, 8))],
        now: local(2026, 1, 6, 8),
        location: ams,
      );
      expect(plan.missed.single.scheduledAt, local(2026, 1, 5, 8));
      expect(plan.newOccurrences.single.isOpen, isTrue);
    });

    /// Whether the 08:00 moment of [task] is missed at [now].
    bool missedBy(Task task, DateTime now) => planSync(
      task: task,
      openOccurrences: [occ(local(2026, 1, 5, 8))],
      now: now,
      location: ams,
    ).missed.isNotEmpty;

    test('a one-time task is missed after an hour by default', () {
      final task = daily().copyWith(
        schedule: OnceSchedule(local(2026, 1, 5, 8)),
      );
      expect(missedBy(task, local(2026, 1, 5, 8, 59)), isFalse);
      expect(missedBy(task, local(2026, 1, 5, 9)), isTrue);
    });

    test('a recurring task is missed at its own time, not the next moment', () {
      final task = daily().copyWith(lateAfterMinutes: () => 30);
      expect(missedBy(task, local(2026, 1, 5, 8, 29)), isFalse);
      expect(missedBy(task, local(2026, 1, 5, 8, 30)), isTrue);
    });

    test('the next moment comes first when the time is longer', () {
      final task = daily().copyWith(lateAfterMinutes: () => 48 * 60);
      expect(missedBy(task, local(2026, 1, 6, 7, 59)), isFalse);
      expect(missedBy(task, local(2026, 1, 6, 8)), isTrue);
    });

    test('never too late: a recurring task is open until its next moment', () {
      final task = daily().copyWith(lateAfterMinutes: () => null);
      expect(missedBy(task, local(2026, 1, 6, 7, 59)), isFalse);
      expect(missedBy(task, local(2026, 1, 6, 8)), isTrue);
    });

    test('never too late: a one-time task stays open', () {
      final task = daily().copyWith(
        schedule: OnceSchedule(local(2026, 1, 5, 8)),
        lateAfterMinutes: () => null,
      );
      expect(missedBy(task, local(2027, 1, 5)), isFalse);
    });

    test('the time limit for points does not decide when it is too late', () {
      // daily(points: 3) has a time limit of 30 minutes.
      final task = daily(points: 3)
          .copyWith(schedule: OnceSchedule(local(2026, 1, 5, 8)));
      expect(missedBy(task, local(2026, 1, 5, 8, 45)), isFalse);
    });

    test('inactive tasks get no new occurrences', () {
      final plan = planSync(
        task: daily(syncedUntil: local(2026, 1, 2), active: false),
        openOccurrences: const [],
        now: local(2026, 1, 5, 9),
        location: ams,
      );
      expect(plan.newOccurrences, isEmpty);
    });

    test('backfill is limited', () {
      final plan = planSync(
        task: daily(syncedUntil: local(2025, 1, 1)),
        openOccurrences: const [],
        now: local(2026, 1, 5, 9),
        location: ams,
      );
      expect(plan.newOccurrences.length, lessThanOrEqualTo(32));
    });
  });

  group('decideScan', () {
    test('completes the oldest due occurrence with points', () {
      final decision = decideScan(
        task: daily(points: 3),
        openOccurrences: [occ(local(2026, 1, 5, 8))],
        latest: occ(local(2026, 1, 5, 8)),
        now: local(2026, 1, 5, 8, 10),
        location: ams,
      );
      expect(decision, isA<CompleteOccurrenceDecision>());
      expect((decision as CompleteOccurrenceDecision).points, 3);
    });

    test('completes without points after the time limit', () {
      final decision = decideScan(
        task: daily(points: 3),
        openOccurrences: [occ(local(2026, 1, 5, 8))],
        latest: occ(local(2026, 1, 5, 8)),
        now: local(2026, 1, 5, 9),
        location: ams,
      );
      expect((decision as CompleteOccurrenceDecision).points, 0);
    });

    test('too early: logged with the next due moment', () {
      final decision = decideScan(
        task: daily(),
        openOccurrences: const [],
        latest: occ(local(2026, 1, 5, 8), OccurrenceStatus.done),
        now: local(2026, 1, 5, 12),
        location: ams,
      );
      expect(decision, isA<IgnoreScanDecision>());
      decision as IgnoreScanDecision;
      expect(decision.reason, IgnoredScanReason.tooEarly);
      expect(decision.relatedAt, local(2026, 1, 6, 8));
    });

    test('expired: the last moment was missed', () {
      final at = local(2026, 1, 5, 8);
      final decision = decideScan(
        task: daily().copyWith(schedule: OnceSchedule(at)),
        openOccurrences: const [],
        latest: occ(at, OccurrenceStatus.missed),
        now: local(2026, 1, 7),
        location: ams,
      );
      decision as IgnoreScanDecision;
      expect(decision.reason, IgnoredScanReason.expired);
      expect(decision.relatedAt, at);
    });

    test('expired: inactive task', () {
      final decision = decideScan(
        task: daily(active: false),
        openOccurrences: [occ(local(2026, 1, 5, 8))],
        latest: null,
        now: local(2026, 1, 5, 9),
        location: ams,
      );
      expect(
        (decision as IgnoreScanDecision).reason,
        IgnoredScanReason.expired,
      );
    });
  });
}
