import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/completion/completion_attempt.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/features/completion/completion_message.dart';
import 'package:taremo/features/completion/task_type_ui.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_icon_badge.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';

/// Completes [task] by typing its task code.
///
/// The code is hidden while typing: it may belong to someone else, who does
/// not want to show it to the person the task is for.
class TaskCodeScreen extends ConsumerStatefulWidget {
  const TaskCodeScreen({required this.task, super.key});

  final Task task;

  @override
  ConsumerState<TaskCodeScreen> createState() => _TaskCodeScreenState();
}

class _TaskCodeScreenState extends ConsumerState<TaskCodeScreen> {
  final _code = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  bool _missing = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final taskId = widget.task.id;
    if (_busy || taskId == null) return;
    if (_code.text.trim().isEmpty) {
      setState(() => _missing = true);
      return;
    }
    setState(() => _busy = true);
    final outcome = await ref
        .read(completeTaskProvider)
        .call(TypedTaskCode(_code.text, taskId: taskId));
    if (!mounted) return;
    final finished = await showCompletionOutcome(
      context,
      outcome,
      now: ref.read(clockProvider).now(),
    );
    if (!mounted) return;
    if (finished) {
      context.pop();
    } else {
      _code.clear();
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final task = widget.task;
    return AdaptiveScaffold(
      title: l10n.taskCodeTitle,
      largeTitle: false,
      slivers: [
        SliverList.list(
          children: [
            AdaptiveSection(
              children: [
                AdaptiveTile(
                  title: task.name,
                  subtitle: task.description,
                  leading: AdaptiveIconBadge(task.completion.type.icon),
                ),
              ],
            ),
            AdaptiveSection(
              footer: l10n.taskCodeHint,
              children: [
                AdaptiveTextFieldTile(
                  label: l10n.taskCodeField,
                  controller: _code,
                  autofocus: true,
                  obscureText: _hidden,
                  autocorrect: false,
                  textCapitalization: TextCapitalization.none,
                  error: _missing ? l10n.taskEditorErrorTaskCode : null,
                  onChanged: (_) {
                    if (_missing) setState(() => _missing = false);
                  },
                  onSubmitted: (_) => unawaited(_submit()),
                  suffix: AdaptiveIconButton(
                    icon: _hidden ? AdaptiveIcons.show : AdaptiveIcons.hide,
                    label: _hidden ? l10n.taskCodeShow : l10n.taskCodeHide,
                    onPressed: () => setState(() => _hidden = !_hidden),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: AdaptiveButton(
                label: l10n.taskCodeSubmit,
                filled: true,
                onPressed: () => unawaited(_submit()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
