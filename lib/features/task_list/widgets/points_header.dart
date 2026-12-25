import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/platform.dart';

/// Points total and next ladder step; only shown once points have been
/// earned.
class PointsHeader extends ConsumerWidget {
  const PointsHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress = ref.watch(ladderProgressProvider);
    if (progress.total <= 0) return const SizedBox.shrink();

    final next = progress.next;
    final current = progress.current;
    final String? detail;
    if (next != null) {
      detail = l10n.pointsNextStep(next.name, next.points);
    } else if (progress.isAtTop && current != null) {
      detail = l10n.pointsTopReached(current.name);
    } else {
      detail = null;
    }

    // iOS: the green gradient of the app icon, the same in light and dark
    // mode. Android: the colours of the (dynamic) Material theme.
    final colors = Theme.of(context).colorScheme;
    final foreground = isCupertino
        ? CupertinoColors.white
        : colors.onPrimaryContainer;
    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(isCupertino ? 16 : 24),
      color: isCupertino ? null : colors.primaryContainer,
      gradient: isCupertino
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF257868), Color(0xFF17493E)],
            )
          : null,
    );
    final titleStyle =
        (isCupertino
                ? CupertinoTheme.of(context).textTheme.navLargeTitleTextStyle
                      .copyWith(fontSize: 28)
                : Theme.of(context).textTheme.headlineSmall ??
                      const TextStyle())
            .copyWith(color: foreground, fontWeight: FontWeight.w700);
    final fraction = progress.fractionToNext;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Semantics(
        button: progress.hasLadder,
        child: GestureDetector(
          onTap: progress.hasLadder
              ? () => unawaited(context.push('/ladder'))
              : null,
          child: DecoratedBox(
            decoration: decoration,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(AdaptiveIcons.ladder, color: foreground, size: 32),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.pointsTotal(progress.total),
                              style: titleStyle,
                            ),
                            if (detail != null)
                              Text(detail, style: TextStyle(color: foreground)),
                          ],
                        ),
                      ),
                      if (progress.hasLadder)
                        Icon(
                          isCupertino
                              ? CupertinoIcons.chevron_forward
                              : Icons.chevron_right,
                          color: foreground,
                        ),
                    ],
                  ),
                  if (fraction != null) ...[
                    const SizedBox(height: 16),
                    _ProgressBar(fraction: fraction, color: foreground),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The way to the next step. Only decoration: the text above it says the same
/// to screen readers.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: ColoredBox(
      color: color.withValues(alpha: 0.25),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: fraction,
          child: SizedBox(height: 6, child: ColoredBox(color: color)),
        ),
      ),
    ),
  );
}
