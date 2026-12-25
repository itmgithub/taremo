import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/ui/adaptive/platform.dart';

/// A prominent (filled) or plain button.
class AdaptiveButton extends StatelessWidget {
  const AdaptiveButton({
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final child = icon == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20),
              const SizedBox(width: 8),
              Text(label),
            ],
          );
    if (isCupertino) {
      return filled
          ? CupertinoButton.filled(onPressed: onPressed, child: child)
          : CupertinoButton(onPressed: onPressed, child: child);
    }
    return filled
        ? FilledButton(onPressed: onPressed, child: child)
        : TextButton(onPressed: onPressed, child: child);
  }
}

/// A segmented control (filters, small option sets).
class AdaptiveSegmented<T extends Object> extends StatelessWidget {
  const AdaptiveSegmented({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<(T, String)> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    if (isCupertino) {
      return CupertinoSlidingSegmentedControl<T>(
        groupValue: selected,
        children: {
          for (final (value, label) in segments)
            value: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(label),
            ),
        },
        onValueChanged: (value) {
          if (value != null) onChanged(value);
        },
      );
    }
    return SegmentedButton<T>(
      showSelectedIcon: false,
      segments: [
        for (final (value, label) in segments)
          ButtonSegment(value: value, label: Text(label)),
      ],
      selected: {selected},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

/// A selectable chip (e.g. weekdays). Toggles on tap.
class AdaptiveToggleChip extends StatelessWidget {
  const AdaptiveToggleChip({
    required this.label,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    if (!isCupertino) {
      return FilterChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: onChanged,
      );
    }
    final theme = CupertinoTheme.of(context);
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(40, 36),
      onPressed: () => onChanged(!selected),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? theme.primaryColor
              : CupertinoColors.tertiarySystemFill.resolveFrom(context),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            color: selected
                ? theme.primaryContrastingColor
                : CupertinoColors.label.resolveFrom(context),
          ),
        ),
      ),
    );
  }
}

/// A button with only an icon, inside a row.
class AdaptiveIconButton extends StatelessWidget {
  const AdaptiveIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final IconData icon;

  /// For screen readers; Android also shows it as a tooltip.
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (isCupertino) {
      return CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        child: Icon(icon, semanticLabel: label),
      );
    }
    return IconButton(onPressed: onPressed, icon: Icon(icon), tooltip: label);
  }
}

/// A spinner.
class AdaptiveProgress extends StatelessWidget {
  const AdaptiveProgress({super.key});

  @override
  Widget build(BuildContext context) => isCupertino
      ? const CupertinoActivityIndicator()
      : const CircularProgressIndicator();
}

/// Secondary text colour for the current platform.
Color secondaryTextColor(BuildContext context) => isCupertino
    ? CupertinoColors.secondaryLabel.resolveFrom(context)
    : Theme.of(context).colorScheme.onSurfaceVariant;

/// Secondary text directly on the background of a screen, outside a row. On
/// iOS darker than [secondaryTextColor], which is hard to read on that grey.
Color backgroundTextColor(BuildContext context) => isCupertino
    ? CupertinoColors.label.resolveFrom(context).withValues(alpha: 0.7)
    : Theme.of(context).colorScheme.onSurfaceVariant;

/// Accent colour for the current platform.
Color accentColor(BuildContext context) => isCupertino
    ? CupertinoTheme.of(context).primaryColor
    : Theme.of(context).colorScheme.primary;

/// For what needs attention now, without being an error: a task that is due.
/// Amber on both platforms, dark enough to read as text.
Color attentionColor(BuildContext context) {
  final brightness = isCupertino
      ? CupertinoTheme.brightnessOf(context)
      : Theme.of(context).brightness;
  return brightness == Brightness.dark
      ? const Color(0xFFFFB95C)
      : const Color(0xFF8F4E00);
}

/// Colour of destructive actions for the current platform.
Color destructiveColor(BuildContext context) => isCupertino
    ? CupertinoColors.destructiveRed.resolveFrom(context)
    : Theme.of(context).colorScheme.error;

/// Warning colour (missed, a missing permission) for the current platform.
Color warningColor(BuildContext context) => isCupertino
    ? CupertinoColors.systemOrange.resolveFrom(context)
    : Theme.of(context).colorScheme.error;

/// Body text style for the current platform.
///
/// The Cupertino style has `inherit: false`; such a style must also set a
/// text baseline, or widgets like `SelectableText` assert.
TextStyle bodyStyle(BuildContext context) => isCupertino
    ? CupertinoTheme.of(context).textTheme.textStyle
          .copyWith(textBaseline: TextBaseline.alphabetic)
    : Theme.of(context).textTheme.bodyLarge ?? const TextStyle();
