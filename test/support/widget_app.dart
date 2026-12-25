import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/app.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/router.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'fake_clock.dart';
import 'fake_notification_service.dart';
import 'fake_system_settings.dart';
import 'memory_password_store.dart';

/// Loads the time zones and sets Europe/Amsterdam as the local zone. Call
/// from `setUpAll`.
void initTestTimeZone() {
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Europe/Amsterdam'));
}

/// Runs the whole app in a widget test: real repositories on an in-memory
/// database, a [FakeClock] and fake notifications.
class WidgetTestApp {
  WidgetTestApp._(
    this.tester,
    this.container,
    this.clock,
    this.notifications,
    this.systemSettings,
  );

  /// Starts the app on [platform] at [now]. [setUp] fills the database
  /// before the first frame; [systemLocale] is the device language;
  /// [overrides] replace more providers.
  static Future<WidgetTestApp> start(
    WidgetTester tester, {
    required TargetPlatform platform,
    DateTime? now,
    Locale? systemLocale,
    Future<void> Function(ProviderContainer container)? setUp,
    List<Override> overrides = const [],
  }) async {
    debugDefaultTargetPlatformOverride = platform;
    if (systemLocale != null) {
      tester.platformDispatcher.localesTestValue = [systemLocale];
      tester.platformDispatcher.localeTestValue = systemLocale;
    }
    final clock = FakeClock(now ?? DateTime.utc(2026, 1, 5, 9));
    final notifications = FakeNotificationService();
    final systemSettings = FakeSystemSettings();
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(AppDatabase.memory()),
        clockProvider.overrideWithValue(clock),
        notificationServiceProvider.overrideWithValue(notifications),
        systemSettingsProvider.overrideWithValue(systemSettings),
        passwordServiceProvider.overrideWithValue(
          testPasswordService(clock.now),
        ),
        ...overrides,
      ],
    );
    if (setUp != null) await tester.runAsync(() => setUp(container));
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const TaremoApp()),
    );
    final app = WidgetTestApp._(
      tester,
      container,
      clock,
      notifications,
      systemSettings,
    );
    await app.settle();
    return app;
  }

  final WidgetTester tester;
  final ProviderContainer container;
  final FakeClock clock;
  final FakeNotificationService notifications;
  final FakeSystemSettings systemSettings;

  /// The path of the top screen, e.g. `/settings/tasks`. Screens opened with
  /// `push` are extra matches on top of the configuration's `uri`.
  String get location => container
      .read(routerProvider)
      .routerDelegate
      .currentConfiguration
      .matches
      .last
      .matchedLocation;

  /// Opens [location] and waits until it is shown.
  Future<void> go(String location) async {
    container.read(routerProvider).go(location);
    await settle();
  }

  /// Runs [action] (e.g. a database write) outside the fake async zone, then
  /// waits until the screen has caught up.
  Future<void> run(Future<void> Function() action) async {
    await tester.runAsync(action);
    await settle();
  }

  /// Lets drift streams and chains of database work finish, then lets
  /// animations finish. Several rounds: one step may start the next (e.g.
  /// saving a task, then planning alarms, then navigating).
  Future<void> settle() async {
    for (var round = 0; round < 3; round++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 1));
  }

  /// Checks that nothing threw, and removes the app.
  Future<void> stop() async {
    expect(tester.takeException(), isNull);
    // Let database work started by the last step finish: close() waits
    // for it.
    await settle();
    final db = container.read(databaseProvider);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    // Drift closes cancelled stream queries after a short delay.
    await tester.pump(const Duration(seconds: 5));
    await closeOutsideFakeAsync(tester, db);
    tester.platformDispatcher.clearAllTestValues();
    debugDefaultTargetPlatformOverride = null;
  }
}

/// Closes [db]. Inside the fake async zone of a widget test `close()` never
/// completes, so it runs in real async; the time-out makes a hang fail the
/// test instead of blocking the run.
Future<void> closeOutsideFakeAsync(WidgetTester tester, AppDatabase db) =>
    tester.runAsync(() => db.close().timeout(const Duration(seconds: 5)));
