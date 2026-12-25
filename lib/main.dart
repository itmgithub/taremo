import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taremo/app.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/router.dart';
import 'package:taremo/services/background.dart';
import 'package:taremo/services/notifications/alarm_request.dart';
import 'package:taremo/services/time_zone.dart';
import 'package:taremo/ui/widgets/error_display.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorDisplay();
  await refreshLocalTimeZone();

  final container = ProviderContainer(
    overrides: [databaseProvider.overrideWithValue(AppDatabase.open())],
  );

  // Before anything asks whether a password is set.
  await container.read(forgetPreviousInstallPasswordProvider).call();

  // Before the first frame, so the app opens in the right appearance.
  await container.read(appearanceSettingProvider).sync();

  // Notifications: a tap opens the screen that completes that task.
  void openFromNotification(String? payload) {
    final alarm = AlarmPayload.tryParse(payload);
    if (alarm == null) return;
    container.read(routerProvider).go('/task/${alarm.taskId}/complete');
  }

  final l10n = lookupAppLocalizations(container.read(effectiveLocaleProvider));
  final notifications = container.read(notificationServiceProvider);
  await notifications.initialize(
    onOpen: openFromNotification,
    channelName: l10n.notificationChannelName,
    channelDescription: l10n.notificationChannelDescription,
    completeAction: l10n.notificationCompleteAction,
  );

  runApp(
    UncontrolledProviderScope(container: container, child: const TaremoApp()),
  );

  // After the first frame: bring occurrences and alarms up to date, and
  // handle a notification that launched the app.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await container.read(afterChangeProvider).call();
    openFromNotification(await notifications.launchPayload());
  });

  unawaited(registerBackgroundResync());
}
