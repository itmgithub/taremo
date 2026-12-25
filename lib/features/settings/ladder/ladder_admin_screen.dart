import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_icon_badge.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';

/// Settings → Score ladder: steps from low to high (protected).
class LadderAdminScreen extends ConsumerWidget {
  const LadderAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final steps = ref.watch(ladderStepsProvider).value ?? const <LadderStep>[];
    return AdaptiveScaffold(
      title: l10n.ladderTitle,
      primaryAction: AdaptiveAction(
        label: l10n.commonAdd,
        icon: AdaptiveIcons.add,
        onPressed: () => unawaited(context.push('/settings/ladder/new')),
      ),
      slivers: [
        SliverToBoxAdapter(
          child: AdaptiveSection(
            children: [
              if (steps.isEmpty) AdaptiveSectionText(l10n.ladderEmpty),
              for (final step in steps)
                AdaptiveTile(
                  title: step.name,
                  subtitle: step.description,
                  leading: AdaptiveIconBadge(AdaptiveIcons.ladder),
                  trailingText: l10n.ladderPoints(step.points),
                  onTap: () => unawaited(
                    context.push('/settings/ladder/${step.id}', extra: step),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
