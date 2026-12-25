import 'package:flutter/widgets.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:taremo/features/settings/tasks/schedule_draft.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';
import 'package:taremo/ui/adaptive/adaptive_icon_badge.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/widgets/formatting.dart';

/// Schedule editor: one time of day, or the row that adds one.
class ScheduleTimeTile extends StatelessWidget {
  /// The time at [index]: tap to change it.
  const ScheduleTimeTile({
    required this.draft,
    required int this.index,
    required this.onChanged,
    super.key,
  });

  /// The row that adds a time.
  const ScheduleTimeTile.add({
    required this.draft,
    required this.onChanged,
    super.key,
  }) : index = null;

  final ScheduleDraft draft;
  final int? index;
  final ValueChanged<ScheduleDraft> onChanged;

  Future<void> _pickTime(BuildContext context) async {
    final index = this.index;
    final current = index == null ? const ClockTime(8, 0) : draft.times[index];
    final picked = await showAdaptiveTimePicker(
      context,
      hour: current.hour,
      minute: current.minute,
    );
    if (picked == null) return;
    final time = ClockTime(picked.$1, picked.$2);
    final times = [...draft.times];
    if (index == null) {
      times.add(time);
    } else {
      times[index] = time;
    }
    times.sort();
    onChanged(draft.copyWith(times: times.toSet().toList()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final index = this.index;
    if (index == null) {
      return AdaptiveTile(
        title: l10n.scheduleAddTime,
        leading: AdaptiveIconBadge(AdaptiveIcons.add),
        showChevron: false,
        onTap: () => _pickTime(context),
      );
    }
    final time = draft.times[index];
    return AdaptiveTile(
      title: formatTime(context, DateTime(2000, 1, 1, time.hour, time.minute)),
      leading: AdaptiveIconBadge(AdaptiveIcons.timer),
      onTap: () => _pickTime(context),
      // At least one time stays.
      trailing: draft.times.length > 1
          ? AdaptiveIconButton(
              icon: AdaptiveIcons.delete,
              label: l10n.commonDelete,
              onPressed: () => onChanged(
                draft.copyWith(times: [...draft.times]..removeAt(index)),
              ),
            )
          : null,
    );
  }
}
