import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/platform.dart';

/// Asks a yes/no question. Returns `true` when confirmed.
Future<bool> showAdaptiveConfirm(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String? message,
  bool destructive = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = isCupertino
      ? await showCupertinoDialog<bool>(
          context: context,
          builder: (context) => CupertinoAlertDialog(
            title: Text(title),
            content: message == null ? null : Text(message),
            actions: [
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.commonCancel),
              ),
              CupertinoDialogAction(
                isDestructiveAction: destructive,
                onPressed: () => Navigator.pop(context, true),
                child: Text(confirmLabel),
              ),
            ],
          ),
        )
      : await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: message == null ? null : Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.commonCancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: destructive
                    ? TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      )
                    : null,
                child: Text(confirmLabel),
              ),
            ],
          ),
        );
  return result ?? false;
}

/// Shows a message with a single OK button.
Future<void> showAdaptiveMessage(
  BuildContext context, {
  required String title,
  String? message,
  Widget? icon,
}) {
  final ok = AppLocalizations.of(context).commonOk;
  if (isCupertino) {
    return showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Column(
          children: [
            if (icon != null)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: icon),
            Text(title),
          ],
        ),
        content: message == null ? null : Text(message),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context),
            child: Text(ok),
          ),
        ],
      ),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: icon,
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(ok)),
      ],
    ),
  );
}

/// Lets the user pick one of [options]. Returns `null` when cancelled.
Future<T?> showAdaptiveChoice<T>(
  BuildContext context, {
  required String title,
  required List<(T, String)> options,
  T? selected,
}) {
  if (isCupertino) {
    return showCupertinoModalPopup<T>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          for (final (value, label) in options)
            CupertinoActionSheetAction(
              isDefaultAction: value == selected,
              onPressed: () => Navigator.pop(context, value),
              child: Text(label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(AppLocalizations.of(context).commonCancel),
        ),
      ),
    );
  }
  return showDialog<T>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        for (final (value, label) in options)
          ListTile(
            title: Text(label),
            trailing: value == selected
                ? Icon(
                    Icons.check,
                    color: Theme.of(context).colorScheme.primary,
                  )
                : null,
            onTap: () => Navigator.pop(context, value),
          ),
      ],
    ),
  );
}

/// Asks for a password. Returns `null` when cancelled.
Future<String?> showAdaptivePasswordPrompt(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? error,
}) => showAdaptiveTextPrompt(
  context,
  title: title,
  message: message,
  confirmLabel: confirmLabel,
  fieldLabel: AppLocalizations.of(context).lockPassword,
  error: error,
  obscureText: true,
);

/// Asks for a line of text. Returns `null` when cancelled.
Future<String?> showAdaptiveTextPrompt(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String fieldLabel,
  String? error,
  bool obscureText = false,
}) {
  final dialog = _TextPromptDialog(
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    fieldLabel: fieldLabel,
    error: error,
    obscureText: obscureText,
  );
  return isCupertino
      ? showCupertinoDialog<String>(context: context, builder: (_) => dialog)
      : showDialog<String>(context: context, builder: (_) => dialog);
}

/// The dialog of [showAdaptiveTextPrompt].
///
/// It owns its [TextEditingController]: the dialog stays on screen during its
/// exit animation after the result is returned, so the controller may only be
/// disposed together with the dialog itself.
class _TextPromptDialog extends StatefulWidget {
  const _TextPromptDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.fieldLabel,
    required this.error,
    required this.obscureText,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String fieldLabel;
  final String? error;
  final bool obscureText;

  @override
  State<_TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<_TextPromptDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _controller.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = widget.error;
    if (isCupertino) {
      return CupertinoAlertDialog(
        title: Text(widget.title),
        content: Column(
          children: [
            Text(widget.message),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  error,
                  style: TextStyle(
                    color: CupertinoColors.destructiveRed.resolveFrom(context),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            CupertinoTextField(
              controller: _controller,
              obscureText: widget.obscureText,
              autofocus: true,
              placeholder: widget.fieldLabel,
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.commonCancel),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: _submit,
            child: Text(widget.confirmLabel),
          ),
        ],
      );
    }
    return AlertDialog(
      icon: widget.obscureText ? const Icon(Icons.lock_outline) : null,
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.message),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            obscureText: widget.obscureText,
            autofocus: true,
            decoration: InputDecoration(
              labelText: widget.fieldLabel,
              errorText: error,
              errorMaxLines: 3,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}

/// Picks a date and time. Returns `null` when cancelled.
Future<DateTime?> showAdaptiveDateTimePicker(
  BuildContext context, {
  required DateTime initial,
  DateTime? minimum,
  bool dateOnly = false,
}) async {
  if (isCupertino) {
    var value = initial;
    final done = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => _CupertinoPickerSheet(
        child: CupertinoDatePicker(
          initialDateTime: initial,
          minimumDate: minimum,
          use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          mode: dateOnly
              ? CupertinoDatePickerMode.date
              : CupertinoDatePickerMode.dateAndTime,
          onDateTimeChanged: (v) => value = v,
        ),
      ),
    );
    return done == true ? value : null;
  }
  final date = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: minimum ?? DateTime(2000),
    lastDate: DateTime(2100),
  );
  if (date == null || dateOnly || !context.mounted) return date;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

/// Picks a time of day. Returns `null` when cancelled.
Future<(int hour, int minute)?> showAdaptiveTimePicker(
  BuildContext context, {
  required int hour,
  required int minute,
}) async {
  if (isCupertino) {
    var value = DateTime(2000, 1, 1, hour, minute);
    final done = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => _CupertinoPickerSheet(
        child: CupertinoDatePicker(
          initialDateTime: value,
          mode: CupertinoDatePickerMode.time,
          use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          onDateTimeChanged: (v) => value = v,
        ),
      ),
    );
    return done == true ? (value.hour, value.minute) : null;
  }
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: hour, minute: minute),
  );
  return time == null ? null : (time.hour, time.minute);
}

class _CupertinoPickerSheet extends StatelessWidget {
  const _CupertinoPickerSheet({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      height: 300,
      color: CupertinoColors.systemBackground.resolveFrom(context),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CupertinoButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(l10n.commonCancel),
                ),
                CupertinoButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(
                    l10n.commonDone,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// A short, non-blocking confirmation (SnackBar on Android, a small
/// banner on iOS).
void showAdaptiveToast(BuildContext context, String message) {
  if (!isCupertino) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    return;
  }
  unawaited(HapticFeedback.lightImpact());
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) =>
        _CupertinoToast(message: message, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _CupertinoToast extends StatefulWidget {
  const _CupertinoToast({required this.message, required this.onDone});

  final String message;
  final VoidCallback onDone;

  @override
  State<_CupertinoToast> createState() => _CupertinoToastState();
}

class _CupertinoToastState extends State<_CupertinoToast> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visible = true);
    });
    Future<void>.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 24,
      right: 24,
      bottom: MediaQuery.paddingOf(context).bottom + 32,
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: _visible ? 1 : 0,
          duration: const Duration(milliseconds: 250),
          onEnd: () {
            if (!_visible) widget.onDone();
          },
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: CupertinoColors.secondarySystemBackground
                    .resolveFrom(context)
                    .withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(blurRadius: 16, color: Color(0x33000000)),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: CupertinoTheme.of(context).textTheme.textStyle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
