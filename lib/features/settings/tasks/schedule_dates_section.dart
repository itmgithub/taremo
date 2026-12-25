import 'package:material_ui/material_ui.dart';
import 'package:taremo/features/settings/tasks/schedule_draft.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/widgets/formatting.dart';

/// Schedule editor: when a recurring schedule starts and ends.
class ScheduleDatesSection extends StatelessWidget {
  const ScheduleDatesSection({
    required this.draft,
    required this.onChanged,
    super.key,
  });

  final ScheduleDraft draft;
  final ValueChanged<ScheduleDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AdaptiveSection(
      children: [
        AdaptiveTile(
          title: l10n.scheduleStarts,
          trailingText: formatDate(context, draft.startsOn),
          onTap: () async {
            final picked = await showAdaptiveDateTimePicker(
              context,
              initial: draft.startsOn,
              dateOnly: true,
            );
            if (picked != null) {
              onChanged(draft.copyWith(startsOn: DateUtils.dateOnly(picked)));
            }
          },
        ),
        AdaptiveTile(
          title: l10n.scheduleEnds,
          trailingText: switch (draft.endsOn) {
            final endsOn? => formatDate(context, endsOn),
            null => l10n.scheduleNoEnd,
          },
          onTap: () async {
            final choice = await showAdaptiveChoice<bool>(
              context,
              title: l10n.scheduleEnds,
              options: [
                (false, l10n.scheduleNoEnd),
                (true, l10n.scheduleEndDate),
              ],
              selected: draft.endsOn != null,
            );
            if (choice == null || !context.mounted) return;
            if (!choice) {
              onChanged(draft.copyWith(endsOn: () => null));
              return;
            }
            final picked = await showAdaptiveDateTimePicker(
              context,
              initial:
                  draft.endsOn ?? draft.startsOn.add(const Duration(days: 30)),
              minimum: draft.startsOn,
              dateOnly: true,
            );
            if (picked != null) {
              onChanged(
                draft.copyWith(endsOn: () => DateUtils.dateOnly(picked)),
              );
            }
          },
        ),
      ],
    );
  }
}
