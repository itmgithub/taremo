import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/cron_expression.dart';
import 'package:taremo/domain/recurrence/occurrence_planner.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Value semantics and invalid input of the recurrence types: equality is
/// used to detect changed schedules, and JSON comes from the database.
void main() {
  setUpAll(tzdata.initializeTimeZones);

  final start = DateTime.utc(2026);

  /// Two equal instances built separately, and one that differs.
  final cases = <String, (Object, Object, Object)>{
    'CronExpression': (
      CronExpression.parse('0 8 * * *'),
      CronExpression.parse('0 8 * * *'),
      CronExpression.parse('0 9 * * *'),
    ),
    'OnceSchedule': (
      OnceSchedule(start),
      OnceSchedule(DateTime.utc(2026)),
      OnceSchedule(DateTime.utc(2027)),
    ),
    'RecurringSchedule': (
      RecurringSchedule(
        preset: DailyPreset(const [ClockTime(8, 0)]),
        startsAt: start,
      ),
      RecurringSchedule(
        preset: DailyPreset(const [ClockTime(8, 0)]),
        startsAt: start,
      ),
      RecurringSchedule(
        preset: DailyPreset(const [ClockTime(8, 0)]),
        startsAt: start,
        endsAt: DateTime.utc(2027),
      ),
    ),
    'DailyPreset': (
      DailyPreset(const [ClockTime(8, 0), ClockTime(18, 0)]),
      DailyPreset(const [ClockTime(8, 0), ClockTime(18, 0)]),
      DailyPreset(const [ClockTime(8, 0)]),
    ),
    'IntervalPreset': (
      const IntervalPreset(everyMinutes: 30, fromHour: 8, toHour: 20),
      // Not const, so the instances are not identical.
      IntervalPreset(everyMinutes: 30, fromHour: 8, toHour: int.parse('20')),
      const IntervalPreset(everyMinutes: 15, fromHour: 8, toHour: 20),
    ),
    'WeeklyPreset': (
      WeeklyPreset(weekdays: const [1, 3], times: const [ClockTime(7, 0)]),
      WeeklyPreset(weekdays: const [1, 3], times: const [ClockTime(7, 0)]),
      WeeklyPreset(weekdays: const [1], times: const [ClockTime(7, 0)]),
    ),
    'MonthlyPreset': (
      MonthlyPreset(days: const [1, 15], times: const [ClockTime(9, 0)]),
      MonthlyPreset(days: const [1, 15], times: const [ClockTime(9, 0)]),
      MonthlyPreset(days: const [1, 15], times: const [ClockTime(10, 0)]),
    ),
    'AdvancedPreset': (
      AdvancedPreset(const ['0 9 * * 1-5']),
      AdvancedPreset(const ['0 9 * * 1-5']),
      AdvancedPreset(const ['0 9 * * *']),
    ),
  };

  group('equality and hashCode', () {
    for (final MapEntry(key: name, value: (a, b, other)) in cases.entries) {
      test(name, () {
        expect(identical(a, b), isFalse);
        expect(a, b);
        expect(a.hashCode, b.hashCode);
        expect(a, isNot(other));
        // Usable as set elements / map keys.
        expect({a, b, other}, hasLength(2));
      });
    }
  });

  test('toString shows the cron source and the error', () {
    expect(
      CronExpression.parse('*/15 8-20 * * *').toString(),
      '*/15 8-20 * * *',
    );
    try {
      CronExpression.parse('61 * * * *');
      fail('expected a CronFormatException');
    } on CronFormatException catch (e) {
      expect(e.toString(), contains('outOfRange'));
      expect(e.toString(), contains('61'));
    }
  });

  test('daily preset json round trip', () {
    final preset = DailyPreset(const [ClockTime(8, 0), ClockTime(18, 30)]);
    expect(preset.toJson(), {
      'kind': 'daily',
      'times': ['08:00', '18:30'],
    });
    expect(RecurrencePreset.fromJson(preset.toJson()), preset);
  });

  group('invalid json is rejected', () {
    test('unknown schedule type', () {
      expect(
        () => Schedule.fromJson(const {'type': 'yearly'}),
        throwsFormatException,
      );
    });

    test('recurring schedule without start', () {
      expect(
        () => Schedule.fromJson({
          'type': 'recurring',
          'preset': DailyPreset(const [ClockTime(8, 0)]).toJson(),
        }),
        throwsFormatException,
      );
    });

    test('unknown preset kind', () {
      expect(
        () => RecurrencePreset.fromJson(const {'kind': 'yearly'}),
        throwsFormatException,
      );
    });

    test('preset without its list', () {
      expect(
        () => RecurrencePreset.fromJson(const {'kind': 'daily'}),
        throwsFormatException,
      );
      expect(
        () => RecurrencePreset.fromJson(const {
          'kind': 'weekly',
          'times': ['08:00'],
        }),
        throwsFormatException,
      );
    });
  });

  test('planSync refuses a task that was never saved', () {
    final task = Task(
      id: null,
      name: 'Plants',
      completion: QrCodeCompletion(CodePhrase.tryParse('plants')!),
      schedule: OnceSchedule(start),
    );
    expect(
      () => planSync(
        task: task,
        openOccurrences: const [],
        now: start,
        location: tz.getLocation('Europe/Amsterdam'),
      ),
      throwsArgumentError,
    );
  });
}
