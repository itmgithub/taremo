import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/platform.dart';

/// A group of rows, like a section in the system Settings app: an inset
/// group on iOS, a card of separate rows on Android.
class AdaptiveSection extends StatelessWidget {
  const AdaptiveSection({
    required this.children,
    this.header,
    this.footer,
    super.key,
  });

  final String? header;
  final String? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final header = this.header;
    final footer = this.footer;
    if (isCupertino) {
      final color = backgroundTextColor(context);
      return CupertinoListSection.insetGrouped(
        header: header == null
            ? null
            : Text(
                header,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
        footer: footer == null
            ? null
            : Text(footer, style: TextStyle(fontSize: 13, color: color)),
        children: children.isEmpty ? [const SizedBox.shrink()] : children,
      );
    }
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 8, 32, 8),
              child: Text(
                header,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          for (final (index, child) in children.indexed)
            Padding(
              padding: EdgeInsets.fromLTRB(16, index == 0 ? 0 : 2, 16, 0),
              child: Material(
                // One step lighter in dark mode, where the steps are closer.
                color: theme.brightness == Brightness.dark
                    ? theme.colorScheme.surfaceContainerHigh
                    : theme.colorScheme.surfaceContainer,
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(index == 0 ? 20 : 4),
                  bottom: Radius.circular(
                    index == children.length - 1 ? 20 : 4,
                  ),
                ),
                // Full width, also for narrow content such as chips.
                child: SizedBox(width: double.infinity, child: child),
              ),
            ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 8, 32, 8),
              child: Text(
                footer,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// iOS: the padding of a row. Rows without an icon line up with text fields;
/// rows with several lines get some air above and below.
EdgeInsetsGeometry _cupertinoRowPadding({
  required bool hasLeading,
  String? subtitle,
}) {
  final severalLines = subtitle?.contains('\n') ?? false;
  final vertical = hasLeading && !severalLines ? 0.0 : 10.0;
  return EdgeInsetsDirectional.fromSTEB(
    hasLeading ? 14 : 20,
    vertical,
    14,
    vertical,
  );
}

/// One row in an [AdaptiveSection] or list.
class AdaptiveTile extends StatelessWidget {
  const AdaptiveTile({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.trailingText,
    this.onTap,
    this.showChevron,
    this.destructive = false,
    this.muted = false,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;

  /// A short value on the right, such as the selected language.
  final String? trailingText;
  final VoidCallback? onTap;

  /// Defaults to `true` when [onTap] is set (iOS only).
  final bool? showChevron;
  final bool destructive;

  /// Shows the title in the secondary text colour, for rows that are only
  /// informative (e.g. ignored scans in the history).
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final trailingText = this.trailingText;
    if (isCupertino) {
      final color = destructive
          ? CupertinoColors.destructiveRed.resolveFrom(context)
          : muted
          ? CupertinoColors.secondaryLabel.resolveFrom(context)
          : null;
      final chevron = showChevron ?? onTap != null;
      return CupertinoListTile.notched(
        padding: _cupertinoRowPadding(
          hasLeading: leading != null,
          subtitle: subtitle,
        ),
        title: Text(
          title,
          style: color == null ? null : TextStyle(color: color),
        ),
        subtitle: subtitle == null ? null : Text(subtitle, maxLines: 3),
        leading: leading,
        additionalInfo: trailingText == null ? null : Text(trailingText),
        trailing:
            trailing ?? (chevron ? const CupertinoListTileChevron() : null),
        onTap: onTap,
      );
    }
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      title: Text(
        title,
        style: destructive
            ? TextStyle(color: colors.error)
            : muted
            ? TextStyle(color: colors.onSurfaceVariant)
            : null,
      ),
      subtitle: subtitle == null ? null : Text(subtitle),
      leading: leading,
      trailing:
          trailing ??
          (trailingText == null
              ? null
              : Text(
                  trailingText,
                  style: TextStyle(color: colors.onSurfaceVariant),
                )),
      onTap: onTap,
    );
  }
}

/// A row with a switch.
class AdaptiveSwitchTile extends StatelessWidget {
  const AdaptiveSwitchTile({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final onChanged = this.onChanged;
    if (isCupertino) {
      // One element for VoiceOver, like a row in the Settings app: the
      // switch is announced with its title.
      return MergeSemantics(
        child: CupertinoListTile.notched(
          padding: _cupertinoRowPadding(hasLeading: false),
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle, maxLines: 3),
          trailing: CupertinoSwitch(value: value, onChanged: onChanged),
          onTap: onChanged == null ? null : () => onChanged(!value),
        ),
      );
    }
    return SwitchListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }
}

/// A text input row.
class AdaptiveTextFieldTile extends StatelessWidget {
  const AdaptiveTextFieldTile({
    required this.label,
    required this.controller,
    this.helper,
    this.error,
    this.keyboardType,
    this.obscureText = false,
    this.maxLines = 1,
    this.maxLength,
    this.autofocus = false,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.autocorrect = true,
    this.textCapitalization = TextCapitalization.sentences,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final String? helper;
  final String? error;
  final TextInputType? keyboardType;
  final bool obscureText;
  final int? maxLines;

  /// Limits the input to this many characters. Android shows a counter, as
  /// the system apps do; iOS just stops accepting input.
  final int? maxLength;
  final bool autofocus;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Off for codes, which must stay exactly as typed.
  final bool autocorrect;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    if (isCupertino) {
      final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
      final red = CupertinoColors.destructiveRed.resolveFrom(context);
      // The field fills the row's height (44 pt), so tapping anywhere in the
      // row starts typing, as in the Settings app.
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: CupertinoTextField.borderless(
                    controller: controller,
                    placeholder: label,
                    keyboardType: keyboardType,
                    obscureText: obscureText,
                    maxLines: obscureText ? 1 : maxLines,
                    maxLength: maxLength,
                    minLines: 1,
                    autofocus: autofocus,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    autocorrect: autocorrect,
                    enableSuggestions: autocorrect,
                    textCapitalization: textCapitalization,
                    padding: const EdgeInsets.symmetric(vertical: 13.5),
                  ),
                ),
                ?suffix,
              ],
            ),
            if (error case final error?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(error, style: TextStyle(color: red, fontSize: 13)),
              )
            else if (helper case final helper?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  helper,
                  style: TextStyle(color: secondary, fontSize: 13),
                ),
              ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        maxLines: obscureText ? 1 : maxLines,
        maxLength: maxLength,
        minLines: 1,
        autofocus: autofocus,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        autocorrect: autocorrect,
        enableSuggestions: autocorrect,
        textCapitalization: textCapitalization,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          helperMaxLines: 3,
          errorText: error,
          border: const OutlineInputBorder(),
          suffixIcon: suffix,
        ),
      ),
    );
  }
}

