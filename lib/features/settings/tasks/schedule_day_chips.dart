import 'package:flutter/widgets.dart';
import 'package:taremo/features/settings/tasks/schedule_draft.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';

/// Schedule editor: the days of the week.
class ScheduleWeekdays extends StatelessWidget {
  const ScheduleWeekdays({
    required this.draft,
    required this.onChanged,
    super.key,
  });

  final ScheduleDraft draft;
  final ValueChanged<ScheduleDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ChipRow(
      label: l10n.scheduleDays,
      children: [
        for (var day = 1; day <= 7; day++)
          AdaptiveToggleChip(
            label: _weekdayLabel(l10n, day),
            selected: draft.weekdays.contains(day),
            onChanged: (on) => onChanged(
              draft.copyWith(weekdays: _toggled(draft.weekdays, day, on: on)),
            ),
          ),
      ],
    );
  }

  static String _weekdayLabel(AppLocalizations l10n, int isoDay) =>
      switch (isoDay) {
        1 => l10n.weekdayShort1,
        2 => l10n.weekdayShort2,
        3 => l10n.weekdayShort3,
        4 => l10n.weekdayShort4,
        5 => l10n.weekdayShort5,
        6 => l10n.weekdayShort6,
        _ => l10n.weekdayShort7,
      };
}

/// Schedule editor: the days of the month.
class ScheduleMonthDays extends StatelessWidget {
  const ScheduleMonthDays({
    required this.draft,
    required this.onChanged,
    super.key,
  });

  final ScheduleDraft draft;
  final ValueChanged<ScheduleDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ChipRow(
      label: l10n.scheduleDaysOfMonth,
      note: draft.monthDays.any((d) => d > 28) ? l10n.scheduleDay31Note : null,
      children: [
        for (var day = 1; day <= 31; day++)
          AdaptiveToggleChip(
            label: '$day',
            selected: draft.monthDays.contains(day),
            onChanged: (on) => onChanged(
              draft.copyWith(monthDays: _toggled(draft.monthDays, day, on: on)),
            ),
          ),
      ],
    );
  }
}

/// [days] with [day] added or removed, in order.
List<int> _toggled(List<int> days, int day, {required bool on}) =>
    on ? ([...days, day]..sort()) : days.where((d) => d != day).toList();

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.label, required this.children, this.note});

  final String label;
  final String? note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: bodyStyle(context)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: children),
          if (note case final note?) ...[
            const SizedBox(height: 8),
            Text(note, style: TextStyle(color: secondaryTextColor(context))),
          ],
        ],
      ),
    );
  }
}
