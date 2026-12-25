// Composition root: wires repositories, services and use cases together
// (DEVELOPER.md §4.1, Dependency Injection). Classes receive their
// dependencies through their constructors and do not know Riverpod.

import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taremo/application/use_cases/after_change.dart';
import 'package:taremo/application/use_cases/backup.dart';
import 'package:taremo/application/use_cases/complete_task.dart';
import 'package:taremo/application/use_cases/delete_task.dart';
import 'package:taremo/application/use_cases/forget_previous_install_password.dart';
import 'package:taremo/application/use_cases/maintenance.dart';
import 'package:taremo/application/use_cases/save_task.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/drift_unit_of_work.dart';
import 'package:taremo/data/repositories/drift_ladder_repository.dart';
import 'package:taremo/data/repositories/drift_occurrence_repository.dart';
import 'package:taremo/data/repositories/drift_points_repository.dart';
import 'package:taremo/data/repositories/drift_scan_event_repository.dart';
import 'package:taremo/data/repositories/drift_settings_repository.dart';
import 'package:taremo/data/repositories/drift_task_repository.dart';
import 'package:taremo/data/repositories/secure_password_store.dart';
import 'package:taremo/domain/clock.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/scan_event.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/points/ladder_progress.dart';
import 'package:taremo/domain/repositories/ladder_repository.dart';
import 'package:taremo/domain/repositories/occurrence_repository.dart';
import 'package:taremo/domain/repositories/password_store.dart';
import 'package:taremo/domain/repositories/points_repository.dart';
import 'package:taremo/domain/repositories/scan_event_repository.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';
import 'package:taremo/domain/repositories/task_repository.dart';
import 'package:taremo/domain/repositories/unit_of_work.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/services/app_info.dart';
import 'package:taremo/services/appearance_setting.dart';
import 'package:taremo/services/external_links.dart';
import 'package:taremo/services/file_exchange.dart';
import 'package:taremo/services/notifications/alarm_planning_policy.dart';
import 'package:taremo/services/notifications/alarm_scheduler.dart';
import 'package:taremo/services/notifications/alarm_texts.dart';
import 'package:taremo/services/notifications/local_notification_service.dart';
import 'package:taremo/services/notifications/notification_service.dart';
import 'package:taremo/services/occurrence_sync.dart';
import 'package:taremo/services/password_service.dart';
import 'package:taremo/services/system_clock.dart';
import 'package:taremo/services/system_settings.dart';
import 'package:timezone/timezone.dart' as tz;

// --- Infrastructure ----------------------------------------------------------

/// Overridden in `main()` with the opened database.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

final clockProvider = Provider<Clock>((ref) => const SystemClock());

/// The device's time zone, set in `main()` via `tz.setLocalLocation`.
final locationProvider = Provider<tz.Location Function()>(
  (ref) =>
      () => tz.local,
);

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => LocalNotificationService(ref.watch(systemSettingsProvider)),
);

final systemSettingsProvider = Provider<SystemSettings>(
  (ref) => const MethodChannelSystemSettings(),
);

final fileExchangeProvider = Provider<FileExchange>(
  (ref) => const MethodChannelFileExchange(),
);

final appInfoProvider = Provider<AppInfo>((ref) => const PackageInfoAppInfo());

/// The installed app's version and build number (About screen).
final appVersionProvider = FutureProvider<AppVersion>(
  (ref) => ref.watch(appInfoProvider).version(),
);

final externalLinksProvider = Provider<ExternalLinks>(
  (ref) => const UrlLauncherExternalLinks(),
);

final alarmPolicyProvider = Provider<AlarmPlanningPolicy>(
  (ref) => defaultTargetPlatform == TargetPlatform.iOS
      ? const IosAlarmPlanningPolicy()
      : const AndroidAlarmPlanningPolicy(),
);

// --- Repositories ------------------------------------------------------------

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => DriftTaskRepository(
    ref.watch(databaseProvider),
    ref.watch(clockProvider),
  ),
);

final occurrenceRepositoryProvider = Provider<OccurrenceRepository>(
  (ref) => DriftOccurrenceRepository(ref.watch(databaseProvider)),
);

final pointsRepositoryProvider = Provider<PointsRepository>(
  (ref) => DriftPointsRepository(
    ref.watch(databaseProvider),
    ref.watch(clockProvider),
  ),
);

final ladderRepositoryProvider = Provider<LadderRepository>(
  (ref) => DriftLadderRepository(ref.watch(databaseProvider)),
);

