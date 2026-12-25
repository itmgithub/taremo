import 'dart:async';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:taremo/domain/repositories/password_store.dart';

/// Result of checking a password.
sealed class PasswordCheck {
  const PasswordCheck();
}

/// The password is correct (or no password is set).
final class PasswordAccepted extends PasswordCheck {
  const PasswordAccepted();
}

/// The password is wrong; the next attempt is possible after [retryAfter].
final class PasswordRejected extends PasswordCheck {
  const PasswordRejected(this.retryAfter);

  final Duration retryAfter;
}

/// Too many attempts; wait [remaining] before trying again.
final class PasswordLockedOut extends PasswordCheck {
  const PasswordLockedOut(this.remaining);

  final Duration remaining;
}

/// Sets and verifies the optional password.
///
/// Uses PBKDF2-HMAC-SHA256 with a random 16-byte salt. Hashing runs in a
/// separate isolate so the UI stays responsive. After a wrong attempt the
/// next one is delayed: 1 s, 2 s, 4 s … up to 30 s. The attempts are stored,
/// so restarting the app does not reset the delay.
class PasswordService {
  PasswordService(
    this._store, {
    this.iterations = defaultIterations,
    this.runInIsolate = true,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const defaultIterations = 210000;
  static const _maxDelay = Duration(seconds: 30);

  final PasswordStore _store;
  final int iterations;

  /// Whether hashing runs in a separate isolate. Widget tests turn this off:
  /// a test's fake clock cannot wait for another isolate.
  final bool runInIsolate;
  final DateTime Function() _now;

  Future<bool> hasPassword() async => await _store.read() != null;

  Future<void> setPassword(String password) async {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final hash = await _derive(password, salt, iterations);
    await _store.write(
      PasswordHash(hash: hash, salt: salt, iterations: iterations),
    );
    await _store.writeAttempts(null);
  }

  Future<void> removePassword() => _store.delete();

  Future<PasswordCheck> verify(String password) async {
    var attempts = await _store.readAttempts();
    final now = _now();
    if (attempts != null && attempts.lockedUntil.isAfter(now.add(_maxDelay))) {
      // The clock was turned back after the attempt: never wait longer
      // than the longest delay.
      attempts = PasswordAttempts(
        failures: attempts.failures,
        lockedUntil: now.add(_maxDelay),
      );
      await _store.writeAttempts(attempts);
    }
    if (attempts != null && now.isBefore(attempts.lockedUntil)) {
      return PasswordLockedOut(attempts.lockedUntil.difference(now));
    }
    final stored = await _store.read();
    if (stored == null) return const PasswordAccepted();
    final hash = await _derive(password, stored.salt, stored.iterations);
    if (_constantTimeEquals(hash, stored.hash)) {
      if (attempts != null) await _store.writeAttempts(null);
      return const PasswordAccepted();
    }
    final failures = (attempts?.failures ?? 0) + 1;
    final seconds = min(pow(2, failures - 1).toInt(), _maxDelay.inSeconds);
    final delay = Duration(seconds: seconds);
    await _store.writeAttempts(
      PasswordAttempts(failures: failures, lockedUntil: _now().add(delay)),
    );
    return PasswordRejected(delay);
  }

  Future<List<int>> _derive(String password, List<int> salt, int iterations) {
    Future<List<int>> derive() async {
      final algorithm = Pbkdf2.hmacSha256(iterations: iterations, bits: 256);
      final key = await algorithm.deriveKeyFromPassword(
        password: password,
        nonce: salt,
      );
      return await key.extractBytes();
    }

    return runInIsolate ? Isolate.run(derive) : derive();
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
