import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:timezone/timezone.dart' as tz;

import '../support/widget_app.dart';

/// The home screen lists due moments first, then the upcoming ones, each
/// sorted by time; inactive tasks are left out.
void main() {
  setUpAll(initTestTimeZone);

  DateTime local(int d, int h) =>
      tz.TZDateTime(tz.local, 2026, 1, d, h).toUtc();

  Task daily(String name, int hour, {bool active = true}) => Task(
    id: null,
    name: name,
    completion: QrCodeCompletion(CodePhrase.tryParse(name.toLowerCase())!),
    schedule: RecurringSchedule(
      preset: DailyPreset([ClockTime(hour, 0)]),
      startsAt: local(1, 0),
    ),
    lateAfterMinutes: hour == 7 ? 240 : null,
    isActive: active,
    // Processed up to yesterday evening: only today's moments are new.
    syncedUntil: local(4, 23),
  );

  Future<void> addTasks(ProviderContainer c) async {
    final tasks = c.read(taskRepositoryProvider);
    // Saved in a mixed-up order on purpose.
    await tasks.save(daily('Lunch', 12));
    await tasks.save(daily('Coffee', 9));
    await tasks.save(
      Task(
        id: null,
        name: 'Dentist',
        completion: QrCodeCompletion(CodePhrase.tryParse('dentist')!),
        schedule: OnceSchedule(local(5, 14)),
      ),
    );
    await tasks.save(daily('Breakfast', 7));
    await tasks.save(daily('Paused', 11, active: false));
    await c.read(occurrenceSyncProvider).run();
  }

  /// The task names on screen, from top to bottom.
  List<String> rowsTopToBottom(WidgetTester tester) {
    const names = {'Breakfast', 'Coffee', 'Lunch', 'Dentist', 'Paused'};
    final rows = [
      for (final element in find.byType(Text).evaluate())
        if (element.widget case Text(:final data?) when names.contains(data))
          (
            name: data,
            top: tester.getTopLeft(find.byWidget(element.widget)).dy,
          ),
    ]..sort((a, b) => a.top.compareTo(b.top));
    return [for (final row in rows) row.name];
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('due first, then upcoming, by time: ${platform.name}', (
      tester,
    ) async {
      // Tall enough to show every row without scrolling.
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final app = await WidgetTestApp.start(
        tester,
        platform: platform,
        // Monday 5 January 2026, 10:00 in Amsterdam.
        now: local(5, 10),
        setUp: addTasks,
      );

      expect(rowsTopToBottom(tester), [
        // To do now, oldest first.
        'Breakfast', // 07:00
        'Coffee', // 09:00
        // Upcoming.
        'Lunch', // today 12:00
        'Dentist', // today 14:00
        'Breakfast', // tomorrow 07:00
        'Coffee', // tomorrow 09:00
      ]);
      expect(find.text('To do now'), findsOneWidget);
      // Only Breakfast has a time after which it is too late.
      expect(
        find.textContaining(RegExp('^Due by: Today 11:00')),
        findsOneWidget,
      );

      await app.stop();
    });
  }
}
