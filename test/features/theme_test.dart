import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';

import '../support/widget_app.dart';

/// Settings → Appearance: System follows the device; Light and Dark do not.
void main() {
  setUpAll(initTestTimeZone);

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('appearance: ${platform.name}', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final app = await WidgetTestApp.start(tester, platform: platform);
      await app.go('/settings');

      Brightness shown() {
        final context = tester.element(find.text('Appearance').first);
        return platform == TargetPlatform.iOS
            ? CupertinoTheme.brightnessOf(context)
            : Theme.of(context).brightness;
      }

      Future<void> choose(String option) async {
        await tester.tap(find.text('Appearance').first);
        await app.settle();
        await tester.tap(find.text(option).last);
        await app.settle();
      }

      expect(shown(), Brightness.dark);
      await choose('Light');
      expect(shown(), Brightness.light);
      await choose('System');
      expect(shown(), Brightness.dark);

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await app.settle();
      expect(shown(), Brightness.light);
      await choose('Dark');
      expect(shown(), Brightness.dark);

      if (platform == TargetPlatform.iOS) {
        // Changed in the Settings app while taremo was in the background.
        expect(app.systemSettings.chosenAppearance, ThemePreference.dark);
        app.systemSettings.chosenAppearance = ThemePreference.light;
        [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ].forEach(tester.binding.handleAppLifecycleStateChanged);
        await app.settle();
        expect(shown(), Brightness.light);
      }

      await app.stop();
    });
  }
}
