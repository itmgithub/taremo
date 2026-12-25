import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/features/settings/tasks/schedule_draft.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/widgets/formatting.dart';

/// Schedule editor: a preview of the next moments.
class ScheduleNextTimes extends ConsumerWidget {
  const ScheduleNextTimes({required this.draft, super.key});

  final ScheduleDraft draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final schedule = draft.toSchedule();
    final now = ref.read(clockProvider).now();
    final location = ref.read(locationProvider)();
    final next = <DateTime>[];
    if (schedule != null) {
      var cursor = now;
      while (next.length < 5) {
        final n = schedule.nextAfter(cursor, location);
        if (n == null) break;
        next.add(n);
        cursor = n;
      }
    }
    return AdaptiveSection(
      header: l10n.scheduleNextTimes,
      children: [
        if (next.isEmpty) AdaptiveSectionText(l10n.scheduleNoNextTimes),
        for (final n in next)
          AdaptiveTile(title: formatMoment(context, n, now)),
      ],
    );
  }
}
