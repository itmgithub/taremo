import 'package:meta/meta.dart';
import 'package:taremo/domain/recurrence/cron_expression.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:timezone/timezone.dart' as tz;

/// The interval options offered by [IntervalPreset], in minutes.
///
/// Only values that divide an hour or a day evenly are offered, so they map
/// to a single cron expression.
const List<int> intervalChoicesInMinutes = [
  5, 10, 15, 20, 30, 60, 120, 180, 240, 360, //
];

/// When a task is due.
///
/// A schedule is either a single moment ([OnceSchedule]) or a repeating one
/// built from a [RecurrencePreset] ([RecurringSchedule]). All instants are
/// stored in UTC; recurrence is evaluated in the device's local time zone.
@immutable
sealed class Schedule {
  const Schedule();

  /// Restores a schedule from [toJson] output.
  factory Schedule.fromJson(Map<String, Object?> json) {
    return switch (json) {
      {'type': 'once', 'at': final String at} => OnceSchedule(
        DateTime.parse(at).toUtc(),
      ),
      {
        'type': 'recurring',
        'preset': final Map<Object?, Object?> preset,
        'startsAt': final String startsAt,
      } =>
        RecurringSchedule(
          preset: RecurrencePreset.fromJson(preset.cast<String, Object?>()),
          startsAt: DateTime.parse(startsAt).toUtc(),
          endsAt: switch (json['endsAt']) {
            final String endsAt => DateTime.parse(endsAt).toUtc(),
            _ => null,
          },
        ),
      _ => throw FormatException('Invalid schedule: ${json['type']}'),
    };
  }

  /// The first due instant strictly after [after], or `null` if there is none.
  DateTime? nextAfter(DateTime after, tz.Location location);

  /// All due instants in the half-open interval (`from`, `to`], oldest first,
  /// at most [limit] of them (the most recent ones are kept).
  List<DateTime> occurrencesBetween(
    DateTime from,
    DateTime to,
    tz.Location location, {
    int limit = 1000,
  }) {
    final result = <DateTime>[];
    var cursor = from;
    while (true) {
      final next = nextAfter(cursor, location);
      if (next == null || next.isAfter(to)) break;
      result.add(next);
      if (result.length > limit) result.removeAt(0);
      cursor = next;
    }
    return result;
  }

  Map<String, Object?> toJson();
}

/// A task that is due once, at [at].
final class OnceSchedule extends Schedule {
  OnceSchedule(DateTime at) : at = at.toUtc();

  final DateTime at;

  @override
  DateTime? nextAfter(DateTime after, tz.Location location) =>
      at.isAfter(after) ? at : null;

  @override
  Map<String, Object?> toJson() => {'type': 'once', 'at': at.toIso8601String()};

  @override
  bool operator ==(Object other) => other is OnceSchedule && other.at == at;

  @override
  int get hashCode => at.hashCode;
}

/// A repeating task, active from [startsAt] until (optionally) [endsAt].
final class RecurringSchedule extends Schedule {
  RecurringSchedule({
    required this.preset,
    required DateTime startsAt,
    DateTime? endsAt,
  }) : startsAt = startsAt.toUtc(),
       endsAt = endsAt?.toUtc(),
       expressions = preset.toCron();

  final RecurrencePreset preset;
  final DateTime startsAt;
  final DateTime? endsAt;

  /// The cron expressions [preset] translates to.
  final List<CronExpression> expressions;

  @override
  DateTime? nextAfter(DateTime after, tz.Location location) {
    // Nothing is due before the start.
    final from = after.isBefore(startsAt)
        ? startsAt.subtract(const Duration(microseconds: 1))
        : after;
    DateTime? best;
    for (final expression in expressions) {
      final candidate = expression.nextAfter(from, location)?.toUtc();
      if (candidate != null && (best == null || candidate.isBefore(best))) {
        best = candidate;
      }
    }
    if (best == null) return null;
    final end = endsAt;
    if (end != null && best.isAfter(end)) return null;
    return best;
  }

