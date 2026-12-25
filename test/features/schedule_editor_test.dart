import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/recurrence/schedule.dart';

import '../support/widget_app.dart';

/// Every kind of schedule can be chosen, saved and opened again.
void main() {
  setUpAll(initTestTimeZone);

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('all kinds of schedules: ${platform.name}', (tester) async {
      tester.view.physicalSize = const Size(800, 3400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await WidgetTestApp.start(
        tester,
        platform: platform,
        setUp: (c) => c.read(settingsRepositoryProvider).setOnboardingDone(),
      );

      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await app.settle();
      }

      for (final (kind, preset, steps) in <(String, Type, List<String>)>[
        // 5 January 2026 is a Monday, chosen at first; add Wednesday.
        ('Weekly', WeeklyPreset, ['Wed']),
        ('Monthly', MonthlyPreset, ['31']),
        ('Interval', IntervalPreset, []),
        ('Advanced (cron)', AdvancedPreset, []),
      ]) {
        await app.go('/settings/tasks/new');
        final fields = find.byType(EditableText);
        await tester.enterText(fields.at(0), kind);
        await tester.enterText(fields.at(2), 'code $kind');
        await tap(find.text('Daily'));
        await tap(find.text(kind).last);
        for (final step in steps) {
          await tap(find.text(step));
        }
        await tap(find.text('Save'));

        final task = (await tester.runAsync(
          () => app.container.read(taskRepositoryProvider).getAll(),
        ))!.singleWhere((t) => t.name == kind);
        final saved = (task.schedule as RecurringSchedule).preset;
        expect(saved.runtimeType, preset);
        if (saved case WeeklyPreset(:final weekdays)) {
          expect(weekdays, contains(DateTime.wednesday));
        }
        if (saved case MonthlyPreset(:final days)) {
          expect(days, contains(31));
        }

        await app.go('/settings/tasks/${task.id}');
        expect(find.text(kind), findsWidgets);
        expect(tester.takeException(), isNull);
        await app.go('/');
      }

      await app.stop();
    });
  }
}
