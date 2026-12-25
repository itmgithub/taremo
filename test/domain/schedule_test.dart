import 'package:flutter_test/flutter_test.dart';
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

  test('daily preset with several times keeps them separate', () {
    final preset = DailyPreset(const [ClockTime(8, 0), ClockTime(12, 30)]);
    expect(preset.toCron().map((e) => e.source), ['0 8 * * *', '30 12 * * *']);
    final schedule = RecurringSchedule(
      preset: preset,
      startsAt: local(2026, 1, 1),
    );
    expect(
      schedule.occurrencesBetween(local(2026, 1, 5), local(2026, 1, 6), ams),
      [local(2026, 1, 5, 8), local(2026, 1, 5, 12, 30)],
    );
  });

  test('interval preset', () {
    expect(
      const IntervalPreset(
        everyMinutes: 30,
        fromHour: 8,
        toHour: 9,
      ).toCron().single.source,
      '*/30 8-9 * * *',
    );
    expect(
      const IntervalPreset(
        everyMinutes: 120,
        fromHour: 8,
        toHour: 20,
      ).toCron().single.source,
      '0 8-20/2 * * *',
    );
    expect(
      const IntervalPreset(everyMinutes: 7, fromHour: 8, toHour: 9).isValid,
      isFalse,
    );
  });

  test('weekly preset maps ISO Sunday to cron 0', () {
    final preset = WeeklyPreset(
      weekdays: const [7, 1],
      times: const [ClockTime(9, 0)],
    );
    expect(preset.toCron().single.source, '0 9 * * 1,0');
  });

  test('monthly preset', () {
    final preset = MonthlyPreset(
      days: const [15, 1],
      times: const [ClockTime(9, 0)],
    );
    expect(preset.toCron().single.source, '0 9 1,15 * *');
  });

  test('presets without times or days are invalid', () {
    expect(DailyPreset(const []).isValid, isFalse);
    expect(
      WeeklyPreset(weekdays: const [], times: const [ClockTime(9, 0)]).isValid,
      isFalse,
    );
    expect(AdvancedPreset(const ['nonsense']).isValid, isFalse);
  });

  test('recurring schedule respects start and end', () {
    final schedule = RecurringSchedule(
      preset: DailyPreset(const [ClockTime(8, 0)]),
      startsAt: local(2026, 1, 10),
      endsAt: local(2026, 1, 11, 23, 59),
    );
    expect(schedule.nextAfter(local(2026, 1, 1), ams), local(2026, 1, 10, 8));
    expect(schedule.nextAfter(local(2026, 1, 11, 8), ams), isNull);
  });

  test('once schedule', () {
    final schedule = OnceSchedule(local(2026, 2, 1, 10));
    expect(schedule.nextAfter(local(2026, 1, 1), ams), local(2026, 2, 1, 10));
    expect(schedule.nextAfter(local(2026, 2, 1, 10), ams), isNull);
  });

  test('json round trip', () {
    final schedules = <Schedule>[
      OnceSchedule(local(2026, 2, 1, 10)),
      RecurringSchedule(
        preset: WeeklyPreset(
          weekdays: const [1, 3],
          times: const [ClockTime(7, 15)],
        ),
        startsAt: local(2026, 1, 1),
        endsAt: local(2026, 12, 31),
      ),
      RecurringSchedule(
        preset: const IntervalPreset(everyMinutes: 60, fromHour: 8, toHour: 20),
        startsAt: local(2026, 1, 1),
      ),
      RecurringSchedule(
        preset: MonthlyPreset(days: const [1], times: const [ClockTime(9, 0)]),
        startsAt: local(2026, 1, 1),
      ),
      RecurringSchedule(
        preset: AdvancedPreset(const ['0 9 * * 1-5']),
        startsAt: local(2026, 1, 1),
      ),
    ];
    for (final s in schedules) {
      expect(Schedule.fromJson(s.toJson()), s);
    }
  });

  test('occurrencesBetween keeps the most recent when limited', () {
    final schedule = RecurringSchedule(
      preset: const IntervalPreset(everyMinutes: 5, fromHour: 0, toHour: 23),
      startsAt: local(2026, 1, 1),
    );
    final result = schedule.occurrencesBetween(
      local(2026, 1, 1),
      local(2026, 1, 2),
      ams,
      limit: 3,
    );
    expect(result.last, local(2026, 1, 2));
    expect(result, hasLength(3));
  });
}
