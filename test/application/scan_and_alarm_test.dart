import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/application/use_cases/save_task.dart';
import 'package:taremo/domain/completion/completion_attempt.dart';
import 'package:taremo/domain/completion/completion_outcome.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/scan_event.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:taremo/services/notifications/alarm_planning_policy.dart';
import 'package:taremo/services/notifications/alarm_request.dart';
import 'package:taremo/services/notifications/alarm_texts.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../support/fake_clock.dart';
import '../support/test_app.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late tz.Location ams;
  late TestApp app;

  setUpAll(() {
    tzdata.initializeTimeZones();
    ams = tz.getLocation('Europe/Amsterdam');
  });

  DateTime local(int y, int m, int d, [int h = 0, int min = 0]) =>
      tz.TZDateTime(ams, y, m, d, h, min).toUtc();

  setUp(() => app = TestApp(FakeClock(local(2026, 1, 5, 7)), ams));
  tearDown(() => app.dispose());

  Task dailyTask({
    String code = 'plants',
    int? points = 3,
    int? window = 30,
    bool repeat = true,
    List<ClockTime> times = const [ClockTime(8, 0)],
  }) => Task(
    id: null,
    name: 'Plants',
    completion: QrCodeCompletion(CodePhrase.tryParse(code)!),
    schedule: RecurringSchedule(
      preset: DailyPreset(times),
      startsAt: local(2026, 1, 1),
    ),
    points: points,
    pointsWindowMinutes: window,
    repeatAlarm: repeat,
  );

  test('saving a task schedules the alarm and its repeats', () async {
    expect(await app.saveTask(dailyTask()), isEmpty);
    final times = app.notifications.scheduled.values.map((r) => r.at).toList()
      ..sort();
    // 7 days × (alarm + 3 repeats).
    expect(times, hasLength(28));
    expect(times.take(4), [
      local(2026, 1, 5, 8),
      local(2026, 1, 5, 8, 5),
      local(2026, 1, 5, 8, 10),
      local(2026, 1, 5, 8, 15),
    ]);
  });

  test('repeats follow the task: interval and number of times', () async {
    final task = dailyTask(window: null)
        .copyWith(repeatIntervalMinutes: 2, repeatCount: 5);
    expect(await app.saveTask(task), isEmpty);
    final times = app.notifications.scheduled.values.map((r) => r.at).toList()
      ..sort();
    expect(times.take(6), [
      local(2026, 1, 5, 8),
      for (var i = 1; i <= 5; i++) local(2026, 1, 5, 8, 2 * i),
    ]);
  });

  test('changing the interval moves the repeats already scheduled', () async {
    await app.saveTask(dailyTask(window: null));
    final saved = (await app.tasks.getAll()).single;
    await app.saveTask(saved.copyWith(repeatIntervalMinutes: 2));
    final times = app.notifications.scheduled.values.map((r) => r.at).toList()
      ..sort();
    // 7 days × (alarm + 3 repeats), none left at the old times.
    expect(times, hasLength(28));
    expect(times.take(4), [
      local(2026, 1, 5, 8),
      local(2026, 1, 5, 8, 2),
      local(2026, 1, 5, 8, 4),
      local(2026, 1, 5, 8, 6),
    ]);
  });

  group('alarm payload', () {
    final scheduledAt = DateTime.utc(2026, 1, 5, 7);
    final firesAt = DateTime.utc(2026, 1, 5, 7, 10);

    test('round trip', () {
      final payload = AlarmPayload(
        taskId: 4,
        scheduledAt: scheduledAt,
        repeatIndex: 2,
        firesAt: firesAt,
      );
      final parsed = AlarmPayload.tryParse(payload.encode())!;
      expect(parsed.taskId, 4);
      expect(parsed.scheduledAt, scheduledAt);
      expect(parsed.repeatIndex, 2);
      expect(parsed.firesAt, firesAt);
    });

    test('another firing time gives another id', () {
      AlarmPayload at(DateTime t) => AlarmPayload(
        taskId: 4,
        scheduledAt: scheduledAt,
        repeatIndex: 1,
        firesAt: t,
      );
      expect(
        alarmId(at(firesAt)),
        isNot(alarmId(at(firesAt.add(const Duration(minutes: 1))))),
      );
    });

    test('unknown formats give null', () {
      for (final raw in [
        null,
        '',
        '4|1|0',
        '4|x|0|1',
        '4|1|0|x',
        '1|2',
        '1|2|3|4|5',
      ]) {
        expect(AlarmPayload.tryParse(raw), isNull, reason: raw);
      }
    });
  });

  test('no repeats once the moment counts as missed', () async {
    // The next moment comes before the task is too late: of the repeats every
    // 10 minutes only the one at 8:10 is still useful for the 8:00 moment.
    final task = dailyTask(window: null).copyWith(
      schedule: RecurringSchedule(
        preset: DailyPreset(const [ClockTime(8, 0), ClockTime(8, 15)]),
        startsAt: local(2026, 1, 1),
        endsAt: local(2026, 1, 5, 8, 20),
      ),
      repeatIntervalMinutes: 10,
      repeatCount: 5,
    );
    expect(await app.saveTask(task), isEmpty);
    final times = app.notifications.scheduled.values.map((r) => r.at).toList()
      ..sort();
    expect(times.take(3).map((t) => t.millisecondsSinceEpoch), [
      local(2026, 1, 5, 8).millisecondsSinceEpoch,
      local(2026, 1, 5, 8, 10).millisecondsSinceEpoch,
      local(2026, 1, 5, 8, 15).millisecondsSinceEpoch, // the next moment
    ]);
  });

  test('resync is idempotent', () async {
    await app.saveTask(dailyTask());
    final calls = app.notifications.scheduleCalls;
    await app.alarms.resync();
    expect(app.notifications.scheduleCalls, calls);
    expect(app.notifications.cancelCalls, 0);
  });

  test('iOS policy never exceeds 64 notifications', () async {
    app = TestApp(app.clock, ams, policy: const IosAlarmPlanningPolicy());
    await app.saveTask(
      dailyTask(
        times: const [ClockTime(8, 0), ClockTime(12, 0), ClockTime(18, 0)],
      ),
    );
    expect(app.notifications.scheduled, hasLength(64));
  });

  group('iOS limit of 64', () {
    const texts = AlarmTexts(
      defaultBody: 'Time for your task',
      repeatPrefix: 'Reminder: ',
      completeAction: 'Scan',
    );

    Task task(String code, RecurrencePreset preset) => Task(
      id: null,
      name: code,
      completion: QrCodeCompletion(CodePhrase.tryParse(code)!),
      schedule: RecurringSchedule(preset: preset, startsAt: local(2026, 1, 1)),
    );

    setUp(() async {
      await app.dispose();
      app = TestApp(
        FakeClock(local(2026, 1, 5, 7)),
        ams,
        policy: const IosAlarmPlanningPolicy(),
      );
    });

    test('a busy task does not crowd out the others', () async {
      // Every 5 minutes: 64 alarms reach only until about 12:20.
      await app.saveTask(
        task(
          'busy',
          const IntervalPreset(everyMinutes: 5, fromHour: 0, toHour: 23),
        ),
      );
      await app.saveTask(
        task(
          'hourly',
          DailyPreset(const [
            ClockTime(8, 0),
            ClockTime(9, 0),
            ClockTime(10, 0),
          ]),
        ),
      );
      final hourly = (await app.tasks.getAll()).firstWhere(
        (t) => t.name == 'hourly',
      );

      final hourlyAlarms = [
        for (final r in app.notifications.scheduled.values)
          if (AlarmPayload.tryParse(r.payload)?.taskId == hourly.id) r.at,
      ]..sort();
      expect(hourlyAlarms, [
        local(2026, 1, 5, 8),
        local(2026, 1, 5, 9),
        local(2026, 1, 5, 10),
      ]);
      expect(app.notifications.scheduled, hasLength(64));
    });

    test('limitedUntil: when the limit cuts the alarms short', () async {
      await app.saveTask(dailyTask(repeat: false));
      // One alarm a day fits the 7-day window.
      expect(await app.alarms.limitedUntil(texts), isNull);

      await app.saveTask(
        task(
          'busy',
          const IntervalPreset(everyMinutes: 5, fromHour: 0, toHour: 23),
        ),
      );
      final until = await app.alarms.limitedUntil(texts);
      expect(until, isNotNull);
      // 64 alarms: the 08:00 task and 63 busy ones, 07:05 to 12:15.
      expect(until, local(2026, 1, 5, 12, 15));
      final latest = app.notifications.scheduled.values
          .map((r) => r.at)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      expect(until, latest);
    });
  });

  test('scan on time: completes, awards points, cancels repeats', () async {
    await app.saveTask(dailyTask());
    app.clock.advance(const Duration(hours: 1, minutes: 7)); // 08:07
    await app.sync.run();

    final outcome = await app.completeScan('plants');
    expect(outcome, isA<Completed>());
    expect((outcome as Completed).pointsAwarded, 3);
    expect(await app.points.watchTotal().first, 3);

    final todaysRepeats = app.notifications.scheduled.values.where(
      (r) => r.at.isBefore(local(2026, 1, 5, 9)),
    );
    expect(todaysRepeats, isEmpty);
  });

  test('scan after the time limit: completes without points', () async {
    await app.saveTask(dailyTask());
    app.clock.advance(const Duration(hours: 1, minutes: 45)); // 08:45
    final outcome = await app.completeScan('plants') as Completed;
    expect(outcome.pointsAwarded, 0);
    expect(outcome.pointsPossible, 3);
    expect(await app.points.watchTotal().first, 0);
  });

  test('scan too early: logged and ignored', () async {
    await app.saveTask(dailyTask());
    final outcome = await app.completeScan('plants');
    expect(outcome, isA<ScanIgnored>());
    expect((outcome as ScanIgnored).reason, IgnoredScanReason.tooEarly);
    expect(outcome.relatedAt, local(2026, 1, 5, 8));
    final events = await app.scanEvents.watchAll().first;
    expect(events.single.reason, IgnoredScanReason.tooEarly);
    expect(await app.points.watchTotal().first, 0);
  });

  test('scan of an expired one-time task: logged and ignored', () async {
    final task = dailyTask().copyWith(
      schedule: OnceSchedule(local(2026, 1, 5, 8)),
    );
    await app.saveTask(task);
    app.clock.advance(const Duration(days: 2));
    final outcome = await app.completeScan('plants') as ScanIgnored;
    expect(outcome.reason, IgnoredScanReason.expired);
    final history = await app.occurrences.watchHistory().first;
    expect(history.single.status, OccurrenceStatus.missed);
  });

  test('second scan of the same moment is "too early" for the next', () async {
    await app.saveTask(dailyTask());
    app.clock.advance(const Duration(hours: 1, minutes: 5));
    await app.completeScan('plants');
    final second = await app.completeScan('plants') as ScanIgnored;
    expect(second.reason, IgnoredScanReason.tooEarly);
    expect(await app.points.watchTotal().first, 3);
  });

  test(
    'a code with accents matches however the QR code encodes them',
    () async {
      await app.saveTask(dailyTask(code: 'caf\u00e9')); // é as one character
      app.clock.advance(const Duration(hours: 1, minutes: 7));
      await app.sync.run();

      // e + combining accent, as some QR generators write it.
      expect(await app.completeScan('cafe\u0301'), isA<Completed>());
    },
  );

  test('unknown code and wrong task', () async {
    await app.saveTask(dailyTask());
    await app.saveTask(dailyTask(code: 'dishes'));
    expect(await app.completeScan('nonsense'), isA<UnknownCode>());
    final plants = (await app.tasks.getAll()).firstWhere(
      (t) => t.completion.scanKey == 'qrCode:plants',
    );
    expect(
      await app.completeScan('dishes', expectedTaskId: plants.id),
      isA<WrongTask>(),
    );
  });

  test('specification example: 3 + 2 + 4 = 9 points', () async {
    for (final (code, points) in [('a', 3), ('b', 2), ('c', 4)]) {
      await app.saveTask(dailyTask(code: code, points: points));
    }
    app.clock.advance(const Duration(hours: 1, minutes: 1));
    for (final code in ['a', 'b', 'c']) {
      await app.completeScan(code);
    }
    expect(await app.points.watchTotal().first, 9);
  });

  test('validation', () async {
    await app.saveTask(dailyTask());
    expect(await app.saveTask(dailyTask()), contains(SaveTaskError.codeTaken));
    expect(
      await app.saveTask(
        dailyTask(code: 'x')
            .copyWith(schedule: OnceSchedule(local(2026, 1, 1))),
      ),
      contains(SaveTaskError.onceInPast),
    );
    expect(
      await app.saveTask(dailyTask(code: 'y', points: 0)),
      contains(SaveTaskError.invalidPoints),
    );
  });

  group('too late', () {
    Task once({int? lateAfter = 60, bool repeat = false}) =>
        dailyTask(window: null, repeat: repeat).copyWith(
          schedule: OnceSchedule(local(2026, 1, 5, 8)),
          lateAfterMinutes: () => lateAfter,
        );

    test('after the chosen time the task cannot be completed', () async {
      await app.saveTask(once());
      app.clock.advance(const Duration(hours: 2)); // 09:00
      final outcome = await app.completeScan('plants') as ScanIgnored;
      expect(outcome.reason, IgnoredScanReason.expired);
      expect(await app.points.watchTotal().first, 0);
    });

    test('just before it the task can still be completed', () async {
      await app.saveTask(once());
      app.clock.advance(const Duration(hours: 1, minutes: 59));
      expect(await app.completeScan('plants'), isA<Completed>());
    });

    test(
      'never: also after months, with the app closed all that time',
      () async {
        await app.saveTask(once(lateAfter: null));
        app.clock.advance(const Duration(days: 90));
        expect(await app.completeScan('plants'), isA<Completed>());
      },
    );

    test('never: but not before the task starts', () async {
      await app.saveTask(once(lateAfter: null));
      final outcome = await app.completeScan('plants') as ScanIgnored;
      expect(outcome.reason, IgnoredScanReason.tooEarly);
    });

    test('may not be before the last reminder (3 × 5 minutes)', () async {
      expect(await app.saveTask(once(lateAfter: 14, repeat: true)), [
        SaveTaskError.lateBeforeLastReminder,
      ]);
      expect(await app.saveTask(once(lateAfter: 15, repeat: true)), isEmpty);
    });

    test('without reminders any time is allowed', () async {
      expect(await app.saveTask(once(lateAfter: 5)), isEmpty);
    });
  });

  group('task code', () {
    Task checked(String name, {String code = '2468'}) => dailyTask().copyWith(
      name: name,
      completion: TaskCodeCompletion(CodePhrase.tryParse(code)!),
    );

    Future<int> idOf(String name) async =>
        (await app.tasks.getAll()).firstWhere((t) => t.name == name).id!;

    test('the right code completes the task and awards points', () async {
      await app.saveTask(checked('Homework'));
      app.clock.advance(const Duration(hours: 1, minutes: 5));
      final outcome = await app.completeTask(
        TypedTaskCode(' 2468 ', taskId: await idOf('Homework')),
      );
      expect((outcome as Completed).pointsAwarded, 3);
    });

    test('a wrong code changes nothing', () async {
      await app.saveTask(checked('Homework'));
      app.clock.advance(const Duration(hours: 1, minutes: 5));
      await app.sync.run();
      final outcome = await app.completeTask(
        TypedTaskCode('1357', taskId: await idOf('Homework')),
      );
      expect(outcome, isA<WrongTaskCode>());
      expect(await app.occurrences.watchOpen().first, hasLength(1));
      expect(await app.scanEvents.watchAll().first, isEmpty);
    });

    test('too early: logged, not completed', () async {
      await app.saveTask(checked('Homework'));
      final outcome = await app.completeTask(
        TypedTaskCode('2468', taskId: await idOf('Homework')),
      );
      expect((outcome as ScanIgnored).reason, IgnoredScanReason.tooEarly);
      expect(await app.scanEvents.watchAll().first, hasLength(1));
    });

    test('tasks may share a code; only the opened one is done', () async {
      expect(await app.saveTask(checked('Homework')), isEmpty);
      expect(await app.saveTask(checked('Tidy up')), isEmpty);
      app.clock.advance(const Duration(hours: 1, minutes: 5));
      await app.completeTask(
        TypedTaskCode('2468', taskId: await idOf('Tidy up')),
      );
      final open = await app.occurrences.watchOpen().first;
      expect(open.single.taskName, 'Homework');
    });

    test('a QR code with the same text does not complete the task', () async {
      await app.saveTask(checked('Homework'));
      app.clock.advance(const Duration(hours: 1, minutes: 5));
      expect(await app.completeScan('2468'), isA<UnknownCode>());
    });

    test('the text of a QR code is not a task code', () async {
      await app.saveTask(dailyTask());
      app.clock.advance(const Duration(hours: 1, minutes: 5));
      expect(
        await app.completeTask(
          TypedTaskCode('plants', taskId: await idOf('Plants')),
        ),
        isA<WrongTaskCode>(),
      );
    });

    test('a deleted task', () async {
      expect(
        await app.completeTask(const TypedTaskCode('2468', taskId: 99)),
        isA<UnknownCode>(),
      );
    });
  });

  test('deleting a task cancels its alarms', () async {
    await app.saveTask(dailyTask());
    final id = (await app.tasks.getAll()).single.id!;
    await app.tasks.delete(id);
    await app.alarms.resync();
    expect(app.notifications.scheduled, isEmpty);
  });
}