/// Plain text inside a section, e.g. an explanation.
class AdaptiveSectionText extends StatelessWidget {
  const AdaptiveSectionText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = isCupertino
        ? TextStyle(
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
            fontSize: 15,
          )
        : Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Text(text, style: style),
    );
  }
}

/// Swipe a row to the left to delete it, like in the system apps' lists.
///
/// iOS: a red background with [label]; Android: the error colour with a
/// delete icon. [confirm] runs when the row is swiped away: ask for
/// confirmation there and delete; return `false` to put the row back.
/// [onDeleted] runs after the row has gone, and must remove it from the list
/// right away (a dismissed row may not be built again).
class AdaptiveSwipeToDelete extends StatelessWidget {
  const AdaptiveSwipeToDelete({
    required super.key,
    required this.label,
    required this.confirm,
    required this.onDeleted,
    required this.child,
  });

  final String label;
  final Future<bool> Function() confirm;
  final VoidCallback onDeleted;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final Widget background;
    if (isCupertino) {
      final red = CupertinoColors.destructiveRed.resolveFrom(context);
      background = ColoredBox(
        color: red,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 20),
            child: Text(
              label,
              style: const TextStyle(
                color: CupertinoColors.white,
                fontSize: 17,
              ),
            ),
          ),
        ),
      );
    } else {
      final colors = Theme.of(context).colorScheme;
      background = ColoredBox(
        color: colors.errorContainer,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 24),
            child: Icon(
              Icons.delete_outline,
              color: colors.onErrorContainer,
              semanticLabel: label,
            ),
          ),
        ),
      );
    }
    return Dismissible(
      key: key!,
      direction: DismissDirection.endToStart,
      background: background,
      confirmDismiss: (_) => confirm(),
      onDismissed: (_) => onDeleted(),
      child: child,
    );
  }
}
