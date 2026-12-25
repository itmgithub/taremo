import 'package:taremo/domain/repositories/settings_repository.dart';
import 'package:taremo/services/system_settings.dart';

/// Keeps the appearance in the app and on the app's page in the iOS Settings
/// app the same. On Android there is only the setting in the app.
class AppearanceSetting {
  const AppearanceSetting({required this._settings, required this._system});

  final SettingsRepository _settings;
  final SystemSettings _system;

  /// Chosen in the app: also shown in the Settings app.
  Future<void> choose(ThemePreference value) async {
    await _settings.setTheme(value);
    await _system.setAppearance(value);
  }

  /// At start and when returning to the app: takes over what was chosen in
  /// the Settings app. If nothing was chosen there yet, it gets the app's
  /// value, so both show the same.
  Future<void> sync() async {
    final chosen = await _system.appearance();
    final current = await _settings.watchTheme().first;
    if (chosen == null) {
      await _system.setAppearance(current);
    } else if (chosen != current) {
      await _settings.setTheme(chosen);
    }
  }
}
