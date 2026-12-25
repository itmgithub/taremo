import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/application/use_cases/forget_previous_install_password.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/repositories/drift_settings_repository.dart';
import 'package:taremo/services/password_service.dart';

import '../support/memory_password_store.dart';

/// On iOS the Keychain survives deleting the app. A reinstall must not be
/// locked by the password of the previous installation.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late MemoryPasswordStore store;
  late PasswordService passwords;

  setUp(() {
    store = MemoryPasswordStore();
    passwords = PasswordService(store, iterations: 1000, runInIsolate: false);
  });

  ForgetPreviousInstallPassword forgetFor(AppDatabase db) =>
      ForgetPreviousInstallPassword(
        settings: DriftSettingsRepository(db),
        passwords: passwords,
      );

  test('a new database clears a password left in secure storage', () async {
    // The previous installation set a password; the app was deleted and
    // installed again, so the database is new.
    await passwords.setPassword('old');
    final db = AppDatabase.memory();
    addTearDown(db.close);

    await forgetFor(db).call();

    expect(await passwords.hasPassword(), isFalse);
  });

  test('a password set in this installation stays', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final forget = forgetFor(db);

    await forget.call(); // First start.
    await passwords.setPassword('current');
    await forget.call(); // Every later start.

    expect(await passwords.hasPassword(), isTrue);
  });
}
