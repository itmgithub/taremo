import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/services/notifications/notification_service.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_icon_badge.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';
import 'package:taremo/ui/adaptive/platform.dart';

/// Explains the permissions alarms need, before the system asks for them.
/// Shown once, after the first task is saved.
///
/// "Continue" asks for the missing permissions; "Not now" skips. Either way
/// the screen is not shown again; Settings warns while permissions are
/// missing.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  AlarmPermissions? _permissions;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final p = await ref.read(notificationServiceProvider).permissions();
    if (mounted) setState(() => _permissions = p);
  }

  Future<void> _finish({required bool request}) async {
    if (_busy) return;
    setState(() => _busy = true);
    if (request) {
      await ref.read(notificationServiceProvider).requestPermissions();
    }
    await ref.read(settingsRepositoryProvider).setOnboardingDone();
    await ref.read(alarmSchedulerProvider).resync();
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = _permissions;

    Widget item(IconData icon, String title, String body) => AdaptiveTile(
      leading: AdaptiveIconBadge(icon),
      title: title,
      subtitle: body,
    );

    return AdaptiveScaffold(
      title: l10n.onboardingTitle,
      largeTitle: false,
      slivers: [
        SliverList.list(
          children: [
            AdaptiveSection(
              children: [AdaptiveSectionText(l10n.onboardingIntro)],
            ),
            if (p == null)
              const Center(child: AdaptiveProgress())
            else ...[
              AdaptiveSection(
                children: [
                  item(
                    AdaptiveIcons.notifications,
                    l10n.permissionsNotifications,
                    l10n.onboardingNotifications,
                  ),
                  if (p.exactAlarms != PermissionState.notApplicable)
                    item(
                      AdaptiveIcons.alarm,
                      l10n.permissionsExactAlarms,
                      l10n.onboardingExactAlarms,
                    ),
                  if (p.fullScreen != PermissionState.notApplicable)
                    item(
                      AdaptiveIcons.fullScreen,
                      l10n.permissionsFullScreen,
                      l10n.onboardingFullScreen,
                    ),
                ],
              ),
              if (isCupertino)
                AdaptiveSection(
                  children: [AdaptiveSectionText(l10n.permissionsIosSilent)],
                )
              else
                AdaptiveSection(
                  header: l10n.permissionsBatteryTitle,
                  children: [
                    AdaptiveSectionText(l10n.permissionsBatteryBody),
                    AdaptiveTile(
                      leading: AdaptiveIconBadge(AdaptiveIcons.battery),
                      title: l10n.permissionsBatteryOptimization,
                      onTap: () => unawaited(
                        ref.read(systemSettingsProvider).openBatterySettings(),
                      ),
                    ),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AdaptiveButton(
                      label: l10n.onboardingContinue,
                      filled: true,
                      onPressed: _busy
                          ? null
                          : () => unawaited(_finish(request: true)),
                    ),
                    const SizedBox(height: 8),
                    AdaptiveButton(
                      label: l10n.onboardingLater,
                      onPressed: _busy
                          ? null
                          : () => unawaited(_finish(request: false)),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
