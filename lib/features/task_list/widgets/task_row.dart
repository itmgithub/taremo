import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/features/completion/task_type_ui.dart';
import 'package:taremo/features/task_list/task_list_controller.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_icon_badge.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/widgets/formatting.dart';

/// A task on the home screen. Tapping it opens the screen that
/// completes it.
class TaskRow extends ConsumerWidget {
  const TaskRow({required this.item, super.key});

  final HomeItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider).now();
    final task = item.task;
    final secondary = secondaryTextColor(context);
    final when = formatMoment(context, item.at, now);
    final points = task.points;
    final window = task.pointsWindowMinutes;
    final lateAt = item.lateAt;
    final type = task.completion.type;

    final badges = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (task.isRecurring)
          Icon(
            AdaptiveIcons.repeat,
            size: 16,
            color: secondary,
            semanticLabel: l10n.taskListRepeats,
          ),
        if (points != null) ...[
          const SizedBox(width: 6),
          Text(
            l10n.pointsBadge(points),
            style: TextStyle(
              color: accentColor(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (points != null && window != null) ...[
          const SizedBox(width: 2),
          Icon(
            AdaptiveIcons.timer,
            size: 16,
            color: secondary,
            semanticLabel: l10n.taskListTimeLimit(window),
          ),
        ],
      ],
    );

    // With large text (accessibility sizes) the time moves below the name,
    // as in the system apps, so the row's right side stays one line high.
    final largeText = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    final subtitle = [
      ?task.description,
      if (largeText) when,
      if (lateAt != null)
        l10n.taskListDueBy(formatMoment(context, lateAt, now)),
    ];

    return AdaptiveTile(
      title: task.name,
      subtitle: subtitle.isEmpty ? null : subtitle.join('\n'),
      leading: AdaptiveIconBadge(
        type.icon,
        tone: item.isDue ? BadgeTone.attention : BadgeTone.accent,
        semanticLabel: type.label(l10n),
      ),
      trailing: largeText
          ? badges
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  when,
                  style: TextStyle(
                    color: item.isDue ? attentionColor(context) : secondary,
                    fontWeight: item.isDue ? FontWeight.w600 : null,
                  ),
                ),
                badges,
              ],
            ),
      onTap: () => unawaited(context.push('/task/${task.id}/complete')),
    );
  }
}
