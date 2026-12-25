import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';

import '../support/widget_app.dart';

/// Settings → Tasks: swipe a task to the left to delete it, after
/// confirmation.
void main() {
  setUpAll(initTestTimeZone);

  Future<void> addTasks(ProviderContainer c) async {
    for (final name in ['Coffee', 'Lunch']) {
      await c
          .read(taskRepositoryProvider)
          .save(
            Task(
              id: null,
              name: name,
              completion: QrCodeCompletion(
                CodePhrase.tryParse(name.toLowerCase())!,
              ),
              schedule: OnceSchedule(DateTime.utc(2026, 2)),
            ),
          );
    }
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('swipe to delete, with confirmation: ${platform.name}', (
      tester,
    ) async {
      final app = await WidgetTestApp.start(
        tester,
        platform: platform,
        setUp: addTasks,
      );
      await app.go('/settings/tasks');

      Future<List<String>> storedNames() async {
        final tasks = await tester.runAsync(
          () => app.container.read(taskRepositoryProvider).getAll(),
        );
        return [for (final t in tasks!) t.name];
      }

      Finder dialogButton(String label) => find.descendant(
        of: find.byType(
          platform == TargetPlatform.iOS ? CupertinoAlertDialog : AlertDialog,
        ),
        matching: find.text(label),
      );

      Future<void> swipe(String name) async {
        await tester.drag(find.text(name), const Offset(-600, 0));
        await tester.pumpAndSettle();
      }

      // Cancel: the row comes back and nothing is deleted.
      await swipe('Coffee');
      expect(dialogButton('Cancel'), findsOneWidget);
      await tester.tap(dialogButton('Cancel'));
      await app.settle();
      expect(find.text('Coffee'), findsOneWidget);
      expect(await storedNames(), unorderedEquals(['Coffee', 'Lunch']));

      // Confirm: the row disappears and the task is deleted.
      await swipe('Coffee');
      await tester.tap(dialogButton('Delete'));
      await app.settle();
      expect(find.text('Coffee'), findsNothing);
      expect(find.text('Lunch'), findsOneWidget);
      expect(await storedNames(), ['Lunch']);

      await app.stop();
    });
  }
}
