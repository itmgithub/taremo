import 'package:flutter/widgets.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/features/settings/tasks/choice_tile.dart';
import 'package:taremo/features/settings/tasks/schedule_draft.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/widgets/formatting.dart';

/// Schedule editor: the time between two moments of an interval.
class ScheduleEveryTile extends StatelessWidget {
  const ScheduleEveryTile({
    required this.draft,
    required this.onChanged,
    super.key,
  });

  final ScheduleDraft draft;
  final ValueChanged<ScheduleDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ChoiceTile<int>(
      title: l10n.scheduleEvery,
      options: intervalChoicesInMinutes,
      selected: draft.everyMinutes,
      label: (minutes) => minutes < 60
          ? l10n.scheduleEveryMinutes(minutes)
          : l10n.scheduleEveryHours(minutes ~/ 60),
      onChanged: (minutes) => onChanged(draft.copyWith(everyMinutes: minutes)),
    );
  }
}

/// Schedule editor: the first ([from]) or last hour of an interval. The other
/// one moves along, so the first is never after the last.
class ScheduleHourTile extends StatelessWidget {
  const ScheduleHourTile({
    required this.draft,
    required this.from,
    required this.onChanged,
    super.key,
  });

  final ScheduleDraft draft;
  final bool from;
  final ValueChanged<ScheduleDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ChoiceTile<int>(
      title: from ? l10n.scheduleFrom : l10n.scheduleUntil,
      options: [for (var h = 0; h < 24; h++) h],
      selected: from ? draft.fromHour : draft.toHour,
      label: (hour) => formatTime(context, DateTime(2000, 1, 1, hour)),
      onChanged: (hour) => onChanged(
        from
            ? draft.copyWith(
                fromHour: hour,
                toHour: hour > draft.toHour ? hour : null,
              )
            : draft.copyWith(
                toHour: hour,
                fromHour: hour < draft.fromHour ? hour : null,
              ),
      ),
    );
  }
}
