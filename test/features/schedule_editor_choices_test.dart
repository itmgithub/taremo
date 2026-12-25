import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:taremo/features/settings/tasks/schedule_draft.dart';
import 'package:taremo/features/settings/tasks/schedule_editor.dart';
import 'package:taremo/features/settings/tasks/schedule_interval_tiles.dart';
import 'package:taremo/features/settings/tasks/schedule_time_tile.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/widgets/formatting.dart';

import '../support/widget_app.dart';

/// The choices within a schedule: hours, times, dates and cron.
void main() {
  setUpAll(initTestTimeZone);

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group(platform.name, () {
      late WidgetTestApp app;

      /// Opens a new task; it is Monday 5 January 2026, 10:00 local time.
      Future<void> open(WidgetTester tester) async {
        tester.view.physicalSize = const Size(800, 3400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        app = await WidgetTestApp.start(tester, platform: platform);
        await app.go('/settings/tasks/new');
      }

      ScheduleDraft draft() =>
          app.tester.widget<ScheduleEditor>(find.byType(ScheduleEditor)).draft;

      Future<void> tap(Finder finder) async {
        await app.tester.tap(finder);
        await app.settle();
      }

      /// Accepts what the date or time picker shows.
      Future<void> confirm() =>
          tap(find.text(platform == TargetPlatform.iOS ? 'Done' : 'OK'));

      Future<void> chooseKind(String kind) async {
        await tap(find.text('Daily'));
        await tap(find.text(kind).last);
      }

      testWidgets('interval: first and last hour stay in order', (
        tester,
      ) async {
        await open(tester);
        await chooseKind('Interval');
        await tap(find.text('Every'));
        await tap(find.text('2 hours').last);
        expect(draft().everyMinutes, 120);

        Future<void> chooseHour(String tile, int hour) async {
          await tap(find.text(tile));
          final label = formatTime(
            tester.element(find.byType(ScheduleHourTile).first),
            DateTime(2000, 1, 1, hour),
          );
          final option = find.text(label).last;
          await tester.ensureVisible(option);
          await tap(option);
        }

        expect((draft().fromHour, draft().toHour), (8, 20));
        await chooseHour('From', 10);
        expect((draft().fromHour, draft().toHour), (10, 20));
        await chooseHour('From', 22);
        expect((draft().fromHour, draft().toHour), (22, 22));
        await chooseHour('Until', 6);
        expect((draft().fromHour, draft().toHour), (6, 6));
        await app.stop();
      });

      testWidgets('times: add, change and delete', (tester) async {
        await open(tester);
        const eight = ClockTime(8, 0);
        const eleven = ClockTime(11, 0);
        expect(draft().times, [eleven]);
        // The only time cannot be deleted.
        expect(find.byType(AdaptiveIconButton), findsNothing);

        await tap(find.text('Add time'));
        await confirm();
        expect(draft().times, [eight, eleven]);

        // Changing the second one starts from that time.
        await tap(find.byType(ScheduleTimeTile).at(1));
        await confirm();
        expect(draft().times, [eight, eleven]);

        await tap(find.byType(AdaptiveIconButton).first);
        expect(draft().times, [eleven]);
        await app.stop();
      });

      testWidgets('start and end date', (tester) async {
        await open(tester);
        await tap(find.text('Starts'));
        await confirm();
        expect(draft().startsOn, DateTime(2026, 1, 5));

        await tap(find.text('Ends'));
        await tap(find.text('End date'));
        await confirm();
        expect(draft().endsOn, DateTime(2026, 2, 4));

        await tap(find.text('Ends'));
        await tap(find.text('Never').last);
        expect(draft().endsOn, isNull);
        await app.stop();
      });

      testWidgets('once, and an invalid cron expression', (tester) async {
        await open(tester);
        await chooseKind('Once');
        expect(find.text('Starts'), findsNothing);
        await tap(find.text('Date and time'));
        await confirm();
        // Android asks for the time after the date.
        if (platform == TargetPlatform.android) await confirm();
        expect(draft().onceAt, DateTime(2026, 1, 5, 11));

        await tap(find.text('Once'));
        await tap(find.text('Advanced (cron)').last);
        await tester.enterText(find.byType(EditableText).at(3), 'nonsense');
        await app.settle();
        expect(draft().cron, 'nonsense');
        expect(draft().toSchedule(), isNull);
        await app.stop();
      });
    });
  }
}
