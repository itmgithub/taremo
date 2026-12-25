import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:taremo/domain/completion/completion_outcome.dart';
import 'package:taremo/domain/models/scan_event.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/widgets/formatting.dart';

/// Tells the user the result of trying to complete a task, the same way for
/// every task type. Returns `true` when the screen should close, `false`
/// when the user can try again.
Future<bool> showCompletionOutcome(
  BuildContext context,
  CompletionOutcome outcome, {
  required DateTime now,
}) async {
  final l10n = AppLocalizations.of(context);

  Future<bool> tryAgain(String title, String message) async {
    unawaited(HapticFeedback.heavyImpact());
    await showAdaptiveMessage(context, title: title, message: message);
    return false;
  }

  switch (outcome) {
    case Completed(
      :final taskName,
      :final pointsAwarded,
      :final pointsPossible,
    ):
      unawaited(HapticFeedback.mediumImpact());
      final pointsText = pointsAwarded > 0
          ? l10n.scanPointsEarned(pointsAwarded)
          : pointsPossible > 0
          ? l10n.scanPointsMissed
          : null;
      await showAdaptiveMessage(
        context,
        title: l10n.scanCompletedTitle,
        message: [l10n.scanCompletedBody(taskName), ?pointsText].join('\n'),
        icon: Icon(AdaptiveIcons.check, color: accentColor(context), size: 48),
      );
      return true;
    case ScanIgnored(:final taskName, :final reason, :final relatedAt):
      unawaited(HapticFeedback.heavyImpact());
      final tooEarly = reason == IgnoredScanReason.tooEarly;
      await showAdaptiveMessage(
        context,
        title: tooEarly ? l10n.scanTooEarlyTitle : l10n.scanExpiredTitle,
        message: tooEarly
            ? l10n.scanTooEarlyBody(
                taskName,
                relatedAt == null ? '–' : formatMoment(context, relatedAt, now),
              )
            : l10n.scanExpiredBody(taskName),
      );
      return true;
    case WrongTask():
      return await tryAgain(l10n.scanWrongTaskTitle, l10n.scanWrongTaskBody);
    case WrongTaskCode():
      return await tryAgain(
        l10n.scanWrongTaskCodeTitle,
        l10n.scanWrongTaskCodeBody,
      );
    case UnknownCode():
      return await tryAgain(l10n.scanUnknownTitle, l10n.scanUnknownBody);
  }
}
