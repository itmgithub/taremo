import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';

import '../support/widget_app.dart';

/// Completing a task by typing its task code.
void main() {
  setUpAll(initTestTimeZone);

  Future<void> addTask(ProviderContainer c) async {
    await c
        .read(taskRepositoryProvider)
        .save(
          Task(
            id: null,
            name: 'Homework',
            completion: TaskCodeCompletion(CodePhrase.tryParse('2468')!),
            schedule: OnceSchedule(DateTime.utc(2026, 1, 5, 8, 30)),
            points: 3,
            syncedUntil: DateTime.utc(2026, 1, 5, 8),
          ),
        );
    await c.read(occurrenceSyncProvider).run();
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('from the task list to done: ${platform.name}', (tester) async {
      final app = await WidgetTestApp.start(
        tester,
        platform: platform,
        setUp: addTask,
      );

      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await app.settle();
      }

      await tap(find.text('Homework'));
      expect(app.location, '/task/1/complete');

      // Nothing typed yet.
      await tap(find.text('Complete'));
      expect(find.text('Enter a task code.'), findsOneWidget);

      // The code is hidden until the user shows it.
      EditableText field() => tester.widget(find.byType(EditableText));
      expect(field().obscureText, isTrue);
      await tap(find.byType(AdaptiveIconButton));
      expect(field().obscureText, isFalse);

      // A wrong code: the user can try again.
      await tester.enterText(find.byType(EditableText), '1357');
      await app.settle();
      await tap(find.text('Complete'));
      expect(find.text('Wrong code'), findsOneWidget);
      await tap(find.text('OK'));
      expect(app.location, '/task/1/complete');
      expect(field().controller.text, isEmpty);

      await tester.enterText(find.byType(EditableText), '2468');
      await app.settle();
      await tap(find.text('Complete'));
      expect(find.text('Well done!'), findsOneWidget);
      expect(find.textContaining('You earned 3 points.'), findsOneWidget);
      await tap(find.text('OK'));
      expect(app.location, '/');
      expect(find.text('Homework'), findsNothing);

      await app.stop();
    });
  }
}
