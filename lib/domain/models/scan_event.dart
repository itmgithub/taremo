import 'package:meta/meta.dart';

/// Why an attempt to complete a task was ignored.
enum IgnoredScanReason {
  /// The task is not due yet.
  tooEarly,

  /// The task's last moment has already been marked as missed, or the task
  /// is inactive or has ended.
  expired,
}

/// A scan of a valid QR code, or a correctly typed task code, that did not
/// complete anything. It is logged in the history but otherwise ignored.
@immutable
final class ScanEvent {
  const ScanEvent({
    required this.id,
    required this.taskId,
    required this.taskName,
    required this.scannedAt,
    required this.reason,
    this.relatedAt,
  });

  final int? id;
  final int? taskId;
  final String taskName;
  final DateTime scannedAt;
  final IgnoredScanReason reason;

  /// The next due moment (tooEarly) or the missed moment (expired).
  final DateTime? relatedAt;
}
