import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/application/unlock_controller.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/services/password_service.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';

/// Makes sure the protected part of Settings is unlocked, asking for the
/// password if one is set. Returns `true` when the action may proceed.
Future<bool> ensureUnlocked(BuildContext context, WidgetRef ref) async {
  if (ref.read(unlockProvider)) return true;
  final service = ref.read(passwordServiceProvider);
  if (!await service.hasPassword()) return true;

  String? error;
  while (true) {
    if (!context.mounted) return false;
    final l10n = AppLocalizations.of(context);
    final password = await showAdaptivePasswordPrompt(
      context,
      title: l10n.lockTitle,
      message: l10n.lockMessage,
      confirmLabel: l10n.lockUnlock,
      error: error,
    );
    if (password == null) return false;
    switch (await service.verify(password)) {
      case PasswordAccepted():
        ref.read(unlockProvider.notifier).unlock();
        return true;
      case PasswordRejected(:final retryAfter):
        error = l10n.lockWrong(retryAfter.inSeconds);
      case PasswordLockedOut(:final remaining):
        error = l10n.lockWait(remaining.inSeconds + 1);
    }
  }
}
