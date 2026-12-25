/// The user's language choice.
enum LanguagePreference { system, dutch, english }

/// The user's appearance choice.
enum ThemePreference { system, light, dark }

/// App preferences.
abstract interface class SettingsRepository {
  Stream<LanguagePreference> watchLanguage();

  Future<void> setLanguage(LanguagePreference value);

  Stream<ThemePreference> watchTheme();

  Future<void> setTheme(ThemePreference value);

  /// Whether a task's code may be typed in the scanner instead of scanned.
  /// Off by default; changing it needs the password.
  Stream<bool> watchManualCodeEntry();

  Future<void> setManualCodeEntry({required bool enabled});

  Future<bool> isOnboardingDone();

  Future<void> setOnboardingDone();

  /// Whether this database has claimed the secure storage (iOS Keychain /
  /// Android Keystore). `false` in a new database, also after reinstalling.
  Future<bool> isSecureStorageClaimed();

  Future<void> setSecureStorageClaimed();
}
