import 'package:flutter/widgets.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/features/settings/tasks/choice_tile.dart';
import 'package:taremo/features/settings/tasks/task_draft.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';

/// Task editor: whether and how the alarm repeats.
class AlarmSection extends StatelessWidget {
  const AlarmSection({required this.draft, required this.onChanged, super.key});

  final TaskDraft draft;
  final DraftUpdate onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AdaptiveSection(
      header: l10n.taskEditorSectionAlarm,
      footer: draft.repeatAlarm
          ? l10n.taskEditorRepeatAlarmHint(
              draft.repeatCount,
              draft.repeatInterval,
            )
          : null,
      children: [
        AdaptiveSwitchTile(
          title: l10n.taskEditorRepeatAlarm,
          value: draft.repeatAlarm,
          onChanged: (v) => onChanged(() => draft.repeatAlarm = v),
        ),
        if (draft.repeatAlarm) ...[
          ChoiceTile(
            title: l10n.scheduleEvery,
            options: repeatIntervalOptions,
            selected: draft.repeatInterval,
            label: l10n.scheduleEveryMinutes,
            onChanged: (v) => onChanged(() => draft.repeatInterval = v),
          ),
          ChoiceTile(
            title: l10n.taskEditorRepeatCount,
            options: repeatCountOptions,
            selected: draft.repeatCount,
            label: (n) => '$n',
            onChanged: (v) => onChanged(() => draft.repeatCount = v),
          ),
        ],
      ],
    );
  }
}