final scanEventRepositoryProvider = Provider<ScanEventRepository>(
  (ref) => DriftScanEventRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => DriftSettingsRepository(ref.watch(databaseProvider)),
);

final unitOfWorkProvider = Provider<UnitOfWork>(
  (ref) => DriftUnitOfWork(ref.watch(databaseProvider)),
);

/// Where the password hash is kept (the Keychain / Android Keystore).
final passwordStoreProvider = Provider<PasswordStore>(
  (ref) => SecurePasswordStore(),
);

final passwordServiceProvider = Provider<PasswordService>(
  (ref) => PasswordService(
    ref.watch(passwordStoreProvider),
    now: ref.watch(clockProvider).now,
  ),
);

final forgetPreviousInstallPasswordProvider =
    Provider<ForgetPreviousInstallPassword>(
      (ref) => ForgetPreviousInstallPassword(
        settings: ref.watch(settingsRepositoryProvider),
        passwords: ref.watch(passwordServiceProvider),
      ),
    );

// --- Language ----------------------------------------------------------------

final languagePreferenceProvider = StreamProvider<LanguagePreference>(
  (ref) => ref.watch(settingsRepositoryProvider).watchLanguage(),
);

final themePreferenceProvider = StreamProvider<ThemePreference>(
  (ref) => ref.watch(settingsRepositoryProvider).watchTheme(),
);

final appearanceSettingProvider = Provider<AppearanceSetting>(
  (ref) => AppearanceSetting(
    settings: ref.watch(settingsRepositoryProvider),
    system: ref.watch(systemSettingsProvider),
  ),
);

/// Whether the scanner offers typing the code (off by default).
final manualCodeEntryProvider = StreamProvider<bool>(
  (ref) => ref.watch(settingsRepositoryProvider).watchManualCodeEntry(),
);

/// The locale chosen in Settings, or `null` to follow the system.
final chosenLocaleProvider = Provider<Locale?>((ref) {
  final pref = ref.watch(languagePreferenceProvider).value;
  return switch (pref) {
    LanguagePreference.dutch => const Locale('nl'),
    LanguagePreference.english => const Locale('en'),
    LanguagePreference.system || null => null,
  };
});

/// Dutch if the system language is Dutch, otherwise English.
Locale resolveSupportedLocale(Locale? requested) =>
    requested?.languageCode == 'nl' ? const Locale('nl') : const Locale('en');

/// The locale the app actually uses.
final effectiveLocaleProvider = Provider<Locale>(
  (ref) => resolveSupportedLocale(
    ref.watch(chosenLocaleProvider) ?? PlatformDispatcher.instance.locale,
  ),
);

final alarmTextsProvider = Provider<AlarmTexts Function()>((ref) {
  return () {
    final l10n = lookupAppLocalizations(ref.read(effectiveLocaleProvider));
    return AlarmTexts(
      defaultBody: l10n.notificationDefaultBody,
      repeatPrefix: l10n.notificationRepeatPrefix,
      completeAction: l10n.notificationCompleteAction,
    );
  };
});

// --- Services ----------------------------------------------------------------

final occurrenceSyncProvider = Provider<OccurrenceSync>(
  (ref) => OccurrenceSync(
    tasks: ref.watch(taskRepositoryProvider),
    occurrences: ref.watch(occurrenceRepositoryProvider),
    unitOfWork: ref.watch(unitOfWorkProvider),
    clock: ref.watch(clockProvider),
    location: ref.watch(locationProvider),
  ),
);

final alarmSchedulerProvider = Provider<AlarmScheduler>(
  (ref) => AlarmScheduler(
    tasks: ref.watch(taskRepositoryProvider),
    occurrences: ref.watch(occurrenceRepositoryProvider),
    notifications: ref.watch(notificationServiceProvider),
    policy: ref.watch(alarmPolicyProvider),
    clock: ref.watch(clockProvider),
    location: ref.watch(locationProvider),
    texts: ref.watch(alarmTextsProvider),
  ),
);

// --- Use cases ---------------------------------------------------------------

/// When the platform's alarm limit (64 on iOS) means alarms reach less than
/// [alarmLimitWarningHorizon] ahead: the last planned alarm. `null` when
/// there is enough room.
final alarmLimitProvider = FutureProvider<DateTime?>((ref) async {
  ref.watch(tasksProvider);
  final until = await ref
      .watch(alarmSchedulerProvider)
      .limitedUntil(ref.read(alarmTextsProvider)());
  final now = ref.read(clockProvider).now();
  return until != null && until.isBefore(now.add(alarmLimitWarningHorizon))
      ? until
      : null;
});

