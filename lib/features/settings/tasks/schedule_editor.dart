import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/features/settings/tasks/choice_tile.dart';
import 'package:taremo/features/settings/tasks/schedule_dates_section.dart';
import 'package:taremo/features/settings/tasks/schedule_day_chips.dart';
import 'package:taremo/features/settings/tasks/schedule_draft.dart';
import 'package:taremo/features/settings/tasks/schedule_interval_tiles.dart';
import 'package:taremo/features/settings/tasks/schedule_next_times.dart';
import 'package:taremo/features/settings/tasks/schedule_time_tile.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/widgets/formatting.dart';

/// Edits a [ScheduleDraft]: once, daily, interval, weekly, monthly or a raw
/// cron expression, with a preview of the next moments.
class ScheduleEditor extends ConsumerStatefulWidget {
  const ScheduleEditor({
    required this.draft,
    required this.onChanged,
    this.error,
    super.key,
  });

  final ScheduleDraft draft;
  final ValueChanged<ScheduleDraft> onChanged;
  final String? error;

  @override
  ConsumerState<ScheduleEditor> createState() => _ScheduleEditorState();
}

class _ScheduleEditorState extends ConsumerState<ScheduleEditor> {
  late final TextEditingController _cron = TextEditingController(
    text: widget.draft.cron,
  );

  @override
  void dispose() {
    _cron.dispose();
    super.dispose();
  }

  ScheduleDraft get _d => widget.draft;

  void _set(ScheduleDraft d) => widget.onChanged(d);

  String _kindLabel(AppLocalizations l10n, ScheduleKind kind) => switch (kind) {
    ScheduleKind.once => l10n.scheduleOnce,
    ScheduleKind.daily => l10n.scheduleDaily,
    ScheduleKind.interval => l10n.scheduleInterval,
    ScheduleKind.weekly => l10n.scheduleWeekly,
    ScheduleKind.monthly => l10n.scheduleMonthly,
    ScheduleKind.advanced => l10n.scheduleAdvanced,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final recurring = _d.kind != ScheduleKind.once;
    final usesTimes = const {
      ScheduleKind.daily,
      ScheduleKind.weekly,
      ScheduleKind.monthly,
    }.contains(_d.kind);

    return Column(
      children: [
        AdaptiveSection(
          header: l10n.taskEditorSectionSchedule,
          footer: widget.error,
          children: [
            ChoiceTile(
              title: l10n.taskEditorRepeat,
              options: ScheduleKind.values,
              selected: _d.kind,
              label: (kind) => _kindLabel(l10n, kind),
              onChanged: (kind) => _set(_d.copyWith(kind: kind)),
            ),
            if (_d.kind == ScheduleKind.once)
              AdaptiveTile(
                title: l10n.scheduleDateTime,
                trailingText: formatMoment(
                  context,
                  _d.onceAt.toUtc(),
                  ref.read(clockProvider).now(),
                ),
                onTap: () async {
                  final picked = await showAdaptiveDateTimePicker(
                    context,
                    initial: _d.onceAt,
                  );
                  if (picked != null) _set(_d.copyWith(onceAt: picked));
                },
              ),
            if (_d.kind == ScheduleKind.interval) ...[
              ScheduleEveryTile(draft: _d, onChanged: _set),
              ScheduleHourTile(draft: _d, from: true, onChanged: _set),
              ScheduleHourTile(draft: _d, from: false, onChanged: _set),
            ],
            if (_d.kind == ScheduleKind.weekly)
              ScheduleWeekdays(draft: _d, onChanged: _set),
            if (_d.kind == ScheduleKind.monthly)
              ScheduleMonthDays(draft: _d, onChanged: _set),
            if (usesTimes) ...[
              for (var i = 0; i < _d.times.length; i++)
                ScheduleTimeTile(draft: _d, index: i, onChanged: _set),
              ScheduleTimeTile.add(draft: _d, onChanged: _set),
            ],
            if (_d.kind == ScheduleKind.advanced)
              AdaptiveTextFieldTile(
                label: l10n.scheduleCron,
                controller: _cron,
                helper: l10n.scheduleCronHint,
                maxLines: 4,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.none,
                error: _d.preset?.isValid ?? true
                    ? null
                    : l10n.scheduleCronInvalid,
                onChanged: (text) => _set(_d.copyWith(cron: text)),
              ),
          ],
        ),
        if (recurring) ScheduleDatesSection(draft: _d, onChanged: _set),
        ScheduleNextTimes(draft: _d),
      ],
    );
  }
}
