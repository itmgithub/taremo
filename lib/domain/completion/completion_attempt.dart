import 'package:meta/meta.dart';

/// Something the user did to complete a task. One class per kind of input;
/// a new task type usually adds one.
@immutable
sealed class CompletionAttempt {
  const CompletionAttempt();
}

/// A QR code with [text] was scanned (or its text was typed in the scanner,
/// the fallback for a QR code that is not at hand).
final class ScannedCode extends CompletionAttempt {
  const ScannedCode(this.text, {this.expectedTaskId});

  final String text;

  /// The code must belong to this task; `null` accepts any task's code.
  final int? expectedTaskId;
}

/// The task code [text] was typed for the task [taskId].
final class TypedTaskCode extends CompletionAttempt {
  const TypedTaskCode(this.text, {required this.taskId});

  final String text;
  final int taskId;
}
