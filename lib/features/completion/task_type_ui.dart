import 'package:flutter/widgets.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';

/// How each task type looks in lists and in the task editor.
extension TaskTypeUi on TaskType {
  IconData get icon => switch (this) {
    TaskType.qrCode => AdaptiveIcons.qrCode,
    TaskType.taskCode => AdaptiveIcons.taskCode,
  };

  String label(AppLocalizations l10n) => switch (this) {
    TaskType.qrCode => l10n.taskTypeQrCode,
    TaskType.taskCode => l10n.taskTypeTaskCode,
  };
}
