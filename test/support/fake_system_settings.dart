import 'package:taremo/domain/repositories/settings_repository.dart';
import 'package:taremo/services/system_settings.dart';

/// [SystemSettings] for tests: the state is set by the test, and opened
/// system screens are recorded.
class FakeSystemSettings implements SystemSettings {
  /// Android 14+ full-screen permission; `null` where it does not apply.
  bool? fullScreen;

  /// Android: battery optimisation off for the app; `null` on iOS.
  bool? batteryUnrestricted;

  /// iOS: the appearance in the Settings app; `null` when not chosen yet.
  ThemePreference? chosenAppearance;

  final opened = <String>[];

  @override
  Future<void> openAppSettings() async => opened.add('app');

  @override
  Future<void> openBatterySettings() async => opened.add('battery');

  @override
  Future<bool?> canUseFullScreenIntent() async => fullScreen;

  @override
  Future<bool?> isIgnoringBatteryOptimizations() async => batteryUnrestricted;

  @override
  Future<ThemePreference?> appearance() async => chosenAppearance;

  @override
  Future<void> setAppearance(ThemePreference value) async =>
      chosenAppearance = value;
}
