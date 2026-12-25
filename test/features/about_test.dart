import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/features/about/about_screen.dart';
import 'package:taremo/services/app_info.dart';
import 'package:taremo/services/external_links.dart';

import '../support/widget_app.dart';

class _FakeAppInfo implements AppInfo {
  @override
  Future<AppVersion> version() async =>
      const AppVersion(version: '1.2.0', buildNumber: '2026122001');
}

class _FakeLinks implements ExternalLinks {
  final emails = <String>[];

  @override
  Future<void> composeEmail(String address) async => emails.add(address);
}

/// The About screen.
void main() {
  setUpAll(initTestTimeZone);

  group('displayVersion', () {
    for (final (version, shown) in [
      ('1.2.0', '1.2'),
      ('1.0.0', '1.0'),
      ('2.10.0', '2.10'),
      ('1.2.3', '1.2.3'),
      ('1.2.10', '1.2.10'),
    ]) {
      test('$version → $shown', () => expect(displayVersion(version), shown));
    }
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('version, developer, and email opens the mail app: '
        '${platform.name}', (tester) async {
      // Tall enough to show every row without scrolling.
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final links = _FakeLinks();
      final app = await WidgetTestApp.start(
        tester,
        platform: platform,
        overrides: [
          appInfoProvider.overrideWithValue(_FakeAppInfo()),
          externalLinksProvider.overrideWithValue(links),
        ],
      );
      await app.go('/settings/about');

      expect(find.text('v1.2 (2026122001)'), findsOneWidget);
      expect(find.text('Mark Feenstra'), findsOneWidget);
      expect(
        find.text('(C)2026 (Nobody Owns The Mess Intentionally)'),
        findsOneWidget,
      );
      expect(find.text('BSD 3-Clause'), findsOneWidget);

      await tester.tap(find.text(developerEmail));
      expect(links.emails, ['taremo@notmi.nl']);

      await app.stop();
    });
  }
}
