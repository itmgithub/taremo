import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/domain/recurrence/cron_expression.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  late tz.Location ams;

  setUpAll(() {
    tzdata.initializeTimeZones();
    ams = tz.getLocation('Europe/Amsterdam');
  });

  tz.TZDateTime local(int y, int m, int d, [int h = 0, int min = 0]) =>
      tz.TZDateTime(ams, y, m, d, h, min);

  group('parse', () {
    test('accepts lists, ranges and steps', () {
      final e = CronExpression.parse('*/15 8-10 1,15 * 1-5');
      expect(e.minutes, [0, 15, 30, 45]);
      expect(e.hours, [8, 9, 10]);
      expect(e.daysOfMonth, {1, 15});
      expect(e.daysOfWeek, {1, 2, 3, 4, 5});
    });

    test('treats 7 as Sunday', () {
      expect(CronExpression.parse('0 9 * * 7').daysOfWeek, {0});
    });

    test('normalizes whitespace', () {
      expect(CronExpression.parse('  0   9 * *  * ').source, '0 9 * * *');
    });

    test('supports start/step', () {
      expect(CronExpression.parse('5/20 * * * *').minutes, [5, 25, 45]);
    });

    test('rejects bad input', () {
      for (final bad in [
        '',
        '* * * *',
        '* * * * * *',
        '60 * * * *',
        '* 24 * * *',
        '* * 0 * *',
        '* * * 13 *',
        '* * * * 8',
        'a * * * *',
        '5-1 * * * *',
        '*/0 * * * *',
        '0 0 30 2 *',
      ]) {
        expect(CronExpression.tryParse(bad), isNull, reason: bad);
      }
    });
  });

  group('nextAfter', () {
    test('finds the next minute of the same day', () {
      final e = CronExpression.parse('30 8 * * *');
      expect(e.nextAfter(local(2026, 1, 5, 8), ams), local(2026, 1, 5, 8, 30));
    });

    test('is strictly after the given instant', () {
      final e = CronExpression.parse('30 8 * * *');
      expect(
        e.nextAfter(local(2026, 1, 5, 8, 30), ams),
        local(2026, 1, 6, 8, 30),
      );
    });

    test('every 15 minutes', () {
      final e = CronExpression.parse('*/15 * * * *');
      expect(
        e.nextAfter(local(2026, 1, 5, 10, 1), ams),
        local(2026, 1, 5, 10, 15),
      );
    });

    test('weekdays only skips the weekend', () {
      final e = CronExpression.parse('0 9 * * 1-5');
      // Friday 9 January 2026, after 09:00 → Monday 12 January.
      expect(e.nextAfter(local(2026, 1, 9, 10), ams), local(2026, 1, 12, 9));
    });

    test('day 31 skips shorter months', () {
      final e = CronExpression.parse('0 9 31 * *');
      expect(e.nextAfter(local(2026, 1, 31, 10), ams), local(2026, 3, 31, 9));
    });

    test('29 February only in leap years', () {
      final e = CronExpression.parse('0 9 29 2 *');
      expect(e.nextAfter(local(2026, 1, 1), ams), local(2028, 2, 29, 9));
    });

    test('day-of-month OR day-of-week when both are restricted', () {
      final e = CronExpression.parse('0 9 1 * 1');
      // Thursday 1 Jan 2026 matches the day-of-month…
      expect(e.nextAfter(local(2025, 12, 31, 10), ams), local(2026, 1, 1, 9));
      // …and Monday 5 Jan matches the day-of-week.
      expect(e.nextAfter(local(2026, 1, 1, 10), ams), local(2026, 1, 5, 9));
    });

    test('daylight saving: a non-existent local time moves forward', () {
      // 29 March 2026: 02:00 → 03:00 in Amsterdam.
      final e = CronExpression.parse('30 2 * * *');
      final next = e.nextAfter(local(2026, 3, 28, 12), ams)!;
      expect(next.isAfter(local(2026, 3, 29, 1, 59)), isTrue);
      expect(next.isBefore(local(2026, 3, 29, 4)), isTrue);
      final after = e.nextAfter(next, ams)!;
      expect(after, local(2026, 3, 30, 2, 30));
    });

    test('daylight saving: a repeated local time fires once', () {
      // 25 October 2026: 03:00 → 02:00 in Amsterdam.
      final e = CronExpression.parse('30 2 * * *');
      final first = e.nextAfter(local(2026, 10, 24, 12), ams)!;
      final second = e.nextAfter(first, ams)!;
      expect(second.day, 26);
    });

    test('daily at 08:00 stays at 08:00 local across the DST change', () {
      final e = CronExpression.parse('0 8 * * *');
      // 28 March 08:00 CET → 29 March 08:00 CEST is only 23 hours.
      final before = e.nextAfter(local(2026, 3, 27, 12), ams)!;
      expect(before.hour, 8);
      final after = e.nextAfter(before, ams)!;
      expect(after.hour, 8);
      expect(
        after.toUtc().difference(before.toUtc()),
        const Duration(hours: 23),
      );
    });
  });
}