  @override
  Map<String, Object?> toJson() => {
    'type': 'recurring',
    'preset': preset.toJson(),
    'startsAt': startsAt.toIso8601String(),
    'endsAt': endsAt?.toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is RecurringSchedule &&
      other.preset == preset &&
      other.startsAt == startsAt &&
      other.endsAt == endsAt;

  @override
  int get hashCode => Object.hash(preset, startsAt, endsAt);
}

/// A user-friendly description of a recurrence that translates to cron.
///
/// The preset itself is stored, so the editor can show a task the way it was
/// created; the cron expressions are derived from it.
@immutable
sealed class RecurrencePreset {
  const RecurrencePreset();

  factory RecurrencePreset.fromJson(Map<String, Object?> json) {
    List<T> list<T>(String key) => switch (json[key]) {
      final List<Object?> values => values.cast<T>().toList(),
      _ => throw FormatException('Preset without "$key": ${json['kind']}'),
    };
    List<ClockTime> times() => [
      for (final t in list<String>('times')) ClockTime.parse(t),
    ];
    return switch (json) {
      {'kind': 'daily'} => DailyPreset(times()),
      {
        'kind': 'interval',
        'everyMinutes': final int everyMinutes,
        'fromHour': final int fromHour,
        'toHour': final int toHour,
      } =>
        IntervalPreset(
          everyMinutes: everyMinutes,
          fromHour: fromHour,
          toHour: toHour,
        ),
      {'kind': 'weekly'} => WeeklyPreset(
        weekdays: list<int>('weekdays'),
        times: times(),
      ),
      {'kind': 'monthly'} => MonthlyPreset(
        days: list<int>('days'),
        times: times(),
      ),
      {'kind': 'advanced'} => AdvancedPreset(list<String>('expressions')),
      _ => throw FormatException('Invalid preset: ${json['kind']}'),
    };
  }

  /// The cron expressions this preset stands for.
  ///
  /// Throws [CronFormatException] if the preset is invalid; check [isValid]
  /// first in the UI.
  List<CronExpression> toCron();

  /// Whether this preset produces at least one valid cron expression.
  bool get isValid {
    try {
      return toCron().isNotEmpty;
    } on CronFormatException {
      return false;
    }
  }

  Map<String, Object?> toJson();
}

/// Every day at one or more [times].
final class DailyPreset extends RecurrencePreset {
  DailyPreset(List<ClockTime> times)
    : times = List.unmodifiable(times.toSet().toList()..sort());

  final List<ClockTime> times;

  @override
  List<CronExpression> toCron() => _cronPerTime(times, '*', '*');

  @override
  Map<String, Object?> toJson() => {
    'kind': 'daily',
    'times': [for (final t in times) t.toString()],
  };

  @override
  bool operator ==(Object other) =>
      other is DailyPreset && _listEquals(other.times, times);

  @override
  int get hashCode => Object.hashAll(times);
}

/// Every [everyMinutes] minutes from [fromHour]:00 up to and including the
/// hour [toHour] (e.g. every 60 minutes from 8 to 20 → 08:00 … 20:00).
final class IntervalPreset extends RecurrencePreset {
  const IntervalPreset({
    required this.everyMinutes,
    required this.fromHour,
    required this.toHour,
  });

  final int everyMinutes;
  final int fromHour;
  final int toHour;

  @override
  List<CronExpression> toCron() {
    if (!intervalChoicesInMinutes.contains(everyMinutes)) {
      throw CronFormatException(CronParseError.outOfRange, '$everyMinutes');
    }
    final hours = '$fromHour-$toHour';
    final source = everyMinutes < 60
        ? '*/$everyMinutes $hours * * *'
        : '0 $hours/${everyMinutes ~/ 60} * * *';
    return [CronExpression.parse(source)];
  }

