import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';

import '../support/widget_app.dart';

/// The optional password: without one everything is
/// open; with one only the protected parts of Settings ask for it, and they
/// lock again when you leave Settings or the app goes to the background.
void main() {
  setUpAll(initTestTimeZone);

  const password = 'secret-1';

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group(platform.name, () {
      Future<WidgetTestApp> openSettings(
        WidgetTester tester, {
        required bool withPassword,
      }) async {
        final app = await WidgetTestApp.start(
          tester,
          platform: platform,
          setUp: (c) async {
            if (withPassword) {
              await c.read(passwordServiceProvider).setPassword(password);
            }
          },
        );
        await app.go('/settings');
        return app;
      }

      final passwordPrompt = find.text('Enter password');

      Finder dialogButton(String label) => find.descendant(
        of: find.byType(
          platform == TargetPlatform.iOS ? CupertinoAlertDialog : AlertDialog,
        ),
        matching: find.text(label),
      );

      Future<void> tapTile(WidgetTestApp app, String title) async {
        await app.tester.tap(find.text(title).first);
        await app.settle();
      }

      Future<void> unlockWith(WidgetTestApp app, String text) async {
        await app.tester.enterText(
          find.descendant(
            of: find.byType(
              platform == TargetPlatform.iOS
                  ? CupertinoAlertDialog
                  : AlertDialog,
            ),
            matching: find.byType(EditableText),
          ),
          text,
        );
        await app.tester.tap(dialogButton('Unlock'));
        await app.settle();
      }

      Future<void> sendAppToBackground(WidgetTester tester) async {
        // Through every state, as on a device.
        const away = [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ];
        const back = [
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ];
        away.forEach(tester.binding.handleAppLifecycleStateChanged);
        await tester.pump();
        back.forEach(tester.binding.handleAppLifecycleStateChanged);
      }

      testWidgets('without a password everything is open', (tester) async {
        final app = await openSettings(tester, withPassword: false);

        await tapTile(app, 'Tasks');
        expect(passwordPrompt, findsNothing);
        expect(app.location, '/settings/tasks');

        // Switching apps does not close the screen (no password, no lock).
        await sendAppToBackground(tester);
        await app.settle();
        expect(app.location, '/settings/tasks');

        await app.stop();
      });

      testWidgets('language and appearance never ask for the password', (
        tester,
      ) async {
        final app = await openSettings(tester, withPassword: true);

        await tapTile(app, 'Language');
        expect(passwordPrompt, findsNothing);
        expect(find.text('Nederlands'), findsWidgets);

        await app.stop();
      });

      testWidgets('a protected screen asks for the password', (tester) async {
        final app = await openSettings(tester, withPassword: true);

        // Cancel: stays in Settings.
        await tapTile(app, 'Tasks');
        expect(passwordPrompt, findsOneWidget);
        await tester.tap(dialogButton('Cancel'));
        await app.settle();
        expect(app.location, '/settings');

        // Wrong password: an error with the delay, and the prompt stays.
        await tapTile(app, 'Tasks');
        await unlockWith(app, 'wrong');
        expect(find.text('Wrong password. Try again in 1 s.'), findsOneWidget);
        expect(app.location, '/settings');

        // Too soon: still refused, even with the right password.
        await unlockWith(app, password);
        expect(find.textContaining('Too many attempts'), findsOneWidget);
        expect(app.location, '/settings');

        // After the delay the right password opens the screen.
        app.clock.advance(const Duration(seconds: 2));
        await unlockWith(app, password);
        expect(passwordPrompt, findsNothing);
        expect(app.location, '/settings/tasks');

        // While in Settings, other protected parts no longer ask.
        await app.go('/settings');
        await tapTile(app, 'Score ladder');
        expect(passwordPrompt, findsNothing);
        expect(app.location, '/settings/ladder');

        await app.stop();
      });

      testWidgets('leaving Settings locks it again', (tester) async {
        final app = await openSettings(tester, withPassword: true);
        await tapTile(app, 'Tasks');
        await unlockWith(app, password);
        expect(app.location, '/settings/tasks');

        await app.go('/');
        await app.go('/settings');
        await tapTile(app, 'Tasks');
        expect(passwordPrompt, findsOneWidget);
        expect(app.location, '/settings');

        await app.stop();
      });

      testWidgets('going to the background closes a protected screen', (
        tester,
      ) async {
        final app = await openSettings(tester, withPassword: true);
        await tapTile(app, 'Tasks');
        await unlockWith(app, password);
        expect(app.location, '/settings/tasks');

        await sendAppToBackground(tester);
        await app.settle();
        expect(app.location, '/settings');

        await tapTile(app, 'Tasks');
        expect(passwordPrompt, findsOneWidget);

        await app.stop();
      });

      testWidgets('a protected screen cannot be opened directly', (
        tester,
      ) async {
        final app = await openSettings(tester, withPassword: true);
        await app.go('/settings/security');
        expect(app.location, '/settings');
        await app.go('/settings/tasks/new');
        expect(app.location, '/settings');

        await app.stop();
      });

      testWidgets('resetting points asks for the password', (tester) async {
        // Tall enough to show the whole Settings screen.
        tester.view.physicalSize = const Size(800, 2000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final app = await openSettings(tester, withPassword: true);

        await tapTile(app, 'Reset points');
        expect(passwordPrompt, findsOneWidget);

        await app.stop();
      });
    });
  }
}
