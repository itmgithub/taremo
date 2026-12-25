import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/features/scanner/scanner_view.dart';
import 'package:taremo/router.dart';

import '../support/fake_camera.dart';
import '../support/widget_app.dart';

/// The task editor: taking the code over from an existing QR code.
void main() {
  setUpAll(initTestTimeZone);

  late void Function(BarcodeCapture) detect;
  final fakePreview = scannerPreviewProvider.overrideWithValue((
    context, {
    required controller,
    required onDetect,
    required errorBuilder,
  }) {
    detect = onDetect;
    // The real widget: it attaches the controller, which the scanner restarts
    // after a code that cannot be used.
    return MobileScanner(
      controller: controller,
      onDetect: onDetect,
      errorBuilder: errorBuilder,
    );
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('scan the code of a new task: ${platform.name}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      fakeDeniedCamera(tester);
      final app = await WidgetTestApp.start(
        tester,
        platform: platform,
        overrides: [fakePreview],
      );
      await app.go('/settings/tasks/new');

      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await app.settle();
      }

      Future<void> scan(String text) async {
        detect(BarcodeCapture(barcodes: [Barcode(rawValue: text)]));
        await app.settle();
      }

      String code() => tester
          .widget<EditableText>(find.byType(EditableText).at(2))
          .controller
          .text;

      await tester.enterText(find.byType(EditableText).at(0), 'Plants');
      await tap(find.text('Save'));
      expect(find.text('Enter a code word or phrase.'), findsOneWidget);

      // Going back without scanning changes nothing.
      await tap(find.text('Scan QR code'));
      expect(app.location, '/settings/tasks/scan');
      app.container.read(routerProvider).pop();
      await app.settle();
      expect(app.location, '/settings/tasks/new');
      expect(code(), isEmpty);

      // A code that cannot be used is refused; the scanner stays open.
      await tap(find.text('Scan QR code'));
      await scan('BEGIN:VCARD\nEND:VCARD');
      expect(find.text('Code cannot be used'), findsOneWidget);
      await tap(find.text('OK'));
      expect(app.location, '/settings/tasks/scan');

      // Capitals and spaces inside the code are kept, the rest of the editor
      // too, and the error is gone.
      await scan('Water  the PLANTS é\n');
      expect(app.location, '/settings/tasks/new');
      expect(code(), 'Water  the PLANTS é');
      expect(find.text('Plants'), findsOneWidget);
      expect(find.text('Enter a code word or phrase.'), findsNothing);

      await tap(find.text('Save'));
      final tasks = (await tester.runAsync(
        () => app.container.read(taskRepositoryProvider).getAll(),
      ))!;
      expect(
        tasks.single.completion,
        QrCodeCompletion(CodePhrase.tryParse('Water  the PLANTS é')!),
      );
      await app.stop();
    });
  }

  testWidgets('no scan button for a task code', (tester) async {
    final app = await WidgetTestApp.start(
      tester,
      platform: TargetPlatform.android,
    );
    await app.go('/settings/tasks/new');
    await tester.tap(find.text('Task type'));
    await app.settle();
    await tester.tap(find.text('Task code').last);
    await app.settle();
    expect(find.text('Generate'), findsOneWidget);
    expect(find.text('Scan QR code'), findsNothing);
    await app.stop();
  });

  test('the scanner of the editor is behind the password', () {
    expect(isProtectedLocation('/settings/tasks/scan'), isTrue);
  });
}
