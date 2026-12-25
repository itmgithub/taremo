import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Hides build errors from users in release builds.
///
/// When a widget throws while building, Flutter puts an [ErrorWidget] in its
/// place: red with the error text in debug and profile builds, a grey box in
/// release builds. In release builds we show nothing instead, so the rest of
/// the screen stays usable and no technical message appears.
/// The error itself is still reported through [FlutterError.onError].
///
/// Debug and profile builds keep Flutter's red error screen for debugging.
void installErrorDisplay({bool releaseMode = kReleaseMode}) {
  if (!releaseMode) return;
  ErrorWidget.builder = (_) => const SizedBox.shrink();
}
