import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';

import '../support/fake_camera.dart';
import '../support/widget_app.dart';

/// The points header above the task list and the
/// messages after scanning a wrong code.
void main() {
  setUpAll(initTestTimeZone);

  Future<void> addPoints(ProviderContainer c, List<int> entries) async {
    for (final points in entries) {
      await c.read(pointsRepositoryProvider).add(points);
    }
  }

  Future<void> addLadder(ProviderContainer c) async {
    for (final (points, name) in [(5, 'Brons'), (10, 'Zilver'), (15, 'Goud')]) {
      await c
          .read(ladderRepositoryProvider)
          .save(LadderStep(id: null, points: points, name: name));
    }
  }

  Future<void> dutch(ProviderContainer c) =>
      c.read(settingsRepositoryProvider).setLanguage(LanguagePreference.dutch);

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group('points header, ${platform.name}', () {
      testWidgets('hidden without points', (tester) async {
        final app = await WidgetTestApp.start(
          tester,
          platform: platform,
          setUp: (c) async {
            await dutch(c);
            await addLadder(c);
          },
        );
        expect(find.textContaining('punt'), findsNothing);
        await app.stop();
      });

      testWidgets('without a ladder: only the total', (tester) async {
        final app = await WidgetTestApp.start(
          tester,
          platform: platform,
          setUp: (c) async {
            await dutch(c);
            await addPoints(c, [3, 2, 4]);
          },
        );
        expect(find.text('9 punten'), findsOneWidget);
        expect(find.textContaining('trede'), findsNothing);
        await app.stop();
      });

      testWidgets('specification example: 3 + 2 + 4 points, steps 5/10/15', (
        tester,
      ) async {
        final app = await WidgetTestApp.start(
          tester,
          platform: platform,
          setUp: (c) async {
            await dutch(c);
            await addLadder(c);
            await addPoints(c, [3, 2, 4]);
          },
        );
        expect(find.text('9 punten'), findsOneWidget);
        expect(find.text('volgende trede: Zilver (10)'), findsOneWidget);

        // Tapping the header opens the ladder, without a password.
        await tester.tap(find.text('9 punten'));
        await app.settle();
        expect(app.location, '/ladder');

        await app.stop();
      });

      testWidgets('top step reached', (tester) async {
        final app = await WidgetTestApp.start(
          tester,
          platform: platform,
          setUp: (c) async {
            await dutch(c);
            await addLadder(c);
            await addPoints(c, [20]);
          },
        );
        expect(find.text('20 punten'), findsOneWidget);
        expect(find.text('Goud bereikt'), findsOneWidget);
        await app.stop();
      });
    });

    group('scanning a wrong code, ${platform.name}', () {
      Future<WidgetTestApp> openScanner(
        WidgetTester tester,
        String location,
      ) async {
        fakeDeniedCamera(tester);
        final app = await WidgetTestApp.start(
          tester,
          platform: platform,
          setUp: (c) async {
            // Typing the code stands in for the camera.
            await c
                .read(settingsRepositoryProvider)
                .setManualCodeEntry(enabled: true);
            for (final name in ['Plants', 'Dishes']) {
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
          },
        );
        await app.go(location);
        return app;
      }

      Future<void> enterCode(WidgetTestApp app, String code) async {
        await app.tester.tap(find.text('Enter code'));
        await app.settle();
        await app.tester.enterText(find.byType(EditableText), code);
        await app.tester.tap(find.text('OK'));
        await app.settle();
      }

      testWidgets('without camera access the scanner explains why', (
        tester,
      ) async {
        final app = await openScanner(tester, '/scan');
        expect(find.text('Camera access needed'), findsOneWidget);
        expect(find.text('Open Settings'), findsOneWidget);
        await app.stop();
      });

      testWidgets('a code of no task', (tester) async {
        final app = await openScanner(tester, '/scan');
        await enterCode(app, 'nonsense');
        expect(find.text('Unknown code'), findsOneWidget);
        expect(
          find.text('This QR code does not belong to any task.'),
          findsOneWidget,
        );
        await app.stop();
      });

      testWidgets('the code of another task', (tester) async {
        final app = await openScanner(tester, '/scan');
        final plants = (await tester.runAsync(
          () => app.container.read(taskRepositoryProvider).getAll(),
        ))!.firstWhere((t) => t.name == 'Plants');
        await app.go('/task/${plants.id}/complete');

        await enterCode(app, 'dishes');
        expect(find.text('Wrong task'), findsOneWidget);
        expect(
          find.text('This QR code belongs to another task.'),
          findsOneWidget,
        );
        await app.stop();
      });
    });
  }
}
