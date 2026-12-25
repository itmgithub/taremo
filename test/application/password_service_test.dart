import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/services/password_service.dart';

import '../support/memory_password_store.dart';

void main() {
  late DateTime now;
  late MemoryPasswordStore store;
  late PasswordService service;

  setUp(() {
    now = DateTime(2026);
    store = MemoryPasswordStore();
    // Few iterations keep the test fast; production uses the default.
    service = PasswordService(store, iterations: 1000, now: () => now);
  });

  test('no password: everything is accepted', () async {
    expect(await service.hasPassword(), isFalse);
    expect(await service.verify('anything'), isA<PasswordAccepted>());
  });

  test('stores a salted hash, never the password', () async {
    await service.setPassword('secret');
    expect(store.value!.salt, hasLength(16));
    expect(store.value!.hash, hasLength(32));
    expect(String.fromCharCodes(store.value!.hash), isNot(contains('secret')));
    expect(await service.verify('secret'), isA<PasswordAccepted>());
  });

  test('wrong passwords back off exponentially', () async {
    await service.setPassword('secret');
    final first = await service.verify('wrong') as PasswordRejected;
    expect(first.retryAfter, const Duration(seconds: 1));
    expect(await service.verify('secret'), isA<PasswordLockedOut>());

    now = now.add(const Duration(seconds: 1));
    final second = await service.verify('wrong') as PasswordRejected;
    expect(second.retryAfter, const Duration(seconds: 2));

    now = now.add(const Duration(seconds: 2));
    expect(await service.verify('secret'), isA<PasswordAccepted>());
  });

  test('remove password', () async {
    await service.setPassword('secret');
    await service.verify('wrong');
    await service.removePassword();
    expect(await service.hasPassword(), isFalse);
    expect(store.attempts, isNull);
  });

  test('the delay survives a restart of the app', () async {
    await service.setPassword('secret');
    await service.verify('wrong');
    now = now.add(const Duration(seconds: 1));
    await service.verify('wrong'); // Now 2 s.

    // A new service on the same storage, as after restarting the app.
    final restarted = PasswordService(store, iterations: 1000, now: () => now);
    expect(await restarted.verify('secret'), isA<PasswordLockedOut>());

    now = now.add(const Duration(seconds: 2));
    final third = await restarted.verify('wrong') as PasswordRejected;
    expect(third.retryAfter, const Duration(seconds: 4));

    now = now.add(const Duration(seconds: 4));
    expect(await restarted.verify('secret'), isA<PasswordAccepted>());
    expect(store.attempts, isNull);
  });

  test('turning the clock back never locks for more than 30 s', () async {
    await service.setPassword('secret');
    await service.verify('wrong');

    now = now.subtract(const Duration(days: 1));
    final locked = await service.verify('secret') as PasswordLockedOut;
    expect(locked.remaining, const Duration(seconds: 30));

    now = now.add(const Duration(seconds: 30));
    expect(await service.verify('secret'), isA<PasswordAccepted>());
  });
}
