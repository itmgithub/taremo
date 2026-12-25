import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/application/unlock_controller.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/router.dart';
import 'package:taremo/services/time_zone.dart';
import 'package:taremo/ui/adaptive/platform.dart';
import 'package:taremo/ui/theme/app_theme.dart';

const _localizationsDelegates = <LocalizationsDelegate<Object>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];

/// Picks Dutch for a Dutch system language, otherwise English.
Locale _resolveLocale(Locale? locale, Iterable<Locale> supported) =>
    resolveSupportedLocale(locale);

/// The app root: a `CupertinoApp` on iOS, a `MaterialApp` on Android.
class TaremoApp extends ConsumerStatefulWidget {
  const TaremoApp({super.key});

  @override
  ConsumerState<TaremoApp> createState() => _TaremoAppState();
}

class _TaremoAppState extends ConsumerState<TaremoApp> {
  late final AppLifecycleListener _lifecycle;
  Timer? _minuteTimer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        unawaited(_catchUp());
        // It may have been changed in the iOS Settings app.
        unawaited(ref.read(appearanceSettingProvider).sync());
        _startTimer();
      },
      onPause: () {
        // The protected part of Settings locks when the app is left.
        ref.read(unlockProvider.notifier).lock();
        _minuteTimer?.cancel();
      },
    );
    _startTimer();
  }

  /// After returning to the app: the time zone may have changed (travel),
  /// then occurrences and alarms are brought up to date.
  Future<void> _catchUp() async {
    await refreshLocalTimeZone();
    await ref.read(afterChangeProvider).call();
  }

  /// While the app is open, overdue moments are detected every minute.
  void _startTimer() {
    _minuteTimer?.cancel();
    _minuteTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => unawaited(ref.read(occurrenceSyncProvider).run()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _minuteTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(chosenLocaleProvider);
    final themePref =
        ref.watch(themePreferenceProvider).value ?? ThemePreference.system;

    // Notification texts follow the language.
    ref.listen(effectiveLocaleProvider, (_, _) {
      unawaited(ref.read(alarmSchedulerProvider).resync());
    });

    if (isCupertino) {
      return CupertinoApp.router(
        title: 'taremo',
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: _localizationsDelegates,
        localeResolutionCallback: _resolveLocale,
        theme: cupertinoTheme(switch (themePref) {
          ThemePreference.light => Brightness.light,
          ThemePreference.dark => Brightness.dark,
          ThemePreference.system => null,
        }),
      );
    }
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) => MaterialApp.router(
        title: 'taremo',
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: _localizationsDelegates,
        localeResolutionCallback: _resolveLocale,
        theme: materialTheme(Brightness.light, lightDynamic?.harmonized()),
        darkTheme: materialTheme(Brightness.dark, darkDynamic?.harmonized()),
        themeMode: switch (themePref) {
          ThemePreference.light => ThemeMode.light,
          ThemePreference.dark => ThemeMode.dark,
          ThemePreference.system => ThemeMode.system,
        },
      ),
    );
  }
}
