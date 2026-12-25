import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taremo/application/providers.dart';

/// Whether the protected part of Settings is unlocked.
///
/// Unlocked until the user leaves Settings or the app goes to the
/// background.
class UnlockController extends Notifier<bool> {
  @override
  bool build() => false;

  void unlock() => state = true;

  void lock() => state = false;
}

final unlockProvider = NotifierProvider<UnlockController, bool>(
  UnlockController.new,
);

/// Whether a password has been set. Invalidate after changing it.
final hasPasswordProvider = FutureProvider<bool>(
  (ref) => ref.watch(passwordServiceProvider).hasPassword(),
);
