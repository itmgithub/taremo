import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';

/// The app's page in the iOS Settings app matches the app.
void main() {
  const bundle = 'ios/Runner/Settings.bundle';

  test('offers exactly the values of ThemePreference', () {
    final plist = File('$bundle/Root.plist').readAsStringSync();
    final values = RegExp(
      r'<key>Values</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(plist)!.group(1)!;
    expect(
      RegExp('<string>(.*?)</string>').allMatches(values).map((m) => m[1]),
      ThemePreference.values.map((v) => v.name),
    );
  });

  for (final language in ['en', 'nl']) {
    test('uses the same texts as the app: $language', () {
      final arb = jsonDecode(
        File('lib/l10n/app_$language.arb').readAsStringSync(),
      ) as Map<String, Object?>;
      final strings = {
        for (final match in RegExp('"(.*)" = "(.*)";').allMatches(
          File('$bundle/$language.lproj/Root.strings').readAsStringSync(),
        ))
          match[1]: match[2],
      };
      expect(strings, {
        'Appearance': arb['settingsAppearance'],
        'System': arb['settingsAppearanceSystem'],
        'Light': arb['settingsAppearanceLight'],
        'Dark': arb['settingsAppearanceDark'],
      });
    });
  }
}
