import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/completion/completion_attempt.dart';
import 'package:taremo/features/completion/completion_message.dart';
import 'package:taremo/features/scanner/scanner_view.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';

/// Scans a task's QR code to complete it.
///
/// With [taskId] the code must belong to that task; without it, any task's
/// code is accepted.
class ScannerScreen extends ConsumerWidget {
  const ScannerScreen({this.taskId, super.key});

  final int? taskId;

  Future<bool> _complete(
    BuildContext context,
    WidgetRef ref,
    String raw,
  ) async {
    final now = ref.read(clockProvider).now;
    final outcome = await ref
        .read(completeTaskProvider)
        .call(ScannedCode(raw, expectedTaskId: taskId));
    if (!context.mounted) return true;
    final finished = await showCompletionOutcome(context, outcome, now: now());
    if (finished && context.mounted) context.pop();
    return finished;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final taskId = this.taskId;
    final taskName = taskId == null
        ? null
        : ref
              .watch(tasksProvider)
              .value
              ?.where((t) => t.id == taskId)
              .firstOrNull
              ?.name;
    final title = taskName == null
        ? l10n.scannerTitle
        : l10n.scannerTitleForTask(taskName);
    return ScannerView(
      title: title,
      // Only when enabled in Settings (off by default, password-protected).
      allowTyping: ref.watch(manualCodeEntryProvider).value ?? false,
      onCode: (raw) => _complete(context, ref, raw),
    );
  }
}
