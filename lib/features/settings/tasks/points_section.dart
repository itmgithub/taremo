import 'package:flutter/widgets.dart';
import 'package:taremo/application/use_cases/save_task.dart';
import 'package:taremo/features/settings/tasks/task_draft.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';

/// Task editor: the points, and the time limit to earn them.
class PointsSection extends StatelessWidget {
  const PointsSection({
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
    String? error(SaveTaskError e, String message) =>
        errors.contains(e) ? message : null;
    return AdaptiveSection(
      header: l10n.taskEditorSectionPoints,
      footer: draft.earnPoints && draft.timeLimit
          ? l10n.taskEditorTimeLimitHint
          : null,
      children: [
        AdaptiveSwitchTile(
          title: l10n.taskEditorEarnPoints,
          value: draft.earnPoints,
          onChanged: (v) => onChanged(() => draft.earnPoints = v),
        ),
        if (draft.earnPoints) ...[
          AdaptiveTextFieldTile(
            label: l10n.taskEditorPoints,
            controller: draft.points,
            keyboardType: TextInputType.number,
            onChanged: (_) => onChanged(),
            error: error(
              SaveTaskError.invalidPoints,
              l10n.taskEditorErrorNumber,
            ),
          ),
          AdaptiveSwitchTile(
            title: l10n.taskEditorTimeLimit,
            value: draft.timeLimit,
            onChanged: (v) => onChanged(() => draft.timeLimit = v),
          ),
          if (draft.timeLimit)
            AdaptiveTextFieldTile(
              label: l10n.taskEditorTimeLimitMinutes,
              controller: draft.window,
              keyboardType: TextInputType.number,
              onChanged: (_) => onChanged(),
              error: error(
                SaveTaskError.invalidWindow,
                l10n.taskEditorErrorNumber,
              ),
            ),
        ],
      ],
    );
  }
}
