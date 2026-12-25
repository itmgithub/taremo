import 'package:flutter/foundation.dart';

/// Whether to render Apple-style (Cupertino) UI.
///
/// Uses [defaultTargetPlatform] so widget tests can switch platforms with
/// `debugDefaultTargetPlatformOverride`.
bool get isCupertino =>
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.macOS;
