import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/backup/backup_format.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';

import '../support/fake_file_exchange.dart';
import '../support/widget_app.dart';

/// Settings → Make backup / Restore backup, with the system file dialogs
/// replaced by a fake.
void main() {
  setUpAll(initTestTimeZone);

  final demo = File('docs/demo/taremo-demo-en.json').readAsBytesSync();

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group(platform.name, () {
      late FakeFileExchange files;

      Future<WidgetTestApp> start(WidgetTester tester) async {
        // Tall enough to show the whole Settings screen.
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        files = FakeFileExchange();
        final app = await WidgetTestApp.start(
          tester,
          platform: platform,
          overrides: [fileExchangeProvider.overrideWithValue(files)],
          setUp: (c) async {
            await c.read(settingsRepositoryProvider).setOnboardingDone();
            await c
                .read(taskRepositoryProvider)
                .save(
                  Task(
                    id: null,
                    name: 'Old task',
                    completion: QrCodeCompletion(CodePhrase.tryParse('old')!),
                    schedule: RecurringSchedule(
                      preset: DailyPreset(const [ClockTime(8, 0)]),
                      startsAt: DateTime.utc(2026),
                    ),
                  ),
                );
          },
        );
        await app.go('/settings');
        return app;
      }

      Future<List<String>> taskNames(WidgetTestApp app) async =>
          (await app.tester.runAsync(
            () => app.container.read(taskRepositoryProvider).getAll(),
          ))!.map((t) => t.name).toList();

      testWidgets('make a backup', (tester) async {
        final app = await start(tester);
        await tester.tap(find.text('Make backup'));
        await app.settle();

        expect(files.savedName, 'taremo-backup-2026-01-05.json');
        final saved = decodeBackup(files.savedBytes!);
        expect(saved.tasks.single.name, 'Old task');
        expect(find.text('Backup saved.'), findsOneWidget);
        await app.stop();
      });

      testWidgets('restore a backup after confirming', (tester) async {
        final app = await start(tester);
        files.toOpen = demo;
        await tester.tap(find.text('Restore backup'));
        await app.settle();

        expect(
          find.textContaining('6 tasks and 4 ladder steps'),
          findsOneWidget,
        );
        await tester.tap(find.text('Replace'));
        await app.settle();

        expect(await taskNames(app), hasLength(6));
        expect(await taskNames(app), isNot(contains('Old task')));
        await app.stop();
      });

      testWidgets('cancelling the confirmation changes nothing', (
        tester,
      ) async {
        final app = await start(tester);
        files.toOpen = demo;
        await tester.tap(find.text('Restore backup'));
        await app.settle();
        await tester.tap(find.text('Cancel'));
        await app.settle();

        expect(await taskNames(app), ['Old task']);
        await app.stop();
      });

      testWidgets('an invalid file is refused', (tester) async {
        final app = await start(tester);
        files.toOpen = utf8.encode('{"hello": "world"}');
        await tester.tap(find.text('Restore backup'));
        await app.settle();

        expect(find.text('Not a taremo backup'), findsOneWidget);
        await tester.tap(find.text('OK'));
        await app.settle();
        expect(await taskNames(app), ['Old task']);
        await app.stop();
      });
    });
  }
}
