import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:taremo/domain/repositories/password_store.dart';

/// Stores the password hash in the iOS Keychain / Android Keystore.
/// The Keychain item is device-only, so it is not part of
/// iCloud backups.
class SecurePasswordStore implements PasswordStore {
  SecurePasswordStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _storage;
  static const _key = 'password_hash';
  static const _attemptsKey = 'password_attempts';

  @override
  Future<PasswordHash?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    return switch (jsonDecode(raw)) {
      {
        'hash': final String hash,
        'salt': final String salt,
        'iterations': final int iterations,
      } =>
        PasswordHash(
          hash: base64Decode(hash),
          salt: base64Decode(salt),
          iterations: iterations,
        ),
      _ => throw const FormatException('Invalid stored password hash'),
    };
  }

  @override
  Future<void> write(PasswordHash value) => _storage.write(
    key: _key,
    value: jsonEncode({
      'hash': base64Encode(value.hash),
      'salt': base64Encode(value.salt),
      'iterations': value.iterations,
    }),
  );

  @override
  Future<void> delete() async {
    await _storage.delete(key: _key);
    await _storage.delete(key: _attemptsKey);
  }

  @override
  Future<PasswordAttempts?> readAttempts() async {
    final raw = await _storage.read(key: _attemptsKey);
    if (raw == null) return null;
    return switch (jsonDecode(raw)) {
      {'failures': final int failures, 'lockedUntil': final String until}
          when DateTime.tryParse(until) != null =>
        PasswordAttempts(
          failures: failures,
          lockedUntil: DateTime.parse(until),
        ),
      // Unreadable: start over rather than lock the user out.
      _ => null,
    };
  }

  @override
  Future<void> writeAttempts(PasswordAttempts? value) => value == null
      ? _storage.delete(key: _attemptsKey)
      : _storage.write(
          key: _attemptsKey,
          value: jsonEncode({
            'failures': value.failures,
            'lockedUntil': value.lockedUntil.toUtc().toIso8601String(),
          }),
        );
}
