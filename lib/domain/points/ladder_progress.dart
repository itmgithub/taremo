import 'package:meta/meta.dart';
import 'package:taremo/domain/models/ladder_step.dart';

/// Where a points [total] stands on the score ladder.
@immutable
final class LadderProgress {
  /// [steps] may be in any order.
  factory LadderProgress(int total, List<LadderStep> steps) {
    final sorted = [...steps]..sort((a, b) => a.points.compareTo(b.points));
    LadderStep? current;
    LadderStep? next;
    for (final step in sorted) {
      if (step.points <= total) {
        current = step;
      } else {
        next = step;
        break;
      }
    }
    return LadderProgress._(total, current, next, sorted);
  }

  const LadderProgress._(this.total, this.current, this.next, this.steps);

  final int total;

  /// The highest step reached, if any.
  final LadderStep? current;

  /// The lowest step not yet reached, if any.
  final LadderStep? next;

  /// All steps, sorted from low to high.
  final List<LadderStep> steps;

  bool get hasLadder => steps.isNotEmpty;

  /// How far [total] is from the current step to the next one, from 0 to 1;
  /// `null` without a next step.
  double? get fractionToNext {
    final next = this.next;
    if (next == null) return null;
    final from = current?.points ?? 0;
    return ((total - from) / (next.points - from)).clamp(0, 1).toDouble();
  }

  /// Whether every step has been reached.
  bool get isAtTop => hasLadder && next == null;
}
