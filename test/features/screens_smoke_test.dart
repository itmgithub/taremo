import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/app.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';
import 'package:taremo/features/about/third_party_screen.dart';
import 'package:taremo/router.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../support/fake_camera.dart';
import '../support/fake_clock.dart';
import '../support/fake_notification_service.dart';
import '../support/memory_password_store.dart';
import '../support/widget_app.dart' show closeOutsideFakeAsync;

/// Opens every screen on both platforms and in both languages, to catch
/// layout and build errors.
void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Amsterdam'));
  });

  const routes = [
    '/',
    '/scan',
    '/task/1/complete',
    '/history',
    '/ladder',
    '/onboarding',
    '/settings',
    '/settings/tasks',
    '/settings/tasks/new',
    '/settings/tasks/1',
    '/settings/ladder',
    '/settings/ladder/new',
    '/settings/security',
    '/settings/permissions',
    '/settings/about',
    '/settings/about/third-party',
  ];

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final language in [
      LanguagePreference.english,
      LanguagePreference.dutch,
    ]) {
      testWidgets('all screens render: ${platform.name} ${language.name}', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = platform;
        fakeDeniedCamera(tester);
        final db = AppDatabase.memory();
        final clock = FakeClock(DateTime.utc(2026, 1, 5, 9));
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            clockProvider.overrideWithValue(clock),
            notificationServiceProvider.overrideWithValue(
              FakeNotificationService(),
            ),
            passwordServiceProvider.overrideWithValue(
              testPasswordService(clock.now),
            ),
          ],
        );
        await tester.runAsync(() async {
          await container
              .read(settingsRepositoryProvider)
              .setLanguage(language);
          await container
              .read(taskRepositoryProvider)
              .save(
                Task(
                  id: null,
                  name: 'Water the plants',
                  description: 'Living room',
                  completion: QrCodeCompletion(CodePhrase.tryParse('plants')!),
                  schedule: RecurringSchedule(
                    preset: DailyPreset(const [
                      ClockTime(8, 0),
                      ClockTime(18, 0),
                    ]),
                    startsAt: DateTime.utc(2026),
                  ),
                  points: 3,
                  pointsWindowMinutes: 30,
                  repeatAlarm: true,
                  syncedUntil: DateTime.utc(2026, 1, 4),
                ),
              );
          await container
              .read(ladderRepositoryProvider)
              .save(const LadderStep(id: null, points: 5, name: 'Bronze'));
          await container.read(pointsRepositoryProvider).add(3);
          await container.read(occurrenceSyncProvider).run();
        });
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const TaremoApp(),
          ),
        );
        final router = container.read(routerProvider);
        final extraRoutes = <(String, Object)>[
          ('/settings/about/text', ('License', 'LICENSE.txt')),
          (
            '/settings/about/third-party/license',
            const ThirdPartyLicense(
              name: 'example',
              version: '1.0.0',
              license: 'MIT',
              text: 'Permission is hereby granted',
            ),
          ),
        ];
        for (final (route, extra) in [
          for (final r in routes) (r, null),
          ...extraRoutes,
        ]) {
          router.go(route, extra: extra);
          // Let streams and futures deliver, then settle animations.
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull, reason: route);
          // The screen was really shown, not redirected (e.g. by the lock).
          expect(
            router.routerDelegate.currentConfiguration.uri.path,
            Uri.parse(route).path,
            reason: route,
          );
        }

        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        // Drift closes cancelled stream queries after a short delay.
        await tester.pump(const Duration(seconds: 5));
        await closeOutsideFakeAsync(tester, db);
        debugDefaultTargetPlatformOverride = null;
      });
    }
  }
}
