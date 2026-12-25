import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';

/// Formats [utc] for display, relative to [now]: "Today 18:00",
/// "Tomorrow 08:00", "Mon 3 Feb 09:00" (with the year if it differs).
String formatMoment(BuildContext context, DateTime utc, DateTime now) {
  final l10n = AppLocalizations.of(context);
  final locale = l10n.localeName;
  final local = utc.toLocal();
  final today = DateUtils.dateOnly(now.toLocal());
  final day = DateUtils.dateOnly(local);
  final time = formatTime(context, local);
  final diff = day.difference(today).inDays;
  if (diff == 0) return '${l10n.dateToday} $time';
  if (diff == 1) return '${l10n.dateTomorrow} $time';
  if (diff == -1) return '${l10n.dateYesterday} $time';
  final pattern = local.year == today.year
      ? DateFormat.MMMEd(locale)
      : DateFormat.yMMMEd(locale);
  return '${pattern.format(local)} $time';
}

/// Formats [utc] for a list grouped by the day of [reference]: only the time
/// on that same day, otherwise with the date ("Wed 16 Dec 08:05"). Never
/// "today" or "tomorrow", which would be read relative to the heading.
String formatOnDayOf(BuildContext context, DateTime utc, DateTime reference) {
  final local = utc.toLocal();
  final time = formatTime(context, local);
  if (DateUtils.isSameDay(local, reference.toLocal())) return time;
  final locale = AppLocalizations.of(context).localeName;
  final pattern = local.year == reference.toLocal().year
      ? DateFormat.MMMEd(locale)
      : DateFormat.yMMMEd(locale);
  return '${pattern.format(local)} $time';
}

/// Formats the time of [local], respecting the system's 24-hour setting.
String formatTime(BuildContext context, DateTime local) {
  final locale = AppLocalizations.of(context).localeName;
  final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
  return (use24h ? DateFormat.Hm(locale) : DateFormat.jm(locale)).format(local);
}

/// A day heading such as "Monday 5 January 2026".
String formatDay(BuildContext context, DateTime local) {
  final l10n = AppLocalizations.of(context);
  return DateFormat.yMMMMEEEEd(l10n.localeName).format(local);
}

/// A date without time.
String formatDate(BuildContext context, DateTime local) =>
    DateFormat.yMMMd(AppLocalizations.of(context).localeName).format(local);
