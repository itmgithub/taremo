import 'package:flutter/services.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';

/// The system settings and permission state the plugins cannot give us.
abstract interface class SystemSettings {
  /// Opens the app's page in the system Settings app. Does nothing when the
  /// platform does not support it.
  Future<void> openAppSettings();

  /// Android 14+: whether alarms may show full screen over the lock screen.
  /// `null` where that does not apply (older Android, iOS).
  Future<bool?> canUseFullScreenIntent();

  /// Android: whether battery optimisation is off for this app. `null` on
  /// iOS.
  Future<bool?> isIgnoringBatteryOptimizations();

  /// Android: opens the system list of battery optimisation per app.
  Future<void> openBatterySettings();

  /// iOS: the appearance chosen on the app's page in the Settings app.
  /// `null` when nothing was chosen there yet, and on Android.
  Future<ThemePreference?> appearance();

  /// iOS: shows [value] on the app's page in the Settings app. Does nothing
  /// on Android.
  Future<void> setAppearance(ThemePreference value);
}

/// [SystemSettings] via the `nl.notmi.taremo/system` method channel,
/// implemented natively in `MainActivity.kt` and `AppDelegate.swift`.
class MethodChannelSystemSettings implements SystemSettings {
  const MethodChannelSystemSettings();

  static const _channel = MethodChannel('nl.notmi.taremo/system');

  @override
  Future<void> openAppSettings() => _call<void>('openAppSettings');

  @override
  Future<bool?> canUseFullScreenIntent() =>
      _call<bool>('canUseFullScreenIntent');

  @override
  Future<bool?> isIgnoringBatteryOptimizations() =>
      _call<bool>('isIgnoringBatteryOptimizations');

  @override
  Future<void> openBatterySettings() => _call<void>('openBatterySettings');

  @override
  Future<ThemePreference?> appearance() async =>
      ThemePreference.values.asNameMap()[await _call<String>('getAppearance')];

  @override
  Future<void> setAppearance(ThemePreference value) =>
      _call<void>('setAppearance', value.name);

  /// `null` when the platform does not implement [method] (iOS for the
  /// Android-only methods, tests).
  static Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null;
    }
  }
}