  @override
  Map<String, Object?> toJson() => {
    'kind': 'interval',
    'everyMinutes': everyMinutes,
    'fromHour': fromHour,
    'toHour': toHour,
  };

  @override
  bool operator ==(Object other) =>
      other is IntervalPreset &&
      other.everyMinutes == everyMinutes &&
      other.fromHour == fromHour &&
      other.toHour == toHour;

  @override
  int get hashCode => Object.hash(everyMinutes, fromHour, toHour);
}

/// On the given [weekdays] (ISO: 1 = Monday … 7 = Sunday) at [times].
final class WeeklyPreset extends RecurrencePreset {
  WeeklyPreset({required List<int> weekdays, required List<ClockTime> times})
    : weekdays = List.unmodifiable(weekdays.toSet().toList()..sort()),
      times = List.unmodifiable(times.toSet().toList()..sort());

  final List<int> weekdays;
  final List<ClockTime> times;

  @override
  List<CronExpression> toCron() {
    if (weekdays.isEmpty) {
      throw const CronFormatException(CronParseError.outOfRange, 'weekdays');
    }
    // Cron uses 0 = Sunday; ISO 7 maps to 0.
    final dow = weekdays.map((d) => d % 7).join(',');
    return _cronPerTime(times, '*', dow);
  }

  @override
  Map<String, Object?> toJson() => {
    'kind': 'weekly',
    'weekdays': weekdays,
    'times': [for (final t in times) t.toString()],
  };

  @override
  bool operator ==(Object other) =>
      other is WeeklyPreset &&
      _listEquals(other.weekdays, weekdays) &&
      _listEquals(other.times, times);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(weekdays), Object.hashAll(times));
}

/// On the given [days] of the month (1–31) at [times]. Days that do not
/// exist in a month are skipped, as in crontab.
final class MonthlyPreset extends RecurrencePreset {
  MonthlyPreset({required List<int> days, required List<ClockTime> times})
    : days = List.unmodifiable(days.toSet().toList()..sort()),
      times = List.unmodifiable(times.toSet().toList()..sort());

  final List<int> days;
  final List<ClockTime> times;

  @override
  List<CronExpression> toCron() {
    if (days.isEmpty) {
      throw const CronFormatException(CronParseError.outOfRange, 'days');
    }
    return _cronPerTime(times, days.join(','), '*');
  }

  @override
  Map<String, Object?> toJson() => {
    'kind': 'monthly',
    'days': days,
    'times': [for (final t in times) t.toString()],
  };

  @override
  bool operator ==(Object other) =>
      other is MonthlyPreset &&
      _listEquals(other.days, days) &&
      _listEquals(other.times, times);

  @override
  int get hashCode => Object.hash(Object.hashAll(days), Object.hashAll(times));
}

/// Raw cron expressions, for users who know crontab.
final class AdvancedPreset extends RecurrencePreset {
  AdvancedPreset(List<String> expressions)
    : expressions = List.unmodifiable(expressions);

  final List<String> expressions;

  @override
  List<CronExpression> toCron() => [
    for (final e in expressions) CronExpression.parse(e),
  ];

  @override
  Map<String, Object?> toJson() => {
    'kind': 'advanced',
    'expressions': expressions,
  };

  @override
  bool operator ==(Object other) =>
      other is AdvancedPreset && _listEquals(other.expressions, expressions);

  @override
  int get hashCode => Object.hashAll(expressions);
}

/// One expression per distinct time: `0,30 8,12 * * *` would also match
/// 08:30 and 12:00, so times are never combined.
List<CronExpression> _cronPerTime(
  List<ClockTime> times,
  String dayOfMonth,
  String dayOfWeek,
) {
  if (times.isEmpty) {
    throw const CronFormatException(CronParseError.outOfRange, 'times');
  }
  return [
    for (final t in times)
      CronExpression.parse('${t.minute} ${t.hour} $dayOfMonth * $dayOfWeek'),
  ];
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
