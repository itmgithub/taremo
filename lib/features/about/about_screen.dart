import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/features/about/third_party_screen.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_icon_badge.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';

const developerName = 'Mark Feenstra';
const copyrightText = '(C)2026 (Nobody Owns The Mess Intentionally)';
const developerEmail = 'taremo@notmi.nl';

/// "X.Y.0" → "X.Y"; other versions are shown as they are.
String displayVersion(String version) =>
    version.endsWith('.0') && version.split('.').length == 3
    ? version.substring(0, version.length - 2)
    : version;

/// About: version, developer, license and third-party software.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final info = ref.watch(appVersionProvider).value;
    final hasThirdParty =
        (ref.watch(thirdPartyLicensesProvider).value ?? const []).isNotEmpty;

    void openText(String title, String asset) =>
        unawaited(context.push('/settings/about/text', extra: (title, asset)));

    return AdaptiveScaffold(
      title: l10n.aboutTitle,
      slivers: [
        SliverList.list(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  // The app icon with rounded corners; the name is below it.
                  Image.asset(
                    'assets/icon/splash.png',
                    width: 88,
                    height: 88,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.appTitle,
                    style: bodyStyle(context)
                        .copyWith(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    l10n.aboutTagline,
                    style: TextStyle(color: backgroundTextColor(context)),
                  ),
                ],
              ),
            ),
            AdaptiveSection(
              children: [
                AdaptiveTile(
                  title: l10n.aboutVersion,
                  trailingText: info == null
                      ? '…'
                      : l10n.aboutVersionValue(
                          displayVersion(info.version),
                          info.buildNumber,
                        ),
                ),
                AdaptiveTile(
                  title: l10n.aboutDeveloper,
                  trailingText: developerName,
                ),
                AdaptiveTile(
                  title: l10n.aboutCopyright,
                  subtitle: copyrightText,
                ),
                AdaptiveTile(
                  title: l10n.aboutEmail,
                  trailingText: developerEmail,
                  leading: AdaptiveIconBadge(AdaptiveIcons.mail),
                  onTap: () => unawaited(
                    ref
                        .read(externalLinksProvider)
                        .composeEmail(developerEmail),
                  ),
                ),
              ],
            ),
            AdaptiveSection(
              children: [
                AdaptiveTile(
                  title: l10n.aboutLicense,
                  trailingText: 'BSD 3-Clause',
                  onTap: () => openText(l10n.aboutLicense, 'LICENSE.txt'),
                ),
                if (hasThirdParty)
                  AdaptiveTile(
                    title: l10n.aboutThirdParty,
                    onTap: () =>
                        unawaited(context.push('/settings/about/third-party')),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
