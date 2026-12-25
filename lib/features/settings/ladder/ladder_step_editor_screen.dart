import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/application/use_cases/maintenance.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';

/// Creates or edits a ladder step.
class LadderStepEditorScreen extends ConsumerStatefulWidget {
  const LadderStepEditorScreen({this.step, super.key});

  /// `null` for a new step.
  final LadderStep? step;

  @override
  ConsumerState<LadderStepEditorScreen> createState() =>
      _LadderStepEditorScreenState();
}

class _LadderStepEditorScreenState
    extends ConsumerState<LadderStepEditorScreen> {
  late final _points = TextEditingController(
    text: '${widget.step?.points ?? ''}',
  );
  late final _name = TextEditingController(text: widget.step?.name);
  late final _description = TextEditingController(
    text: widget.step?.description,
  );
  SaveLadderStepError? _error;

  @override
  void dispose() {
    _points.dispose();
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final description = _description.text.trim();
    final error = await ref
        .read(saveLadderStepProvider)
        .call(
          LadderStep(
            id: widget.step?.id,
            points: int.tryParse(_points.text.trim()) ?? 0,
            name: _name.text.trim(),
            description: description.isEmpty ? null : description,
          ),
        );
    if (!mounted) return;
    if (error == null) {
      context.pop();
    } else {
      setState(() => _error = error);
    }
  }

  Future<void> _delete() async {
    final step = widget.step;
    final id = step?.id;
    if (step == null || id == null) return;
    final l10n = AppLocalizations.of(context);
    final ok = await showAdaptiveConfirm(
      context,
      title: l10n.ladderStepDeleteConfirm(step.name),
      confirmLabel: l10n.commonDelete,
      destructive: true,
    );
    if (!ok) return;
    await ref.read(deleteLadderStepProvider).call(id);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final points = int.tryParse(_points.text.trim()) ?? 0;
    return AdaptiveScaffold(
      title: widget.step == null ? l10n.ladderStepNew : l10n.ladderStepEdit,
      largeTitle: false,
      leadingAction: AdaptiveAction(
        label: l10n.commonCancel,
        onPressed: () => context.pop(),
      ),
      actions: [AdaptiveAction(label: l10n.commonSave, onPressed: _save)],
      slivers: [
        SliverList.list(
          children: [
            AdaptiveSection(
              children: [
                AdaptiveTextFieldTile(
                  label: l10n.ladderStepName,
                  controller: _name,
                  autofocus: widget.step == null,
                  error: _error == SaveLadderStepError.nameRequired
                      ? l10n.commonRequired
                      : null,
                ),
                AdaptiveTextFieldTile(
                  label: l10n.ladderStepPoints,
                  controller: _points,
                  keyboardType: TextInputType.number,
                  error: switch (_error) {
                    SaveLadderStepError.invalidPoints =>
                      l10n.ladderStepInvalidPoints,
                    SaveLadderStepError.duplicatePoints =>
                      l10n.ladderStepDuplicate(points),
                    _ => null,
                  },
                ),
                AdaptiveTextFieldTile(
                  label:
                      '${l10n.ladderStepDescription} '
                      '(${l10n.commonOptional.toLowerCase()})',
                  controller: _description,
                  maxLines: 3,
                  maxLength: LadderStep.maxDescriptionLength,
                  error: _error == SaveLadderStepError.descriptionTooLong
                      ? l10n.ladderStepDescriptionTooLong(
                          LadderStep.maxDescriptionLength,
                        )
                      : null,
                ),
              ],
            ),
            if (widget.step != null)
              AdaptiveSection(
                children: [
                  AdaptiveTile(
                    title: l10n.commonDelete,
                    destructive: true,
                    showChevron: false,
                    onTap: _delete,
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
