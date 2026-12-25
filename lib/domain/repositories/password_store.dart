import 'package:meta/meta.dart';

/// A stored password hash.
@immutable
final class PasswordHash {
  const PasswordHash({
    required this.hash,
    required this.salt,
    required this.iterations,
  });

  final List<int> hash;
  final List<int> salt;
  final int iterations;
}

/// Wrong password attempts, kept so that restarting the app does not reset
/// the delay.
@immutable
final class PasswordAttempts {
  const PasswordAttempts({required this.failures, required this.lockedUntil});

  /// Wrong attempts since the last right one.
  final int failures;

  /// No new attempt before this moment.
  final DateTime lockedUntil;
}

/// Secure storage for the password hash and the wrong attempts.
abstract interface class PasswordStore {
  Future<PasswordHash?> read();

  Future<void> write(PasswordHash value);

  /// Deletes the hash and the attempts.
  Future<void> delete();

  Future<PasswordAttempts?> readAttempts();

  /// Stores [value]; `null` clears the attempts.
  Future<void> writeAttempts(PasswordAttempts? value);
}
