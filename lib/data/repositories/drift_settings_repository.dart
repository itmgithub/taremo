import 'package:taremo/data/db/database.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';

class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db);

  final AppDatabase _db;

  static const _language = 'language';
  static const _theme = 'theme';
  static const _onboarding = 'onboarding_done';
  static const _manualCodeEntry = 'manual_code_entry';
  static const _secureStorageClaimed = 'secure_storage_claimed';

  Stream<String?> _watch(String key) =>
      (_db.select(_db.settings)..where((s) => s.key.equals(key)))
          .watchSingleOrNull()
          .map((row) => row?.value);

  Future<void> _write(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  static T _byName<T extends Enum>(List<T> values, String? name, T fallback) =>
      values.where((v) => v.name == name).firstOrNull ?? fallback;

  @override
  Stream<LanguagePreference> watchLanguage() => _watch(_language).map(
    (v) => _byName(LanguagePreference.values, v, LanguagePreference.system),
  );

  @override
  Future<void> setLanguage(LanguagePreference value) =>
      _write(_language, value.name);

  @override
  Stream<ThemePreference> watchTheme() => _watch(_theme)
      .map((v) => _byName(ThemePreference.values, v, ThemePreference.system));

  @override
  Future<void> setTheme(ThemePreference value) => _write(_theme, value.name);

  @override
  Stream<bool> watchManualCodeEntry() =>
      _watch(_manualCodeEntry).map((v) => v == 'true');

  @override
  Future<void> setManualCodeEntry({required bool enabled}) =>
      _write(_manualCodeEntry, '$enabled');

  @override
  Future<bool> isOnboardingDone() async =>
      await _watch(_onboarding).first == 'true';

  @override
  Future<void> setOnboardingDone() => _write(_onboarding, 'true');

  @override
  Future<bool> isSecureStorageClaimed() async =>
      await _watch(_secureStorageClaimed).first == 'true';

  @override
  Future<void> setSecureStorageClaimed() =>
      _write(_secureStorageClaimed, 'true');
}
