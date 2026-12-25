import 'package:meta/meta.dart';

/// Localized texts used in notifications.
@immutable
final class AlarmTexts {
  const AlarmTexts({
    required this.defaultBody,
    required this.repeatPrefix,
    required this.completeAction,
  });

  /// Body when a task has no description.
  final String defaultBody;

  /// Prefix for the title of repeated alarms, e.g. "Reminder: ".
  final String repeatPrefix;

  /// Label of the notification's action that opens the task to complete it.
  /// The same for every task type.
  final String completeAction;
}
