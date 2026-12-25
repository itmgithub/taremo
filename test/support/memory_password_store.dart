import 'package:taremo/domain/repositories/password_store.dart';
import 'package:taremo/services/password_service.dart';

/// Keeps the password hash and attempts in memory instead of the
/// Keychain/Keystore.
class MemoryPasswordStore implements PasswordStore {
  PasswordHash? value;
  PasswordAttempts? attempts;

  @override
  Future<void> delete() async {
    value = null;
    attempts = null;
  }

  @override
  Future<PasswordAttempts?> readAttempts() async => attempts;

  @override
  Future<void> writeAttempts(PasswordAttempts? value) async => attempts = value;

  @override
  Future<PasswordHash?> read() async => value;

  @override
  Future<void> write(PasswordHash value) async => this.value = value;
}

/// A [PasswordService] for widget tests: in memory, few iterations and no
/// isolate (which a widget test's fake clock cannot wait for).
PasswordService testPasswordService(DateTime Function() now) => PasswordService(
  MemoryPasswordStore(),
  iterations: 1000,
  runInIsolate: false,
  now: now,
);
