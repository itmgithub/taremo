import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';

import '../support/widget_app.dart';

/// The task editor: how often and how many times the alarm repeats, when the
/// task is too late, and the task type.
void main() {
  setUpAll(initTestTimeZone);

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('repeat and too-late choices: ${platform.name}', (
      tester,
    ) async {
      // Tall enough to show the whole editor without scrolling.
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await WidgetTestApp.start(tester, platform: platform);
      await app.go('/settings/tasks/new');

      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await app.settle();
      }

      Future<void> choose(String tile, String option) async {
        await tap(find.text(tile));
        await tap(find.text(option).last);
      }

      final fields = find.byType(EditableText);
      await tester.enterText(fields.at(0), 'Dentist');
      await tester.enterText(fields.at(2), 'dentist');

      // The default is an hour.
      expect(find.text('1 hour'), findsOneWidget);

      // The repeat choices appear only when the alarm repeats.
      expect(find.text('Times'), findsNothing);
      await tap(find.text('Repeat alarm'));
      await choose('Every', '2 minutes');
      await choose('Times', '5');
      expect(
        find.textContaining('Repeats 5 times, every 2 min'),
        findsOneWidget,
      );

      // Reminders until 75 minutes: the default moves along, and shorter
      // times are not offered.
      await choose('Every', '15 minutes');
      expect(find.text('90 minutes'), findsOneWidget);
      expect(find.textContaining('last reminder (75 min)'), findsOneWidget);
      await tap(find.text('Too late after'));
      expect(find.text('1 hour'), findsNothing);
      await tap(find.text('2 hours').last);

      // A chosen time stays when the reminders become shorter.
      await choose('Every', '2 minutes');
      expect(find.text('2 hours'), findsOneWidget);

      await tap(find.text('Save'));
      final tasks = (await tester.runAsync(
        () => app.container.read(taskRepositoryProvider).getAll(),
      ))!;
      final task = tasks.single;
      expect(task.repeatAlarm, isTrue);
      expect(task.repeatIntervalMinutes, 2);
      expect(task.repeatCount, 5);
      expect(task.lateAfterMinutes, 120);
      expect(
        task.completion,
        QrCodeCompletion(CodePhrase.tryParse('dentist')!),
      );

      await app.stop();
    });

    testWidgets('a task code task that is never too late: ${platform.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await WidgetTestApp.start(tester, platform: platform);
      await app.go('/settings/tasks/new');

      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await app.settle();
      }

      await tester.enterText(find.byType(EditableText).at(0), 'Homework');
      await tap(find.text('Task type'));
      await tap(find.text('Task code').last);
      await tap(find.text('Too late after'));
      await tap(find.text('Never').last);
      expect(find.textContaining('until its next moment'), findsOneWidget);

      // Without a code the editor says what is missing.
      await tap(find.text('Save'));
      expect(find.text('Enter a task code.'), findsOneWidget);
      expect(find.text('Check the schedule.'), findsNothing);

      await tap(find.text('Generate'));
      await tap(find.text('Save'));
      Future<List<Task>> tasks() async => (await tester.runAsync(
        () => app.container.read(taskRepositoryProvider).getAll(),
      ))!;
      final task = (await tasks()).single;
      expect(task.lateAfterMinutes, isNull);
      final code = (task.completion as TaskCodeCompletion).code.value;
      expect(code, matches(RegExp(r'^\d{6}$')));

      // Opening it again shows the same choices.
      await app.go('/settings/tasks/${task.id}');
      expect(find.text(code), findsOneWidget);
      expect(find.text('Task code'), findsWidgets);
      await tap(find.text('Save'));
      expect((await tasks()).single.completion, task.completion);

      await app.stop();
    });
  }
}
