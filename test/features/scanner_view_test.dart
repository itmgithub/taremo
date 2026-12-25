import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/features/scanner/scanner_view.dart';
import 'package:taremo/features/scanner/viewfinder.dart';

import '../support/fake_camera.dart';
import '../support/widget_app.dart';

/// The scanner with a working (fake) camera image.
void main() {
  setUpAll(initTestTimeZone);

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('scanning the QR code completes the task: ${platform.name}', (
      tester,
    ) async {
      fakeDeniedCamera(tester);
      late void Function(BarcodeCapture) detect;
      final app = await WidgetTestApp.start(
        tester,
        platform: platform,
        overrides: [
          scannerPreviewProvider.overrideWithValue((
            context, {
            required controller,
            required onDetect,
            required errorBuilder,
          }) {
            detect = onDetect;
            return const ColoredBox(color: Color(0xFF333333));
          }),
        ],
        setUp: (c) async {
          await c
              .read(taskRepositoryProvider)
              .save(
                Task(
                  id: null,
                  name: 'Plants',
                  completion: QrCodeCompletion(CodePhrase.tryParse('plants')!),
                  schedule: OnceSchedule(DateTime.utc(2026, 1, 5, 8, 30)),
                  syncedUntil: DateTime.utc(2026, 1, 5, 8),
                ),
              );
          await c.read(occurrenceSyncProvider).run();
        },
      );
      await tester.tap(find.text('Plants'));
      await app.settle();
      expect(app.location, '/task/1/complete');
      expect(find.byType(Viewfinder), findsOneWidget);

      detect(const BarcodeCapture(barcodes: [Barcode(rawValue: 'plants')]));
      await app.settle();
      expect(find.text('Well done!'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await app.settle();
      expect(app.location, '/');
      expect(find.text('Plants'), findsNothing);

      await app.stop();
    });
  }
}
