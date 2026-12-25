import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:taremo/application/use_cases/save_task.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/features/completion/task_type_ui.dart';
import 'package:taremo/features/settings/tasks/choice_tile.dart';
import 'package:taremo/features/settings/tasks/task_draft.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';

/// Task editor: the task type and the settings that belong to it.
class CompletionSection extends StatelessWidget {
  const CompletionSection({
    required this.draft,
    required this.errors,
    required this.codeMissing,
    required this.onChanged,
    required this.onTypeChanged,
    required this.onScan,
    super.key,
  });

  final TaskDraft draft;
  final List<SaveTaskError> errors;
  final bool codeMissing;
  final DraftUpdate onChanged;
  final void Function(TaskType) onTypeChanged;
  final VoidCallback onScan;

  /// A random code: for a QR code easy to read (no 0/O or 1/I), for a task
  /// code six digits, quick to type.
  static String _generateCode(TaskType type) {
    final random = Random.secure();
    String pick(String chars, int length) => List.generate(
      length,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return switch (type) {
      TaskType.qrCode => 'taremo-${pick(letters, 4)}-${pick(letters, 4)}',
      TaskType.taskCode => pick('0123456789', 6),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (label, hint, missing) = switch (draft.type) {
      TaskType.qrCode => (
        l10n.taskEditorCode,
        l10n.taskEditorCodeHint,
        l10n.taskEditorErrorCode,
      ),
      TaskType.taskCode => (
        l10n.taskTypeTaskCode,
        l10n.taskEditorTaskCodeHint,
        l10n.taskEditorErrorTaskCode,
      ),
    };
    return AdaptiveSection(
      header: l10n.taskEditorSectionCompletion,
      footer: switch (draft.type) {
        TaskType.qrCode => l10n.taskEditorTypeQrCodeHint,
        TaskType.taskCode => l10n.taskEditorTypeTaskCodeHint,
      },
      children: [
        ChoiceTile(
          title: l10n.taskEditorType,
          options: TaskType.values,
          selected: draft.type,
          label: (type) => type.label(l10n),
          onChanged: onTypeChanged,
        ),
        AdaptiveTextFieldTile(
          label: label,
          controller: draft.code,
          helper: hint,
          autocorrect: false,
          textCapitalization: TextCapitalization.none,
          onChanged: (_) => onChanged(),
          error: codeMissing
              ? missing
              : errors.contains(SaveTaskError.codeTaken)
              ? l10n.taskEditorErrorCodeTaken
              : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            // Below each other when the text is too large for one line.
            child: Wrap(
              children: [
                if (draft.type == TaskType.qrCode)
                  AdaptiveButton(label: l10n.scannerTitle, onPressed: onScan),
                AdaptiveButton(
                  label: l10n.taskEditorGenerate,
                  onPressed: () => onChanged(
                    () => draft.code.text = _generateCode(draft.type),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
