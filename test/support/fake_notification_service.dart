import 'package:taremo/services/notifications/alarm_request.dart';
import 'package:taremo/services/notifications/notification_service.dart';

/// In-memory [NotificationService] that records what would be scheduled.
class FakeNotificationService implements NotificationService {
  final Map<int, AlarmRequest> scheduled = {};
  int scheduleCalls = 0;
  int cancelCalls = 0;

  @override
  Future<void> initialize({
    required void Function(String? payload) onOpen,
    required String channelName,
    required String channelDescription,
    required String completeAction,
  }) async {}

  @override
  Future<String?> launchPayload() async => null;

  @override
  Future<List<PendingAlarm>> pending() async => [
    for (final r in scheduled.values)
      PendingAlarm(id: r.id, title: r.title, body: r.body, payload: r.payload),
  ];

  @override
  Future<void> schedule(
    AlarmRequest request, {
    required String completeAction,
  }) async {
    scheduleCalls++;
    scheduled[request.id] = request;
  }

  @override
  Future<void> cancel(int id) async {
    cancelCalls++;
    scheduled.remove(id);
  }

  /// What [permissions] reports; everything allowed by default.
  AlarmPermissions current = const AlarmPermissions(
    notifications: PermissionState.granted,
    exactAlarms: PermissionState.granted,
    fullScreen: PermissionState.notApplicable,
  );
  int requestCalls = 0;

  @override
  Future<AlarmPermissions> permissions() async => current;

  /// Grants every permission that applies, as if the user allowed them.
  @override
  Future<AlarmPermissions> requestPermissions() async {
    requestCalls++;
    PermissionState grant(PermissionState s) =>
        s == PermissionState.notApplicable ? s : PermissionState.granted;
    return current = AlarmPermissions(
      notifications: grant(current.notifications),
      exactAlarms: grant(current.exactAlarms),
      fullScreen: grant(current.fullScreen),
    );
  }
}
