import 'package:meta/meta.dart';
import 'package:taremo/domain/models/scan_event.dart';

/// Result of trying to complete a task, shown to the user.
@immutable
sealed class CompletionOutcome {
  const CompletionOutcome();
}

/// The task was completed.
final class Completed extends CompletionOutcome {
  const Completed({
    required this.taskName,
    required this.pointsAwarded,
    required this.pointsPossible,
  });

  final String taskName;
  final int pointsAwarded;

  /// The task's points (0 if it has none); differs from [pointsAwarded] when
  /// the time limit has passed.
  final int pointsPossible;
}

/// The attempt was logged but ignored.
final class ScanIgnored extends CompletionOutcome {
  const ScanIgnored({
    required this.taskName,
    required this.reason,
    required this.relatedAt,
  });

  final String taskName;
  final IgnoredScanReason reason;
  final DateTime? relatedAt;
}

/// The code belongs to a different task than the one being scanned for.
final class WrongTask extends CompletionOutcome {
  const WrongTask();
}

/// The typed task code is not the code of the task.
final class WrongTaskCode extends CompletionOutcome {
  const WrongTaskCode();
}

/// The code does not belong to any task.
final class UnknownCode extends CompletionOutcome {
  const UnknownCode();
}
