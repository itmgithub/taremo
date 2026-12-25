import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/scan_event.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_icon_badge.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';
import 'package:taremo/ui/widgets/formatting.dart';

enum HistoryFilter { all, completed, missed }

/// One line in the history: an occurrence or an ignored scan.
sealed class _Entry {
  DateTime get sortKey;
}

class _OccurrenceEntry extends _Entry {
  _OccurrenceEntry(this.occurrence);

  final Occurrence occurrence;

  @override
  DateTime get sortKey => occurrence.scheduledAt;
}

class _ScanEntry extends _Entry {
  _ScanEntry(this.event);

  final ScanEvent event;

  @override
  DateTime get sortKey => event.scannedAt;
}

/// Completed and missed tasks, with scheduled and actual times.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  HistoryFilter _filter = HistoryFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final occurrences =
        ref.watch(historyOccurrencesProvider).value ?? const <Occurrence>[];
    final scans = ref.watch(scanEventsProvider).value ?? const <ScanEvent>[];

    final entries = <_Entry>[
      for (final o in occurrences)
        if (_filter == HistoryFilter.all ||
            (_filter == HistoryFilter.completed &&
                o.status == OccurrenceStatus.done) ||
            (_filter == HistoryFilter.missed &&
                o.status == OccurrenceStatus.missed))
          _OccurrenceEntry(o),
      if (_filter == HistoryFilter.all)
        for (final s in scans) _ScanEntry(s),
    ]..sort((a, b) => b.sortKey.compareTo(a.sortKey));

    // Group by local day, newest first.
    final groups = <DateTime, List<_Entry>>{};
    for (final e in entries) {
      groups
          .putIfAbsent(DateUtils.dateOnly(e.sortKey.toLocal()), () => [])
          .add(e);
    }

    return AdaptiveScaffold(
      title: l10n.historyTitle,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Center(
              child: AdaptiveSegmented<HistoryFilter>(
                segments: [
                  (HistoryFilter.all, l10n.historyFilterAll),
                  (HistoryFilter.completed, l10n.historyFilterCompleted),
                  (HistoryFilter.missed, l10n.historyFilterMissed),
                ],
                selected: _filter,
                onChanged: (f) => setState(() => _filter = f),
              ),
            ),
          ),
        ),
        if (entries.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(
                l10n.historyEmpty,
                style: TextStyle(color: backgroundTextColor(context)),
              ),
            ),
          )
        else
          SliverList.list(
            children: [
              for (final MapEntry(key: day, value: items) in groups.entries)
                AdaptiveSection(
                  header: formatDay(context, day),
                  children: [for (final e in items) _row(context, l10n, e)],
                ),
            ],
          ),
      ],
    );
  }

  Widget _row(BuildContext context, AppLocalizations l10n, _Entry entry) {
    switch (entry) {
      case _OccurrenceEntry(:final occurrence):
        final done = occurrence.status == OccurrenceStatus.done;
        final completedAt = occurrence.completedAt;
        final lines = [
          l10n.historyScheduled(
            formatTime(context, occurrence.scheduledAt.toLocal()),
          ),
          if (done && completedAt != null)
            l10n.historyCompletedAt(
              formatOnDayOf(context, completedAt, occurrence.scheduledAt),
            )
          else
            l10n.historyNotDone,
        ];
        return AdaptiveTile(
          title: occurrence.taskName,
          subtitle: lines.join('\n'),
          leading: AdaptiveIconBadge(
            done ? AdaptiveIcons.check : AdaptiveIcons.missed,
            tone: done ? BadgeTone.accent : BadgeTone.warning,
          ),
          trailing: occurrence.pointsAwarded > 0
              ? Text(
                  l10n.pointsBadge(occurrence.pointsAwarded),
                  style: TextStyle(
                    color: accentColor(context),
                    fontWeight: FontWeight.w600,
                  ),
                )
              : null,
        );
      case _ScanEntry(:final event):
        final time = formatTime(context, event.scannedAt.toLocal());
        final related = event.relatedAt;
        return AdaptiveTile(
          title: event.taskName,
          subtitle: [
            if (event.reason == IgnoredScanReason.tooEarly)
              l10n.historyScanTooEarly(time)
            else
              l10n.historyScanExpired(time),
            if (related != null)
              l10n.historyScheduled(
                formatOnDayOf(context, related, event.scannedAt),
              ),
          ].join('\n'),
          leading: AdaptiveIconBadge(
            AdaptiveIcons.ignored,
            tone: BadgeTone.muted,
          ),
          // Ignored scans are shown in grey.
          muted: true,
        );
    }
  }
}
