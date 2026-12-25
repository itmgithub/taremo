import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/repositories/drift_settings_repository.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';
import 'package:taremo/services/appearance_setting.dart';
import 'package:taremo/services/system_settings.dart';

import '../support/fake_system_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppearanceSetting', () {
    late AppDatabase db;
    late DriftSettingsRepository settings;
    late FakeSystemSettings system;
    late AppearanceSetting appearance;

    setUp(() {
      db = AppDatabase.memory();
      settings = DriftSettingsRepository(db);
      system = FakeSystemSettings();
      appearance = AppearanceSetting(settings: settings, system: system);
    });
    tearDown(() => db.close());

    test('a choice in the app also shows in the Settings app', () async {
      await appearance.choose(ThemePreference.dark);
      expect(await settings.watchTheme().first, ThemePreference.dark);
      expect(system.chosenAppearance, ThemePreference.dark);
    });

    test('takes over a choice made in the Settings app', () async {
      await appearance.choose(ThemePreference.dark);
      system.chosenAppearance = ThemePreference.light;
      await appearance.sync();
      expect(await settings.watchTheme().first, ThemePreference.light);
    });

    test('nothing chosen in the Settings app: the app keeps its value and '
        'passes it on', () async {
      await settings.setTheme(ThemePreference.dark);
      await appearance.sync();
      expect(await settings.watchTheme().first, ThemePreference.dark);
      expect(system.chosenAppearance, ThemePreference.dark);
    });
  });

  group('MethodChannelSystemSettings', () {
    const channel = MethodChannel('nl.notmi.taremo/system');
    const system = MethodChannelSystemSettings();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('passes the appearance to iOS and reads it back', () async {
      Object? stored;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'setAppearance') stored = call.arguments;
        return call.method == 'getAppearance' ? stored : null;
      });
      expect(await system.appearance(), isNull);
      await system.setAppearance(ThemePreference.light);
      expect(stored, 'light');
      expect(await system.appearance(), ThemePreference.light);
    });

    test('an unknown value counts as not chosen', () async {
      messenger.setMockMethodCallHandler(channel, (_) async => 'purple');
      expect(await system.appearance(), isNull);
    });

    test('does nothing where the platform has no such setting', () async {
      expect(await system.appearance(), isNull);
      await system.setAppearance(ThemePreference.dark);
    });
  });
}
