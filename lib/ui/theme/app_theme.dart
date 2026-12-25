import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Fallback accent when the device offers no dynamic colours.
const Color _seed = Color(0xFF2E7D6B);

/// Material 3 theme for Android; uses Material You colours when available.
ThemeData materialTheme(Brightness brightness, ColorScheme? dynamicScheme) {
  final scheme =
      dynamicScheme ??
      ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
  return ThemeData(colorScheme: scheme, brightness: brightness);
}

/// The brand green of the app icon, readable as text on iOS's backgrounds.
const _accent = CupertinoDynamicColor.withBrightnessAndContrast(
  color: Color(0xFF1F7462),
  darkColor: Color(0xFF63CDB2),
  highContrastColor: Color(0xFF14503F),
  darkHighContrastColor: Color(0xFF8CE6CF),
);

/// Text and icons on [_accent].
const _onAccent = CupertinoDynamicColor.withBrightness(
  color: Color(0xFFFFFFFF),
  darkColor: Color(0xFF00291F),
);

/// Cupertino theme for iOS. A `null` [brightness] follows the system.
CupertinoThemeData cupertinoTheme(Brightness? brightness) => CupertinoThemeData(
  brightness: brightness,
  primaryColor: _accent,
  primaryContrastingColor: _onAccent,
  // One calm background behind the grouped lists, as in the Settings app.
  scaffoldBackgroundColor: CupertinoColors.systemGroupedBackground,
);
