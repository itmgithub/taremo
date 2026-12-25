import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/features/completion/task_type_ui.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';
import 'package:taremo/ui/adaptive/adaptive_icon_badge.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';
import 'package:taremo/ui/widgets/formatting.dart';

/// Settings → Tasks: add, edit and delete tasks (protected).
///
/// A task is deleted by swiping its row to the left (with confirmation) or
/// from the task editor.
class TasksAdminScreen extends ConsumerStatefulWidget {
  const TasksAdminScreen({super.key});

  @override
  ConsumerState<TasksAdminScreen> createState() => _TasksAdminScreenState();
}

class _TasksAdminScreenState extends ConsumerState<TasksAdminScreen> {
  /// Tasks swiped away. They are hidden at once: the list from the database
  /// may arrive a frame later, and a dismissed row may not be built again.
  final _deleted = <int>{};

  Future<bool> _confirmDelete(Task task) async {
    final id = task.id;
    if (id == null) return false;
    final l10n = AppLocalizations.of(context);
    final ok = await showAdaptiveConfirm(
      context,
      title: l10n.tasksDeleteConfirm(task.name),
      confirmLabel: l10n.commonDelete,
      destructive: true,
    );
    if (!ok) return false;
    await ref.read(deleteTaskProvider).call(id);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tasks = [
      for (final task in ref.watch(tasksProvider).value ?? const <Task>[])
        if (!_deleted.contains(task.id)) task,
    ];
    return AdaptiveScaffold(
      title: l10n.tasksTitle,
      primaryAction: AdaptiveAction(
        label: l10n.commonAdd,
        icon: AdaptiveIcons.add,
        onPressed: () => unawaited(context.push('/settings/tasks/new')),
      ),
      slivers: [
        // iOS can plan only 64 alarms ahead.
        if (ref.watch(alarmLimitProvider).value case final until?)
          SliverToBoxAdapter(
            child: AdaptiveSection(
              children: [
                AdaptiveSectionText(
                  l10n.tasksAlarmLimit(
                    ref.read(alarmPolicyProvider).maxCount,
                    formatMoment(context, until, ref.read(clockProvider).now()),
                  ),
                ),
              ],
            ),
          ),
        SliverToBoxAdapter(
          child: AdaptiveSection(
            children: [
              if (tasks.isEmpty) AdaptiveSectionText(l10n.tasksEmpty),
              for (final task in tasks)
                AdaptiveSwipeToDelete(
                  key: ValueKey(task.id),
                  label: l10n.commonDelete,
                  confirm: () => _confirmDelete(task),
                  onDeleted: () => setState(() => _deleted.add(task.id!)),
                  child: AdaptiveTile(
                    title: task.name,
                    subtitle: task.isActive
                        ? task.description
                        : l10n.tasksInactive,
                    leading: AdaptiveIconBadge(
                      task.completion.type.icon,
                      tone: task.isActive ? BadgeTone.accent : BadgeTone.muted,
                      semanticLabel: task.completion.type.label(l10n),
                    ),
                    trailingText: switch (task.points) {
                      final points? => l10n.pointsBadge(points),
                      null => null,
                    },
                    onTap: () =>
                        unawaited(context.push('/settings/tasks/${task.id}')),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
