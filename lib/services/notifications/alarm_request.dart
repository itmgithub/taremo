import 'package:meta/meta.dart';

/// One notification that should fire at [at].
@immutable
final class AlarmRequest {
  const AlarmRequest({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.payload,
  });

  /// Stable id, see [alarmId].
  final int id;
  final DateTime at;
  final String title;
  final String body;

  /// See [AlarmPayload].
  final String payload;
}

/// A notification that is already scheduled with the operating system.
@immutable
final class PendingAlarm {
  const PendingAlarm({required this.id, this.title, this.body, this.payload});

  final int id;
  final String? title;
  final String? body;
  final String? payload;
}

/// What a notification refers to, encoded as its payload.
///
/// The payload also holds the moment the notification fires ([firesAt]).
/// The OS does not report that moment for pending notifications, so this is
/// how `AlarmScheduler` notices a moved repeat (another repeat interval): the
/// payload, and with it the id, changes, and the old notification is
/// replaced.
@immutable
final class AlarmPayload {
  const AlarmPayload({
    required this.taskId,
    required this.scheduledAt,
    required this.repeatIndex,
    required this.firesAt,
  });

  /// Returns `null` for a payload in an unknown format.
  static AlarmPayload? tryParse(String? raw) {
    final parts = raw?.split('|');
    if (parts == null || parts.length != 4) return null;
    final taskId = int.tryParse(parts[0]);
    final millis = int.tryParse(parts[1]);
    final repeat = int.tryParse(parts[2]);
    final firesMillis = int.tryParse(parts[3]);
    if (taskId == null ||
        millis == null ||
        repeat == null ||
        firesMillis == null) {
      return null;
    }
    return AlarmPayload(
      taskId: taskId,
      scheduledAt: DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true),
      repeatIndex: repeat,
      firesAt: DateTime.fromMillisecondsSinceEpoch(firesMillis, isUtc: true),
    );
  }

  final int taskId;

  /// The task's scheduled moment (not the repeat's own time).
  final DateTime scheduledAt;

  /// 0 for the alarm itself, 1 and up for the repeats.
  final int repeatIndex;

  /// When this notification fires: [scheduledAt] for the alarm itself, later
  /// for a repeat.
  final DateTime firesAt;

  String encode() =>
      '$taskId|${scheduledAt.toUtc().millisecondsSinceEpoch}|$repeatIndex'
      '|${firesAt.toUtc().millisecondsSinceEpoch}';
}

/// A stable 31-bit notification id for [payload] (FNV-1a hash).
int alarmId(AlarmPayload payload) {
  var hash = 0x811c9dc5;
  for (final unit in payload.encode().codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
