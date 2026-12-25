import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:taremo/services/notifications/notification_service.dart';

import '../support/widget_app.dart';

/// Alarms, the parts that run in the app: the explanation before asking for
/// permissions, the permission screen and the warning when the platform
/// limit cuts the planned alarms short.
void main() {
  setUpAll(initTestTimeZone);

  const android = AlarmPermissions(
    notifications: PermissionState.denied,
    exactAlarms: PermissionState.denied,
    fullScreen: PermissionState.denied,
  );

  Future<void> addTask(WidgetTestApp app, String name) async {
    await app.go('/settings/tasks/new');
    final fields = find.byType(EditableText);
    await app.tester.enterText(fields.at(0), name); // name
    await app.tester.enterText(fields.at(2), name.toLowerCase()); // code
    await app.tester.tap(find.text('Save'));
    await app.settle();
  }

  Future<bool> onboardingDone(WidgetTestApp app) async =>
      (await app.tester.runAsync(
        () => app.container.read(settingsRepositoryProvider).isOnboardingDone(),
      ))!;

  /// Tall enough to show the whole explanation without scrolling.
  void tallView(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group(platform.name, () {
      testWidgets('first task: explain, then ask for the permissions', (
        tester,
      ) async {
        tallView(tester);
        final app = await WidgetTestApp.start(tester, platform: platform);
        await addTask(app, 'Plants');

        expect(app.location, '/onboarding');
        expect(find.text('Set up alarms'), findsOneWidget);
        expect(app.notifications.requestCalls, 0);

        await tester.tap(find.text('Continue'));
        await app.settle();
        expect(app.notifications.requestCalls, 1);
        expect(app.location, '/settings/tasks');
        expect(await onboardingDone(app), isTrue);

        // Only once.
        await addTask(app, 'Dishes');
        expect(app.location, '/settings/tasks');
        expect(app.notifications.requestCalls, 1);

        await app.stop();
      });

      testWidgets('"Not now" skips the request, and Settings warns', (
        tester,
      ) async {
        tallView(tester);
        final app = await WidgetTestApp.start(tester, platform: platform);
        app.notifications.current = android;
        await addTask(app, 'Plants');

        await tester.tap(find.text('Not now'));
        await app.settle();
        expect(app.notifications.requestCalls, 0);
        expect(app.location, '/settings/tasks');
        expect(await onboardingDone(app), isTrue);

        await app.go('/settings');
        expect(
          find.text('Some permissions are missing; alarms may not work.'),
          findsOneWidget,
        );

        await app.stop();
      });
    });
  }

  group('Android', () {
    testWidgets('the explanation covers exact alarms, full screen, battery', (
      tester,
    ) async {
      tallView(tester);
      final app = await WidgetTestApp.start(
        tester,
        platform: TargetPlatform.android,
      );
      app.notifications.current = android;
      await app.go('/onboarding');

      expect(find.text('So the alarm goes off on the minute.'), findsOneWidget);
      expect(
        find.text('So the alarm appears over the lock screen.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Battery optimisation'));
      expect(app.systemSettings.opened, ['battery']);

      await app.stop();
    });

    testWidgets('the permission screen shows full screen and battery', (
      tester,
    ) async {
      tallView(tester);
      final app = await WidgetTestApp.start(
        tester,
        platform: TargetPlatform.android,
      );
      app.notifications.current = const AlarmPermissions(
        notifications: PermissionState.granted,
        exactAlarms: PermissionState.granted,
        fullScreen: PermissionState.denied,
      );
      app.systemSettings.batteryUnrestricted = false;
      await app.go('/settings/permissions');

      expect(find.text('Full screen over the lock screen'), findsOneWidget);
      expect(find.text('Not allowed'), findsOneWidget);
      expect(find.text('Battery optimisation'), findsOneWidget);
      expect(find.text('On'), findsOneWidget);

      await tester.tap(find.text('Battery optimisation'));
      expect(app.systemSettings.opened, ['battery']);

      await app.stop();
    });
  });

  group('iOS', () {
    testWidgets('the explanation mentions silent mode, not battery', (
      tester,
    ) async {
      final app = await WidgetTestApp.start(
        tester,
        platform: TargetPlatform.iOS,
      );
      await app.go('/onboarding');
      expect(find.textContaining('on silent'), findsOneWidget);
      expect(find.text('Battery optimisation'), findsNothing);
      await app.stop();
    });

    Future<void> addTasks(ProviderContainer c, List<RecurrencePreset> p) async {
      for (final (i, preset) in p.indexed) {
        await c
            .read(taskRepositoryProvider)
            .save(
              Task(
                id: null,
                name: 'Task $i',
                completion: QrCodeCompletion(CodePhrase.tryParse('code $i')!),
                schedule: RecurringSchedule(
                  preset: preset,
                  startsAt: DateTime.utc(2026),
                ),
              ),
            );
      }
    }

    testWidgets('warns when 64 alarms do not reach two days ahead', (
      tester,
    ) async {
      final app = await WidgetTestApp.start(
        tester,
        platform: TargetPlatform.iOS,
        setUp: (c) => addTasks(c, [
          const IntervalPreset(everyMinutes: 15, fromHour: 7, toHour: 22),
        ]),
      );
      await app.go('/settings/tasks');
      expect(
        find.textContaining('can plan only 64 alarms ahead'),
        findsOneWidget,
      );
      await app.stop();
    });

    testWidgets('no warning when the alarms fit', (tester) async {
      final app = await WidgetTestApp.start(
        tester,
        platform: TargetPlatform.iOS,
        setUp: (c) => addTasks(c, [
          DailyPreset(const [ClockTime(8, 0), ClockTime(20, 0)]),
        ]),
      );
      await app.go('/settings/tasks');
      expect(find.textContaining('alarms ahead'), findsNothing);
      await app.stop();
    });
  });
}
