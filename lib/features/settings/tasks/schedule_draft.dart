import 'package:material_ui/material_ui.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';

enum ScheduleKind { once, daily, interval, weekly, monthly, advanced }

/// The editable state of a schedule. Kept separate from [Schedule] so
/// that incomplete input (e.g. no weekdays yet) can be edited.
@immutable
class ScheduleDraft {
  const ScheduleDraft({
    required this.kind,
    required this.onceAt,
    required this.times,
    required this.everyMinutes,
    required this.fromHour,
    required this.toHour,
    required this.weekdays,
    required this.monthDays,
    required this.cron,
    required this.startsOn,
    required this.endsOn,
  });

  factory ScheduleDraft.initial(DateTime nowLocal) {
    final nextHour = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day,
      nowLocal.hour + 1,
    );
    return ScheduleDraft(
      kind: ScheduleKind.daily,
      onceAt: nextHour,
      times: [ClockTime(nextHour.hour, 0)],
      everyMinutes: 60,
      fromHour: 8,
      toHour: 20,
      weekdays: [nowLocal.weekday],
      monthDays: [nowLocal.day],
      cron: '0 8 * * *',
      startsOn: DateUtils.dateOnly(nowLocal),
      endsOn: null,
    );
  }

  factory ScheduleDraft.fromSchedule(Schedule schedule, DateTime nowLocal) {
    final base = ScheduleDraft.initial(nowLocal);
    switch (schedule) {
      case OnceSchedule(:final at):
        return base.copyWith(kind: ScheduleKind.once, onceAt: at.toLocal());
      case RecurringSchedule(:final preset, :final startsAt, :final endsAt):
        final withDates = base.copyWith(
          startsOn: DateUtils.dateOnly(startsAt.toLocal()),
          endsOn: () =>
              endsAt == null ? null : DateUtils.dateOnly(endsAt.toLocal()),
        );
        return switch (preset) {
          DailyPreset(:final times) => withDates.copyWith(
            kind: ScheduleKind.daily,
            times: times,
          ),
          IntervalPreset(:final everyMinutes, :final fromHour, :final toHour) =>
            withDates.copyWith(
              kind: ScheduleKind.interval,
              everyMinutes: everyMinutes,
              fromHour: fromHour,
              toHour: toHour,
            ),
          WeeklyPreset(:final weekdays, :final times) => withDates.copyWith(
            kind: ScheduleKind.weekly,
            weekdays: weekdays,
            times: times,
          ),
          MonthlyPreset(:final days, :final times) => withDates.copyWith(
            kind: ScheduleKind.monthly,
            monthDays: days,
            times: times,
          ),
          AdvancedPreset(:final expressions) => withDates.copyWith(
            kind: ScheduleKind.advanced,
            cron: expressions.join('\n'),
          ),
        };
    }
  }

  final ScheduleKind kind;
  final DateTime onceAt;
  final List<ClockTime> times;
  final int everyMinutes;
  final int fromHour;
  final int toHour;
  final List<int> weekdays;
  final List<int> monthDays;
  final String cron;
  final DateTime startsOn;
  final DateTime? endsOn;

  RecurrencePreset? get preset => switch (kind) {
    ScheduleKind.once => null,
    ScheduleKind.daily => DailyPreset(times),
    ScheduleKind.interval => IntervalPreset(
      everyMinutes: everyMinutes,
      fromHour: fromHour,
      toHour: toHour,
    ),
    ScheduleKind.weekly => WeeklyPreset(weekdays: weekdays, times: times),
    ScheduleKind.monthly => MonthlyPreset(days: monthDays, times: times),
    ScheduleKind.advanced => AdvancedPreset(
      cron.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList(),
    ),
  };

  /// The schedule, or `null` if the input is not valid.
  Schedule? toSchedule() {
    if (kind == ScheduleKind.once) return OnceSchedule(onceAt.toUtc());
    final p = preset;
    if (p == null || !p.isValid) return null;
    final end = endsOn;
    return RecurringSchedule(
      preset: p,
      startsAt: startsOn.toUtc(),
      // The end date is inclusive.
      endsAt: end
          ?.add(const Duration(days: 1))
          .subtract(const Duration(minutes: 1))
          .toUtc(),
    );
  }

  ScheduleDraft copyWith({
    ScheduleKind? kind,
    DateTime? onceAt,
    List<ClockTime>? times,
    int? everyMinutes,
    int? fromHour,
    int? toHour,
    List<int>? weekdays,
    List<int>? monthDays,
    String? cron,
    DateTime? startsOn,
    DateTime? Function()? endsOn,
  }) => ScheduleDraft(
    kind: kind ?? this.kind,
    onceAt: onceAt ?? this.onceAt,
    times: times ?? this.times,
    everyMinutes: everyMinutes ?? this.everyMinutes,
    fromHour: fromHour ?? this.fromHour,
    toHour: toHour ?? this.toHour,
    weekdays: weekdays ?? this.weekdays,
    monthDays: monthDays ?? this.monthDays,
    cron: cron ?? this.cron,
    startsOn: startsOn ?? this.startsOn,
    endsOn: endsOn != null ? endsOn() : this.endsOn,
  );
}
