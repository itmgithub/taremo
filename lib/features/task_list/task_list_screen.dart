import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/features/task_list/task_list_controller.dart';
import 'package:taremo/features/task_list/widgets/points_header.dart';
import 'package:taremo/features/task_list/widgets/task_row.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';
import 'package:taremo/ui/adaptive/platform.dart';

/// Home screen: the tasks to do, in order of when they are due.
class TaskListScreen extends ConsumerWidget {
  const TaskListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final items = ref.watch(homeItemsProvider);

    return AdaptiveScaffold(
      title: l10n.taskListTitle,
      primaryAction: AdaptiveAction(
        label: l10n.taskListScan,
        icon: AdaptiveIcons.scan,
        onPressed: () => unawaited(context.push('/scan')),
      ),
      actions: [
        AdaptiveAction(
          label: l10n.taskListHistory,
          icon: AdaptiveIcons.history,
          onPressed: () => unawaited(context.push('/history')),
        ),
        AdaptiveAction(
          label: l10n.taskListSettings,
          icon: AdaptiveIcons.settings,
          onPressed: () => unawaited(context.push('/settings')),
        ),
      ],
      slivers: [
        const SliverToBoxAdapter(child: PointsHeader()),
        ...switch (items) {
          AsyncData(:final value) when value.isEmpty => [
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyState(l10n: l10n),
            ),
          ],
          AsyncData(:final value) => [
            if (value.any((i) => i.isDue))
              _section(l10n.taskListDue, value.where((i) => i.isDue)),
            if (value.any((i) => !i.isDue))
              _section(l10n.taskListUpcoming, value.where((i) => !i.isDue)),
          ],
          _ => [
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: AdaptiveProgress()),
            ),
          ],
        },
      ],
    );
  }

  Widget _section(String header, Iterable<HomeItem> items) =>
      SliverToBoxAdapter(
        child: AdaptiveSection(
          header: header,
          children: [for (final item in items) TaskRow(item: item)],
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final secondary = backgroundTextColor(context);
    final titleStyle = isCupertino
        ? CupertinoTheme.of(context).textTheme.navTitleTextStyle
        : Theme.of(context).textTheme.titleLarge;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accentColor(context).withValues(alpha: 0.14),
            ),
            child: Icon(
              AdaptiveIcons.tasks,
              size: 44,
              color: accentColor(context),
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.taskListEmptyTitle, style: titleStyle),
          const SizedBox(height: 8),
          Text(
            l10n.taskListEmptyBody,
            textAlign: TextAlign.center,
            style: TextStyle(color: secondary),
          ),
        ],
      ),
    );
  }
}
