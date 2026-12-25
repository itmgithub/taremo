import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/services/time_zone.dart';
import 'package:workmanager/workmanager.dart';

const _resyncTask = 'nl.notmi.taremo.resync';

/// Tops up the scheduled alarms about twice a day, so the window of planned
/// notifications does not run out when the app is not opened.
/// Runs without a network connection.
///
/// Android: WorkManager, every 12 hours. iOS: a BGAppRefreshTask, best
/// effort; iOS decides when it runs, at the earliest after 12 hours. The
/// task is also registered in `AppDelegate.swift` and allowed in
/// `Info.plist` (`BGTaskSchedulerPermittedIdentifiers`).
Future<void> registerBackgroundResync() async {
  const interval = Duration(hours: 12);
  await Workmanager().initialize(backgroundDispatcher);
  await Workmanager().registerPeriodicTask(
    _resyncTask,
    _resyncTask,
    frequency: interval,
    // iOS: when the first run may start; later runs follow AppDelegate.
    initialDelay: defaultTargetPlatform == TargetPlatform.iOS
        ? interval
        : Duration.zero,
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

/// Entry point of the background isolate.
@pragma('vm:entry-point')
void backgroundDispatcher() {
  Workmanager().executeTask((task, input) async {
    WidgetsFlutterBinding.ensureInitialized();
    await refreshLocalTimeZone();
    final db = AppDatabase.open();
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    try {
      final l10n = lookupAppLocalizations(
        container.read(effectiveLocaleProvider),
      );
      await container
          .read(notificationServiceProvider)
          .initialize(
            onOpen: (_) {},
            channelName: l10n.notificationChannelName,
            channelDescription: l10n.notificationChannelDescription,
            completeAction: l10n.notificationCompleteAction,
          );
      await container.read(afterChangeProvider).call();
      return true;
    } finally {
      container.dispose();
      await db.close();
    }
  });
}
