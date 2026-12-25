import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/completion/completion_attempt.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:timezone/timezone.dart' as tz;

import '../support/fake_clock.dart';
import '../support/widget_app.dart';

/// The history.
void main() {
  setUpAll(initTestTimeZone);

  DateTime local(int d, int h, [int m = 0]) =>
      tz.TZDateTime(tz.local, 2026, 1, d, h, m).toUtc();

  Task daily(String name, int hour, {int? points}) => Task(
    id: null,
    name: name,
    completion: QrCodeCompletion(CodePhrase.tryParse(name.toLowerCase())!),
    schedule: RecurringSchedule(
      preset: DailyPreset([ClockTime(hour, 0)]),
      startsAt: local(1, 0),
    ),
    points: points,
  );

  /// Monday: Plants (08:00, 3 points) is done at 08:10 and then scanned
  /// again too early; Dishes (09:00) is never done and is too late at
  /// 10:00.
  Future<WidgetTestApp> startWithHistory(
    WidgetTester tester,
    TargetPlatform platform,
  ) async {
    // Built before the app starts: work started by the running app cannot
    // be awaited from here.
    final app = await WidgetTestApp.start(
      tester,
      platform: platform,
      now: local(5, 7),
      setUp: (c) async {
        final clock = c.read(clockProvider) as FakeClock;
        await c.read(saveTaskProvider).call(daily('Plants', 8, points: 3));
        await c.read(saveTaskProvider).call(daily('Dishes', 9));
        clock.advance(const Duration(hours: 1, minutes: 10)); // Mon 08:10
        await c.read(completeTaskProvider).call(const ScannedCode('plants'));
        clock.advance(const Duration(minutes: 1));
        await c
            .read(completeTaskProvider)
            .call(const ScannedCode('plants')); // too early
        clock.advance(const Duration(hours: 24, minutes: 19)); // Tue 08:30
        await c.read(occurrenceSyncProvider).run();
      },
    );
    await app.go('/history');
    return app;
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group(platform.name, () {
      testWidgets('done and missed moments with planned and actual times', (
        tester,
      ) async {
        final app = await startWithHistory(tester, platform);
        // Done: planned and actual time, and the points earned.
        expect(
          find.textContaining(RegExp(r'^Scheduled .+\nDone .+$')),
          findsOneWidget,
        );
        expect(find.text('+3'), findsOneWidget);
        // Done on the planned day: only the time, never "Today", which
        // would be read relative to the day heading.
        expect(
          find.textContaining(RegExp(r'\nDone \d{1,2}:10')),
          findsOneWidget,
        );
        expect(find.textContaining('Today'), findsNothing);
        // The too-early scan points to the next moment, on another day:
        // with its date.
        expect(
          find.textContaining(RegExp(r'Scheduled \w+, Jan 6')),
          findsOneWidget,
        );
        // Missed: planned time and "Not done".
        expect(
          find.textContaining(RegExp(r'^Scheduled .+\nNot done$')),
          findsOneWidget,
        );

        // The ignored scan, with its reason, in grey.
        expect(find.textContaining('Tried too early'), findsOneWidget);
        final titles = find
            .text('Plants')
            .evaluate()
            .map(
              (e) =>
                  DefaultTextStyle.of(e).style.merge((e.widget as Text).style),
            );
        expect(titles.map((s) => s.color).toSet(), hasLength(2));

        await app.stop();
      });

      testWidgets('the filter', (tester) async {
        final app = await startWithHistory(tester, platform);

        await tester.tap(find.text('Completed'));
        await app.settle();
        expect(find.text('Plants'), findsOneWidget);
        expect(find.text('Dishes'), findsNothing);
        expect(find.textContaining('Tried too early'), findsNothing);

        await tester.tap(find.text('Missed'));
        await app.settle();
        expect(find.text('Plants'), findsNothing);
        expect(find.text('Dishes'), findsOneWidget);

        await tester.tap(find.text('All'));
        await app.settle();
        expect(find.text('Plants'), findsNWidgets(2)); // done + ignored scan

        await app.stop();
      });

      testWidgets('clearing the history keeps the points', (tester) async {
        tester.view.physicalSize = const Size(800, 2000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final app = await startWithHistory(tester, platform);

        await app.go('/settings');
        await tester.tap(find.text('Clear history'));
        await app.settle();
        await tester.tap(
          find.descendant(
            of: find.byType(
              platform == TargetPlatform.iOS
                  ? CupertinoAlertDialog
                  : AlertDialog,
            ),
            matching: find.text('Delete'),
          ),
        );
        await app.settle();
        await app.go('/history');
        expect(find.text('Nothing here yet.'), findsOneWidget);
        await app.go('/');
        expect(find.text('3 points'), findsOneWidget);

        await app.stop();
      });
    });
  }
}
