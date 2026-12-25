import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// Settings → Permissions: what alarms need, and how to fix it.
class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key});

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen>
    with WidgetsBindingObserver {
  AlarmPermissions? _permissions;

  /// Android: whether battery optimisation is off for taremo.
  bool? _batteryUnrestricted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from the system settings.
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final p = await ref.read(notificationServiceProvider).permissions();
    final battery = await ref
        .read(systemSettingsProvider)
        .isIgnoringBatteryOptimizations();
    if (!mounted) return;
    setState(() {
      _permissions = p;
      _batteryUnrestricted = battery;
    });
  }

  Future<void> _request() async {
    final p = await ref.read(notificationServiceProvider).requestPermissions();
    if (mounted) setState(() => _permissions = p);
    unawaited(ref.read(alarmSchedulerProvider).resync());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = _permissions;

    Widget row(String title, PermissionState state) {
      final granted = state != PermissionState.denied;
      return AdaptiveTile(
        title: title,
        trailingText: granted
            ? l10n.permissionsGranted
            : l10n.permissionsDenied,
        leading: AdaptiveIconBadge(
          granted ? AdaptiveIcons.check : AdaptiveIcons.warning,
          tone: granted ? BadgeTone.accent : BadgeTone.warning,
        ),
      );
    }

    return AdaptiveScaffold(
      title: l10n.permissionsTitle,
      largeTitle: false,
      slivers: [
        SliverList.list(
          children: [
            AdaptiveSection(
              children: [AdaptiveSectionText(l10n.permissionsIntro)],
            ),
            if (p == null)
              const Center(child: AdaptiveProgress())
            else
              AdaptiveSection(
                children: [
                  row(l10n.permissionsNotifications, p.notifications),
                  if (p.exactAlarms != PermissionState.notApplicable)
                    row(l10n.permissionsExactAlarms, p.exactAlarms),
                  if (p.fullScreen != PermissionState.notApplicable)
                    row(l10n.permissionsFullScreen, p.fullScreen),
                  if (!p.allGranted)
                    AdaptiveTile(
                      title: l10n.permissionsRequest,
                      showChevron: false,
                      onTap: _request,
                    ),
                  AdaptiveTile(
                    title: l10n.permissionsOpenSettings,
                    onTap: () => unawaited(
                      ref.read(systemSettingsProvider).openAppSettings(),
                    ),
                  ),
                ],
              ),
            AdaptiveSection(
              header: isCupertino ? null : l10n.permissionsBatteryTitle,
              children: [
                AdaptiveSectionText(
                  isCupertino
                      ? l10n.permissionsIosSilent
                      : l10n.permissionsBatteryBody,
                ),
                if (_batteryUnrestricted case final unrestricted?)
                  AdaptiveTile(
                    title: l10n.permissionsBatteryOptimization,
                    leading: AdaptiveIconBadge(
                      unrestricted
                          ? AdaptiveIcons.check
                          : AdaptiveIcons.battery,
                      tone: unrestricted ? BadgeTone.accent : BadgeTone.warning,
                    ),
                    trailingText: unrestricted
                        ? l10n.permissionsBatteryOff
                        : l10n.permissionsBatteryOn,
                    onTap: () => unawaited(
                      ref.read(systemSettingsProvider).openBatterySettings(),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
