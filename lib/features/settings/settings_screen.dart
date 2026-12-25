import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/backup/backup_format.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/application/unlock_controller.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';
import 'package:taremo/features/settings/lock.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/services/notifications/notification_service.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';
import 'package:taremo/ui/adaptive/adaptive_icon_badge.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';

/// Whether all alarm permissions are granted; refreshed on demand.
final FutureProvider<AlarmPermissions> alarmPermissionsProvider =
    FutureProvider.autoDispose<AlarmPermissions>(
      (ref) => ref.watch(notificationServiceProvider).permissions(),
    );

/// Settings. Language and appearance are always available; managing tasks,
/// the ladder, points and history needs the password if one is set.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final UnlockController _unlock;

  @override
  void initState() {
    super.initState();
    _unlock = ref.read(unlockProvider.notifier);
  }

  @override
  void dispose() {
    // Leaving Settings locks it again. Not during dispose itself: providers
    // may not change while the widget tree is being built.
    scheduleMicrotask(_unlock.lock);
    super.dispose();
  }

  Future<void> _protected(Future<void> Function() action) async {
    if (await ensureUnlocked(context, ref)) await action();
  }

  /// Saves the tasks and the ladder to a file the user chooses.
  Future<void> _backup() async {
    final export = ref.read(exportBackupProvider);
    final saved = await ref
        .read(fileExchangeProvider)
        .save(fileName: export.fileName(), bytes: await export());
    if (saved && mounted) {
      showAdaptiveToast(
        context,
        AppLocalizations.of(context).settingsBackupDone,
      );
    }
  }

  /// Replaces the tasks and the ladder by those in a backup file, after
  /// checking the whole file and asking for confirmation.
  Future<void> _restore() async {
    final bytes = await ref.read(fileExchangeProvider).open();
    if (bytes == null || !mounted) return;
    final l10n = AppLocalizations.of(context);
    final contents = _tryDecode(bytes);
    if (contents == null) {
      await showAdaptiveMessage(
        context,
        title: l10n.settingsRestoreInvalidTitle,
        message: l10n.settingsRestoreInvalid,
      );
      return;
    }
    final ok = await showAdaptiveConfirm(
      context,
      title: l10n.settingsRestore,
      message: l10n.settingsRestoreConfirm(
        contents.tasks.length,
        contents.ladder.length,
      ),
      confirmLabel: l10n.settingsRestoreReplace,
      destructive: true,
    );
    if (!ok) return;
    await ref.read(restoreBackupProvider).call(contents);
    if (mounted) showAdaptiveToast(context, l10n.settingsRestoreDone);
  }

  static BackupContents? _tryDecode(List<int> bytes) {
    try {
      return decodeBackup(bytes);
    } on BackupFormatException {
      return null;
    }
  }

  void _open(String path) => unawaited(
    _protected(() async {
      if (mounted) await context.push(path);
    }),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language =
        ref.watch(languagePreferenceProvider).value ??
        LanguagePreference.system;
    final theme =
        ref.watch(themePreferenceProvider).value ?? ThemePreference.system;
    final hasPassword = ref.watch(hasPasswordProvider).value ?? false;
    final unlocked = ref.watch(unlockProvider);
    final permissionsOk =
        ref.watch(alarmPermissionsProvider).value?.allGranted ?? true;
    final settings = ref.read(settingsRepositoryProvider);
    final manualCodeEntry = ref.watch(manualCodeEntryProvider).value ?? false;

    final languages = [
      (LanguagePreference.system, l10n.settingsLanguageSystem),
      (LanguagePreference.dutch, 'Nederlands'),
      (LanguagePreference.english, 'English'),
    ];
    final themes = [
      (ThemePreference.system, l10n.settingsAppearanceSystem),
      (ThemePreference.light, l10n.settingsAppearanceLight),
      (ThemePreference.dark, l10n.settingsAppearanceDark),
    ];
    String label<T>(List<(T, String)> options, T value) =>
        options.firstWhere((o) => o.$1 == value).$2;

    final lockIcon = hasPassword && !unlocked
        ? Icon(
            AdaptiveIcons.lock,
            size: 18,
            color: secondaryTextColor(context),
            semanticLabel: l10n.settingsLocked,
          )
        : null;

    return AdaptiveScaffold(
      title: l10n.settingsTitle,
      slivers: [
        SliverList.list(
          children: [
            AdaptiveSection(
              header: l10n.settingsGeneral,
              children: [
                AdaptiveTile(
                  title: l10n.settingsLanguage,
                  leading: AdaptiveIconBadge(AdaptiveIcons.language),
                  trailingText: label(languages, language),
                  onTap: () async {
                    final choice = await showAdaptiveChoice(
                      context,
                      title: l10n.settingsLanguage,
                      options: languages,
                      selected: language,
                    );
                    if (choice != null) await settings.setLanguage(choice);
                  },
                ),
                AdaptiveTile(
                  title: l10n.settingsAppearance,
                  leading: AdaptiveIconBadge(AdaptiveIcons.appearance),
                  trailingText: label(themes, theme),
                  onTap: () async {
                    final choice = await showAdaptiveChoice(
                      context,
                      title: l10n.settingsAppearance,
                      options: themes,
                      selected: theme,
                    );
                    if (choice != null) {
                      await ref.read(appearanceSettingProvider).choose(choice);
                    }
                  },
                ),
              ],
            ),
            AdaptiveSection(
              header: l10n.settingsManagement,
              footer: l10n.settingsBackupFooter,
              children: [
                AdaptiveTile(
                  title: l10n.settingsTasks,
                  leading: AdaptiveIconBadge(AdaptiveIcons.tasks),
                  trailing: lockIcon,
                  showChevron: true,
                  onTap: () => _open('/settings/tasks'),
                ),
                AdaptiveTile(
                  title: l10n.settingsLadder,
                  leading: AdaptiveIconBadge(AdaptiveIcons.ladder),
                  trailing: lockIcon,
                  showChevron: true,
                  onTap: () => _open('/settings/ladder'),
                ),
                AdaptiveTile(
                  title: l10n.settingsSecurity,
                  leading: AdaptiveIconBadge(AdaptiveIcons.password),
                  trailing: lockIcon,
                  showChevron: true,
                  onTap: () => _open('/settings/security'),
                ),
                AdaptiveSwitchTile(
                  title: l10n.settingsManualCodeEntry,
                  subtitle: l10n.settingsManualCodeEntryHint,
                  value: manualCodeEntry,
                  onChanged: (enabled) => unawaited(
                    _protected(
                      () => settings.setManualCodeEntry(enabled: enabled),
                    ),
                  ),
                ),
                AdaptiveTile(
                  title: l10n.settingsBackup,
                  leading: AdaptiveIconBadge(AdaptiveIcons.backup),
                  showChevron: false,
                  onTap: () => _protected(_backup),
                ),
                AdaptiveTile(
                  title: l10n.settingsRestore,
                  leading: AdaptiveIconBadge(AdaptiveIcons.restore),
                  showChevron: false,
                  onTap: () => _protected(_restore),
                ),
                AdaptiveTile(
                  title: l10n.settingsResetPoints,
                  leading: AdaptiveIconBadge(
                    AdaptiveIcons.resetPoints,
                    tone: BadgeTone.destructive,
                  ),
                  destructive: true,
                  showChevron: false,
                  onTap: () => _protected(() async {
                    if (!context.mounted) return;
                    final ok = await showAdaptiveConfirm(
                      context,
                      title: l10n.settingsResetPoints,
                      message: l10n.settingsResetPointsConfirm,
                      confirmLabel: l10n.settingsResetPoints,
                      destructive: true,
                    );
                    if (!ok) return;
                    await ref.read(resetPointsProvider).call();
                    if (context.mounted) {
                      showAdaptiveToast(context, l10n.settingsResetPointsDone);
                    }
                  }),
                ),
                AdaptiveTile(
                  title: l10n.settingsClearHistory,
                  leading: AdaptiveIconBadge(
                    AdaptiveIcons.clearHistory,
                    tone: BadgeTone.destructive,
                  ),
                  destructive: true,
                  showChevron: false,
                  onTap: () => _protected(() async {
                    if (!context.mounted) return;
                    final ok = await showAdaptiveConfirm(
                      context,
                      title: l10n.settingsClearHistory,
                      message: l10n.settingsClearHistoryConfirm,
                      confirmLabel: l10n.commonDelete,
                      destructive: true,
                    );
                    if (!ok) return;
                    await ref.read(clearHistoryProvider).call();
                    if (context.mounted) {
                      showAdaptiveToast(context, l10n.settingsClearHistoryDone);
                    }
                  }),
                ),
              ],
            ),
            AdaptiveSection(
              header: l10n.settingsInfo,
              footer: permissionsOk ? null : l10n.permissionsWarning,
              children: [
                AdaptiveTile(
                  title: l10n.settingsPermissions,
                  leading: AdaptiveIconBadge(AdaptiveIcons.permissions),
                  trailing: permissionsOk
                      ? null
                      : Icon(
                          AdaptiveIcons.warning,
                          color: warningColor(context),
                        ),
                  showChevron: true,
                  onTap: () async {
                    await context.push('/settings/permissions');
                    ref.invalidate(alarmPermissionsProvider);
                  },
                ),
                AdaptiveTile(
                  title: l10n.settingsAbout,
                  leading: AdaptiveIconBadge(AdaptiveIcons.about),
                  onTap: () => unawaited(context.push('/settings/about')),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
