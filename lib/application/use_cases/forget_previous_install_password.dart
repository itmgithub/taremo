import 'package:taremo/domain/repositories/settings_repository.dart';
import 'package:taremo/services/password_service.dart';

/// Removes a password left behind by a previous installation.
///
/// On iOS the Keychain keeps its items when the app is deleted, so after a
/// reinstall the new, empty database would still be locked by the old
/// password, and reinstalling would not help when it is forgotten. The
/// first time a database opens, it claims the secure storage and clears
/// whatever is in it. On Android the Keystore data is deleted with the app,
/// so this changes nothing there.
class ForgetPreviousInstallPassword {
  ForgetPreviousInstallPassword({
    required this._settings,
    required this._passwords,
  });

  final SettingsRepository _settings;
  final PasswordService _passwords;

  Future<void> call() async {
    if (await _settings.isSecureStorageClaimed()) return;
    await _passwords.removePassword();
    await _settings.setSecureStorageClaimed();
  }
}
