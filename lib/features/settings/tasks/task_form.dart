import 'package:flutter/widgets.dart';
import 'package:taremo/application/use_cases/save_task.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/features/settings/tasks/alarm_section.dart';
import 'package:taremo/features/settings/tasks/completion_section.dart';
import 'package:taremo/features/settings/tasks/late_section.dart';
import 'package:taremo/features/settings/tasks/points_section.dart';
import 'package:taremo/features/settings/tasks/schedule_editor.dart';
import 'package:taremo/features/settings/tasks/task_draft.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';

/// Everything that is filled in in the task editor, as a sliver.
class TaskForm extends StatelessWidget {
  const TaskForm({
    required this.draft,
    required this.errors,
    required this.codeMissing,
    required this.autofocus,
    required this.onChanged,
    required this.onTypeChanged,
    required this.onScan,
    required this.onDelete,
    super.key,
  });

  final TaskDraft draft;
  final List<SaveTaskError> errors;
  final bool codeMissing;

  /// Whether to start typing the name right away.
  final bool autofocus;
  final DraftUpdate onChanged;
  final void Function(TaskType) onTypeChanged;
  final VoidCallback onScan;

  /// `null` for a new task: there is nothing to delete yet.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? error(SaveTaskError e, String message) =>
        errors.contains(e) ? message : null;
    return SliverList.list(
      children: [
        AdaptiveSection(
          header: l10n.taskEditorSectionTask,
          children: [
            AdaptiveTextFieldTile(
              label: l10n.taskEditorName,
              controller: draft.name,
              autofocus: autofocus,
              onChanged: (_) => onChanged(),
              error: error(
                SaveTaskError.nameRequired,
                l10n.taskEditorErrorName,
              ),
            ),
            AdaptiveTextFieldTile(
              label:
                  '${l10n.taskEditorDescription} '
                  '(${l10n.commonOptional.toLowerCase()})',
              controller: draft.description,
              maxLines: 4,
              onChanged: (_) => onChanged(),
            ),
          ],
        ),
        CompletionSection(
          draft: draft,
          errors: errors,
          codeMissing: codeMissing,
          onChanged: onChanged,
          onTypeChanged: onTypeChanged,
          onScan: onScan,
        ),
        ScheduleEditor(
          draft: draft.schedule,
          onChanged: (d) => onChanged(() => draft.schedule = d),
          error:
              error(
                SaveTaskError.invalidSchedule,
                l10n.taskEditorErrorSchedule,
              ) ??
              error(SaveTaskError.onceInPast, l10n.taskEditorErrorPast),
        ),
        PointsSection(draft: draft, errors: errors, onChanged: onChanged),
        AlarmSection(draft: draft, onChanged: onChanged),
        LateSection(draft: draft, errors: errors, onChanged: onChanged),
        AdaptiveSection(
          children: [
            AdaptiveSwitchTile(
              title: l10n.taskEditorActive,
              value: draft.active,
              onChanged: (v) => onChanged(() => draft.active = v),
            ),
          ],
        ),
        if (onDelete != null)
          AdaptiveSection(
            children: [
              AdaptiveTile(
                title: l10n.commonDelete,
                destructive: true,
                showChevron: false,
                onTap: onDelete,
              ),
            ],
          ),
      ],
    );
  }
}
