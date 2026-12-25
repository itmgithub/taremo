import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/application/use_cases/save_task.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/features/settings/tasks/task_draft.dart';
import 'package:taremo/features/settings/tasks/task_form.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';

/// Creates or edits a task.
class TaskEditorScreen extends ConsumerStatefulWidget {
  const TaskEditorScreen({this.taskId, super.key});

  /// `null` for a new task.
  final int? taskId;

  @override
  ConsumerState<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends ConsumerState<TaskEditorScreen> {
  late final TaskDraft _draft;
  bool _loading = true;
  bool _dirty = false;
  bool _saving = false;
  Task? _original;
  List<SaveTaskError> _errors = const [];
  bool _codeMissing = false;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider).now().toLocal();
    _draft = TaskDraft(now);
    unawaited(_load());
  }

  Future<void> _load() async {
    final id = widget.taskId;
    if (id != null) {
      final task = await ref.read(taskRepositoryProvider).getById(id);
      if (task != null) {
        _original = task;
        _draft.load(task, ref.read(clockProvider).now().toLocal());
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _changed([VoidCallback? update]) => setState(() {
    update?.call();
    _dirty = true;
  });

  void _changeType(TaskType type) => _changed(() {
    _draft.type = type;
    // Errors belong to the previous type.
    _codeMissing = false;
    _errors = const [];
  });

  /// Takes the code over from an existing QR code.
  Future<void> _scanCode() async {
    final code = await context.push<String>('/settings/tasks/scan');
    if (code == null || !mounted) return;
    _changed(() {
      _draft.code.text = code;
      // Errors belong to the previous code.
      _codeMissing = false;
      _errors = [
        for (final e in _errors)
          if (e != SaveTaskError.codeTaken) e,
      ];
    });
  }

  Future<void> _save() async {
    final task = _draft.toTask(
      id: widget.taskId,
      syncedUntil: _original?.syncedUntil,
    );
    if (task == null) {
      setState(() {
        _codeMissing = _draft.toCompletion() == null;
        _errors = [
          if (_draft.name.text.trim().isEmpty) SaveTaskError.nameRequired,
          if (_draft.schedule.toSchedule() == null)
            SaveTaskError.invalidSchedule,
        ];
      });
      return;
    }
    setState(() => _saving = true);
    final errors = await ref.read(saveTaskProvider).call(task);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _errors = errors;
      _codeMissing = false;
    });
    if (errors.isNotEmpty) return;

    // Once there is something to remind of, explain the permissions alarms
    // need and ask for them (once; Settings warns while any is missing).
    final explain = !await ref
        .read(settingsRepositoryProvider)
        .isOnboardingDone();
    if (!mounted) return;
    final router = GoRouter.of(context);
    context.pop();
    if (explain) unawaited(router.push('/onboarding'));
  }

  Future<void> _cancel() async {
    if (_dirty) {
      final l10n = AppLocalizations.of(context);
      final discard = await showAdaptiveConfirm(
        context,
        title: l10n.taskEditorDiscard,
        confirmLabel: l10n.taskEditorDiscardAction,
        destructive: true,
      );
      if (!discard) return;
    }
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final taskId = widget.taskId;
    if (taskId == null) return;
    final l10n = AppLocalizations.of(context);
    final ok = await showAdaptiveConfirm(
      context,
      title: l10n.tasksDeleteConfirm(_original?.name ?? ''),
      confirmLabel: l10n.commonDelete,
      destructive: true,
    );
    if (!ok) return;
    await ref.read(deleteTaskProvider).call(taskId);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isNew = widget.taskId == null;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_cancel());
      },
      child: AdaptiveScaffold(
        title: isNew ? l10n.taskEditorNew : l10n.taskEditorEdit,
        largeTitle: false,
        leadingAction: AdaptiveAction(
          label: l10n.commonCancel,
          onPressed: _cancel,
        ),
        actions: [
          AdaptiveAction(
            label: l10n.commonSave,
            onPressed: _saving || _loading ? null : _save,
          ),
        ],
        slivers: _loading
            ? const [
                SliverFillRemaining(child: Center(child: AdaptiveProgress())),
              ]
            : [
                TaskForm(
                  draft: _draft,
                  errors: _errors,
                  codeMissing: _codeMissing,
                  autofocus: isNew,
                  onChanged: _changed,
                  onTypeChanged: _changeType,
                  onScan: () => unawaited(_scanCode()),
                  onDelete: isNew ? null : _delete,
                ),
              ],
      ),
    );
  }
}
