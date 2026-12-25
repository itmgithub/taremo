import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/features/scanner/scanner_view.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';

/// Reads the text of a QR code for the task editor, so it does not have to be
/// typed over. Closes with that text (a `String`); completes nothing.
class CodeCaptureScreen extends StatelessWidget {
  const CodeCaptureScreen({super.key});

  Future<bool> _capture(BuildContext context, String raw) async {
    final code = CodePhrase.tryParse(raw);
    if (code != null) {
      unawaited(HapticFeedback.mediumImpact());
      context.pop(code.value);
      return true;
    }
    // Empty or several lines, such as a contact card: not a valid code.
    final l10n = AppLocalizations.of(context);
    unawaited(HapticFeedback.heavyImpact());
    await showAdaptiveMessage(
      context,
      title: l10n.scannerUnusableTitle,
      message: l10n.scannerUnusableBody,
    );
    return false;
  }

  @override
  Widget build(BuildContext context) => ScannerView(
    title: AppLocalizations.of(context).scannerTitle,
    onCode: (raw) => _capture(context, raw),
  );
}
