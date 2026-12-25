import 'package:meta/meta.dart';
import 'package:timezone/timezone.dart' as tz;

/// Why a cron expression could not be parsed.
enum CronParseError {
  /// The expression does not have exactly five fields.
  wrongFieldCount,

  /// A field contains something that is not a number, `*`, `,`, `-` or `/`.
  invalidSyntax,

  /// A value is outside the allowed range of its field.
  outOfRange,

  /// The expression can never match (e.g. 30 February).
  neverMatches,
}

/// Thrown by [CronExpression.parse] for an invalid expression.
final class CronFormatException implements Exception {
  const CronFormatException(this.error, this.source);

  final CronParseError error;
  final String source;

  @override
  String toString() => 'CronFormatException($error): "$source"';
}

/// A standard five-field cron expression:
/// `minute hour day-of-month month day-of-week`.
///
/// Supports `*`, lists (`1,15`), ranges (`1-5`) and steps (`*/15`, `8-20/2`).
/// Day-of-week 0 and 7 are both Sunday. As in Vixie cron, when both
/// day-of-month and day-of-week are restricted, a day matches if *either*
/// matches.
///
/// Times are evaluated in a [tz.Location]. A local time that does not exist
/// because of a daylight saving time change (e.g. 02:30 when the clock jumps
/// from 02:00 to 03:00) is moved to the first valid instant after it; a local
/// time that occurs twice fires once.
@immutable
final class CronExpression {
  const CronExpression._({
    required this.source,
    required this.minutes,
    required this.hours,
    required this.daysOfMonth,
    required this.months,
    required this.daysOfWeek,
    required this.dayOfMonthRestricted,
    required this.dayOfWeekRestricted,
  });

  /// Parses [source] or throws a [CronFormatException].
  factory CronExpression.parse(String source) {
    final normalized = source.trim().split(RegExp(r'\s+')).join(' ');
    final fields = normalized.split(' ');
    if (fields.length != 5 || normalized.isEmpty) {
      throw CronFormatException(CronParseError.wrongFieldCount, source);
    }
    final minutes = _parseField(fields[0], 0, 59, source);
    final hours = _parseField(fields[1], 0, 23, source);
    final dom = _parseField(fields[2], 1, 31, source);
    final months = _parseField(fields[3], 1, 12, source);
    final dowRaw = _parseField(fields[4], 0, 7, source);
    final dow = dowRaw.map((d) => d % 7).toSet();

    final expression = CronExpression._(
      source: normalized,
      minutes: _sorted(minutes),
      hours: _sorted(hours),
      daysOfMonth: dom,
      months: months,
      daysOfWeek: dow,
      dayOfMonthRestricted: !fields[2].startsWith('*'),
      dayOfWeekRestricted: !fields[4].startsWith('*'),
    );
    if (!expression._canEverMatch()) {
      throw CronFormatException(CronParseError.neverMatches, source);
    }
    return expression;
  }

  /// Parses [source], returning `null` if it is invalid.
  static CronExpression? tryParse(String source) {
    try {
      return CronExpression.parse(source);
    } on CronFormatException {
      return null;
    }
  }

  /// The normalized expression text (single spaces).
  final String source;
  final List<int> minutes;
  final List<int> hours;
  final Set<int> daysOfMonth;
  final Set<int> months;

  /// 0 = Sunday … 6 = Saturday.
  final Set<int> daysOfWeek;
  final bool dayOfMonthRestricted;
  final bool dayOfWeekRestricted;

  /// The first matching instant strictly after [after], in [location].
  ///
  /// Returns `null` if there is none within roughly eight years (which only
  /// happens for expressions like `0 0 29 2 *` combined with a far horizon).
  tz.TZDateTime? nextAfter(DateTime after, tz.Location location) {
    final start = tz.TZDateTime.from(after, location);
    var day = DateTime.utc(start.year, start.month, start.day);
    // Eight years covers every leap-day combination.
    for (var i = 0; i < 366 * 8; i++) {
      if (_matchesDay(day)) {
        for (final hour in hours) {
          for (final minute in minutes) {
            final candidate = tz.TZDateTime(
              location,
              day.year,
              day.month,
              day.day,
              hour,
              minute,
            );
            if (candidate.isAfter(start)) return candidate;
          }
        }
      }
      day = day.add(const Duration(days: 1));
    }
    return null;
  }

  bool _matchesDay(DateTime day) {
    if (!months.contains(day.month)) return false;
    final domMatch = daysOfMonth.contains(day.day);
    final dowMatch = daysOfWeek.contains(day.weekday % 7);
    if (dayOfMonthRestricted && dayOfWeekRestricted) {
      return domMatch || dowMatch;
    }
    if (dayOfMonthRestricted) return domMatch;
    if (dayOfWeekRestricted) return dowMatch;
    return true;
  }

  bool _canEverMatch() {
    if (dayOfWeekRestricted) return true;
    const maxDays = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    return months.any((m) => daysOfMonth.any((d) => d <= maxDays[m - 1]));
  }

  static List<int> _sorted(Set<int> values) =>
      List.unmodifiable(values.toList()..sort());

  static Set<int> _parseField(String field, int min, int max, String source) {
    final result = <int>{};
    for (final part in field.split(',')) {
      final match = RegExp(r'^(\*|\d+(?:-\d+)?)(?:/(\d+))?$').firstMatch(part);
      final range = match?.group(1);
      if (match == null || range == null) {
        throw CronFormatException(CronParseError.invalidSyntax, source);
      }
      final stepText = match.group(2);
      final step = stepText == null ? 1 : int.parse(stepText);
      if (step < 1) {
        throw CronFormatException(CronParseError.outOfRange, source);
      }
      int from;
      int to;
      if (range == '*') {
        from = min;
        to = max;
      } else if (range.contains('-')) {
        final bounds = range.split('-');
        from = int.parse(bounds[0]);
        to = int.parse(bounds[1]);
      } else {
        from = int.parse(range);
        // "5/15" means "from 5, every 15", as in Vixie cron.
        to = match.group(2) == null ? from : max;
      }
      if (from < min || to > max || from > to) {
        throw CronFormatException(CronParseError.outOfRange, source);
      }
      for (var v = from; v <= to; v += step) {
        result.add(v);
      }
    }
    return result;
  }

  @override
  bool operator ==(Object other) =>
      other is CronExpression && other.source == source;

  @override
  int get hashCode => source.hashCode;

  @override
  String toString() => source;
}
