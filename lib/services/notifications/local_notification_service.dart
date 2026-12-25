import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:taremo/services/notifications/alarm_request.dart';
import 'package:taremo/services/notifications/notification_service.dart';
import 'package:taremo/services/system_settings.dart';
import 'package:timezone/timezone.dart' as tz;

/// [NotificationService] backed by `flutter_local_notifications`.
///
/// Android: alarm-clock scheduling (exact, works in Doze), an alarm channel
/// using the system alarm sound and a full-screen intent. iOS: time-sensitive
/// notifications. Scheduled notifications survive a reboot (the plugin's boot
/// receiver on Android, the OS on iOS).
class LocalNotificationService implements NotificationService {
  LocalNotificationService(
    this._systemSettings, [
    FlutterLocalNotificationsPlugin? plugin,
  ]) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  /// For the full-screen permission, which the plugin cannot query.
  final SystemSettings _systemSettings;

  /// Changing channel settings requires a new id (DEVELOPER.md §10).
  static const channelId = 'task_alarms_v1';
  static const scanActionId = 'scan';
  static const _iosCategory = 'task_alarm';
  static const iosAlarmSound = 'alarm.caf';

  String _channelName = 'Task alarms';
  String _channelDescription = '';

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// The Android plugin when running on Android, otherwise `null`.
  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin =>
      defaultTargetPlatform == TargetPlatform.android ? _android : null;

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> initialize({
    required void Function(String? payload) onOpen,
    required String channelName,
    required String channelDescription,
    required String completeAction,
  }) async {
    _channelName = channelName;
    _channelDescription = channelDescription;
    await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings(
          '@drawable/ic_notification',
        ),
        iOS: DarwinInitializationSettings(
          // Permissions are requested explicitly during onboarding.
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
          notificationCategories: [
            DarwinNotificationCategory(
              _iosCategory,
              actions: [
                DarwinNotificationAction.plain(
                  scanActionId,
                  completeAction,
                  options: {DarwinNotificationActionOption.foreground},
                ),
              ],
            ),
          ],
        ),
      ),
      onDidReceiveNotificationResponse: (response) => onOpen(response.payload),
    );
    await _android?.createNotificationChannel(_channel);
  }

  AndroidNotificationChannel get _channel => AndroidNotificationChannel(
    channelId,
    _channelName,
    description: _channelDescription,
    importance: Importance.max,
    sound: const UriAndroidNotificationSound(
      'content://settings/system/alarm_alert',
    ),
    audioAttributesUsage: AudioAttributesUsage.alarm,
  );

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse?.payload;
  }

  @override
  Future<List<PendingAlarm>> pending() async {
    final requests = await _plugin.pendingNotificationRequests();
    return [
      for (final r in requests)
        PendingAlarm(
          id: r.id,
          title: r.title,
          body: r.body,
          payload: r.payload,
        ),
    ];
  }

  @override
  Future<void> schedule(
    AlarmRequest request, {
    required String completeAction,
  }) async {
    await _plugin.zonedSchedule(
      id: request.id,
      title: request.title,
      body: request.body,
      payload: request.payload,
      scheduledDate: tz.TZDateTime.from(request.at, tz.local),
      androidScheduleMode: AndroidScheduleMode.alarmClock,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          sound: const UriAndroidNotificationSound(
            'content://settings/system/alarm_alert',
          ),
          fullScreenIntent: true,
          visibility: NotificationVisibility.public,
          actions: [
            AndroidNotificationAction(
              scanActionId,
              completeAction,
              showsUserInterface: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          presentSound: true,
          // Our own alarm sound in the app bundle (ios/Runner/alarm.caf,
          // made by tool/alarm_sound/).
          sound: iosAlarmSound,
          presentBanner: true,
          presentList: true,
          interruptionLevel: InterruptionLevel.timeSensitive,
          categoryIdentifier: _iosCategory,
        ),
      ),
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<AlarmPermissions> permissions() async {
    if (_androidPlugin case final android?) {
      return AlarmPermissions(
        notifications: _state(await android.areNotificationsEnabled()),
        exactAlarms: _state(await android.canScheduleExactNotifications()),
        // Android 14+ only. Without it an alarm is a normal heads-up
        // notification instead of a full-screen one over the lock screen.
        fullScreen: _state(await _systemSettings.canUseFullScreenIntent()),
      );
    }
    final options = await _ios?.checkPermissions();
    return AlarmPermissions(
      notifications: _state(options?.isEnabled),
      exactAlarms: PermissionState.notApplicable,
      fullScreen: PermissionState.notApplicable,
    );
  }

  @override
  Future<AlarmPermissions> requestPermissions() async {
    if (_androidPlugin case final android?) {
      final current = await permissions();
      if (current.notifications == PermissionState.denied) {
        await android.requestNotificationsPermission();
      }
      if (current.exactAlarms == PermissionState.denied) {
        await android.requestExactAlarmsPermission();
      }
      if (current.fullScreen == PermissionState.denied) {
        // Opens the system setting for this app (Android 14+).
        await android.requestFullScreenIntentPermission();
      }
    } else {
      await _ios?.requestPermissions(alert: true, sound: true, badge: true);
    }
    return await permissions();
  }

  static PermissionState _state(bool? granted) => switch (granted) {
    true => PermissionState.granted,
    false => PermissionState.denied,
    null => PermissionState.notApplicable,
  };
}
