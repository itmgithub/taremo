import 'package:flutter/widgets.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';

/// A row that shows the chosen value and lets the user pick another.
class ChoiceTile<T extends Object> extends StatelessWidget {
  const ChoiceTile({
    required this.title,
    required this.options,
    required this.selected,
    required this.label,
    required this.onChanged,
    super.key,
  });

  final String title;
  final List<T> options;
  final T selected;
  final String Function(T) label;

  /// Called only when another value is picked.
  final void Function(T) onChanged;

  @override
  Widget build(BuildContext context) => AdaptiveTile(
    title: title,
    trailingText: label(selected),
    onTap: () async {
      final choice = await showAdaptiveChoice(
        context,
        title: title,
        options: [for (final o in options) (o, label(o))],
        selected: selected,
      );
      if (choice != null && choice != selected) onChanged(choice);
    },
  );
}
