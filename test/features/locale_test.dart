import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';

import '../support/widget_app.dart';

/// Which language the app shows: Dutch for a Dutch system
/// language, English for every other language, unless the user picked one
/// in Settings.
void main() {
  setUpAll(initTestTimeZone);

  group('resolveSupportedLocale', () {
    for (final (requested, expected) in [
      (const Locale('nl'), 'nl'),
      (const Locale('nl', 'NL'), 'nl'),
      (const Locale('nl', 'BE'), 'nl'),
      (const Locale('en', 'US'), 'en'),
      (const Locale('en', 'GB'), 'en'),
      (const Locale('de', 'DE'), 'en'),
      (const Locale('fr'), 'en'),
      (const Locale('fy'), 'en'),
      (null, 'en'),
    ]) {
      test('$requested → $expected', () {
        expect(resolveSupportedLocale(requested), Locale(expected));
      });
    }
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group('app language on ${platform.name}', () {
      for (final (system, choice, settingsTitle) in [
        (const Locale('de', 'DE'), LanguagePreference.system, 'Settings'),
        (const Locale('fr', 'FR'), LanguagePreference.system, 'Settings'),
        (const Locale('en', 'US'), LanguagePreference.system, 'Settings'),
        (const Locale('nl', 'NL'), LanguagePreference.system, 'Instellingen'),
        (const Locale('nl', 'BE'), LanguagePreference.system, 'Instellingen'),
        (const Locale('nl', 'NL'), LanguagePreference.english, 'Settings'),
        (const Locale('de', 'DE'), LanguagePreference.dutch, 'Instellingen'),
      ]) {
        testWidgets('system $system, choice ${choice.name} → $settingsTitle', (
          tester,
        ) async {
          final app = await _openSettings(tester, platform, system, choice);
          expect(find.text(settingsTitle), findsWidgets);
          await app.stop();
        });
      }

      testWidgets('changing the language applies immediately', (tester) async {
        final app = await _openSettings(
          tester,
          platform,
          const Locale('de', 'DE'),
          LanguagePreference.system,
        );
        expect(find.text('Settings'), findsWidgets);

        await _setLanguage(app, LanguagePreference.dutch);
        expect(find.text('Instellingen'), findsWidgets);
        expect(find.text('Settings'), findsNothing);

        await _setLanguage(app, LanguagePreference.english);
        expect(find.text('Settings'), findsWidgets);

        await app.stop();
      });
    });
  }
}

/// Starts the app with [system] as the device language and [choice] in
/// Settings, and opens Settings.
Future<WidgetTestApp> _openSettings(
  WidgetTester tester,
  TargetPlatform platform,
  Locale system,
  LanguagePreference choice,
) async {
  final app = await WidgetTestApp.start(
    tester,
    platform: platform,
    systemLocale: system,
    setUp: (c) => c.read(settingsRepositoryProvider).setLanguage(choice),
  );
  await app.go('/settings');
  return app;
}

Future<void> _setLanguage(WidgetTestApp app, LanguagePreference choice) =>
    app.run(
      () => app.container.read(settingsRepositoryProvider).setLanguage(choice),
    );
