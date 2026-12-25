import 'package:taremo/services/notifications/alarm_request.dart';

/// Permission state relevant for alarms.
enum PermissionState { granted, denied, notApplicable }

/// Snapshot of the permissions alarms depend on.
class AlarmPermissions {
  const AlarmPermissions({
    required this.notifications,
    required this.exactAlarms,
    required this.fullScreen,
  });

  final PermissionState notifications;

  /// Android only.
  final PermissionState exactAlarms;

  /// Android 14+ only.
  final PermissionState fullScreen;

  bool get allGranted => [
    notifications,
    exactAlarms,
    fullScreen,
  ].every((p) => p != PermissionState.denied);
}

/// Adapter around the platform's local notification API.
abstract interface class NotificationService {
  /// Prepares channels and callbacks. [onOpen] is called with the payload
  /// when the user taps a notification or its action.
  Future<void> initialize({
    required void Function(String? payload) onOpen,
    required String channelName,
    required String channelDescription,
    required String completeAction,
  });

  /// The payload of the notification that launched the app, if any.
  Future<String?> launchPayload();

  Future<List<PendingAlarm>> pending();

  Future<void> schedule(AlarmRequest request, {required String completeAction});

  Future<void> cancel(int id);

  Future<AlarmPermissions> permissions();

  /// Asks for the permissions that are still missing.
  Future<AlarmPermissions> requestPermissions();
}
