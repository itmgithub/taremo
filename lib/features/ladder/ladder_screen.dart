import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_icon_badge.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';

/// The score ladder, read-only, lowest step first, with the current position
/// highlighted.
class LadderScreen extends ConsumerWidget {
  const LadderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress = ref.watch(ladderProgressProvider);
    return AdaptiveScaffold(
      title: l10n.ladderTitle,
      slivers: [
        SliverToBoxAdapter(
          child: AdaptiveSection(
            header: l10n.pointsTotal(progress.total),
            children: [
              if (progress.steps.isEmpty) AdaptiveSectionText(l10n.ladderEmpty),
              // Lowest first.
              for (final step in progress.steps)
                AdaptiveTile(
                  title: step.name,
                  subtitle: [
                    l10n.ladderPoints(step.points),
                    if (step.description case final description?
                        when description.isNotEmpty)
                      description,
                  ].join('\n'),
                  leading: AdaptiveIconBadge(
                    AdaptiveIcons.ladder,
                    tone: step.points <= progress.total
                        ? BadgeTone.accent
                        : BadgeTone.muted,
                  ),
                  // The current step stands out from the others reached.
                  trailingText: step.id == progress.current?.id
                      ? l10n.ladderCurrent
                      : step.points <= progress.total
                      ? l10n.ladderReached
                      : null,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
