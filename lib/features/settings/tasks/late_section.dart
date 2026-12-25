import 'package:flutter/widgets.dart';
import 'package:taremo/application/use_cases/save_task.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/features/settings/tasks/choice_tile.dart';
import 'package:taremo/features/settings/tasks/schedule_draft.dart';
import 'package:taremo/features/settings/tasks/task_draft.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';

/// Task editor: when the task is too late. Offers only times that are not
/// before the last reminder.
class LateSection extends StatelessWidget {
  const LateSection({
    required this.draft,
    required this.errors,
    required this.onChanged,
    super.key,
  });

  final TaskDraft draft;
  final List<SaveTaskError> errors;
  final DraftUpdate onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final last = draft.lastReminder.inMinutes;
    final lateAfter = draft.lateAfter;
    // A record, because a plain `null` from the menu means "cancelled".
    final selected = (minutes: lateAfter);
    final minutes = {
      for (final m in lateAfterOptions)
        if (m >= last) m,
      ?lateAfter,
    }.toList()..sort();
    return AdaptiveSection(
      header: l10n.taskEditorSectionLate,
      footer: [
        if (errors.contains(SaveTaskError.lateBeforeLastReminder))
          l10n.taskEditorErrorLate,
        if (lateAfter != null)
          l10n.taskEditorLateHint
        else if (draft.schedule.kind == ScheduleKind.once)
          l10n.taskEditorLateNeverHint
        else
          l10n.taskEditorLateNeverRecurringHint,
        if (lateAfter != null && last > 0)
          l10n.taskEditorLateReminderHint(last),
      ].join(' '),
      children: [
        ChoiceTile<({int? minutes})>(
          title: l10n.taskEditorLateAfter,
          options: [for (final m in minutes) (minutes: m), (minutes: null)],
          selected: selected,
          label: (o) => switch (o.minutes) {
            null => l10n.taskEditorLateNever,
            final m when m % 60 == 0 => l10n.scheduleEveryHours(m ~/ 60),
            final m => l10n.scheduleEveryMinutes(m),
          },
          onChanged: (o) => onChanged(() {
            draft.chosenLateAfter = o.minutes;
            draft.lateAfterChosen = true;
          }),
        ),
      ],
    );
  }
}