/// Alarms planned at least this far ahead need no warning.
const alarmLimitWarningHorizon = Duration(days: 2);

final afterChangeProvider = Provider<AfterChange>(
  (ref) => AfterChange(
    sync: ref.watch(occurrenceSyncProvider),
    alarms: ref.watch(alarmSchedulerProvider),
  ),
);

final saveTaskProvider = Provider<SaveTask>(
  (ref) => SaveTask(
    tasks: ref.watch(taskRepositoryProvider),
    clock: ref.watch(clockProvider),
    afterChange: ref.watch(afterChangeProvider),
  ),
);

final deleteTaskProvider = Provider<DeleteTask>(
  (ref) => DeleteTask(
    tasks: ref.watch(taskRepositoryProvider),
    afterChange: ref.watch(afterChangeProvider),
  ),
);

final completeTaskProvider = Provider<CompleteTask>(
  (ref) => CompleteTask(
    tasks: ref.watch(taskRepositoryProvider),
    occurrences: ref.watch(occurrenceRepositoryProvider),
    points: ref.watch(pointsRepositoryProvider),
    scanEvents: ref.watch(scanEventRepositoryProvider),
    unitOfWork: ref.watch(unitOfWorkProvider),
    sync: ref.watch(occurrenceSyncProvider),
    afterChange: ref.watch(afterChangeProvider),
    clock: ref.watch(clockProvider),
    location: ref.watch(locationProvider),
  ),
);

final resetPointsProvider = Provider<ResetPoints>(
  (ref) => ResetPoints(points: ref.watch(pointsRepositoryProvider)),
);

final exportBackupProvider = Provider<ExportBackup>(
  (ref) => ExportBackup(
    tasks: ref.watch(taskRepositoryProvider),
    ladder: ref.watch(ladderRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

final restoreBackupProvider = Provider<RestoreBackup>(
  (ref) => RestoreBackup(
    tasks: ref.watch(taskRepositoryProvider),
    ladder: ref.watch(ladderRepositoryProvider),
    unitOfWork: ref.watch(unitOfWorkProvider),
    afterChange: ref.watch(afterChangeProvider),
  ),
);

final clearHistoryProvider = Provider<ClearHistory>(
  (ref) => ClearHistory(
    occurrences: ref.watch(occurrenceRepositoryProvider),
    scanEvents: ref.watch(scanEventRepositoryProvider),
    unitOfWork: ref.watch(unitOfWorkProvider),
    afterChange: ref.watch(afterChangeProvider),
  ),
);

final saveLadderStepProvider = Provider<SaveLadderStep>(
  (ref) => SaveLadderStep(ladder: ref.watch(ladderRepositoryProvider)),
);

final deleteLadderStepProvider = Provider<DeleteLadderStep>(
  (ref) => DeleteLadderStep(ladder: ref.watch(ladderRepositoryProvider)),
);

// --- Data streams for the UI -------------------------------------------------

final tasksProvider = StreamProvider<List<Task>>(
  (ref) => ref.watch(taskRepositoryProvider).watchAll(),
);

final openOccurrencesProvider = StreamProvider<List<Occurrence>>(
  (ref) => ref.watch(occurrenceRepositoryProvider).watchOpen(),
);

final pointsTotalProvider = StreamProvider<int>(
  (ref) => ref.watch(pointsRepositoryProvider).watchTotal(),
);

final ladderStepsProvider = StreamProvider<List<LadderStep>>(
  (ref) => ref.watch(ladderRepositoryProvider).watchAll(),
);

final ladderProgressProvider = Provider<LadderProgress>(
  (ref) => LadderProgress(
    ref.watch(pointsTotalProvider).value ?? 0,
    ref.watch(ladderStepsProvider).value ?? const [],
  ),
);

final historyOccurrencesProvider = StreamProvider<List<Occurrence>>(
  (ref) => ref.watch(occurrenceRepositoryProvider).watchHistory(),
);

final scanEventsProvider = StreamProvider<List<ScanEvent>>(
  (ref) => ref.watch(scanEventRepositoryProvider).watchAll(),
);

/// Ticks every minute so relative times ("Today 18:00", overdue state)
/// stay current while a screen is visible.
final minuteTickProvider = StreamProvider<DateTime>((ref) async* {
  final clock = ref.watch(clockProvider);
  yield clock.now();
  yield* Stream.periodic(const Duration(minutes: 1), (_) => clock.now());
});
