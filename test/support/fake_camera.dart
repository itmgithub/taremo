import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the camera plugin (mobile_scanner) in widget tests: camera
/// access is denied, as on a simulator, and no barcodes arrive.
void fakeDeniedCamera(WidgetTester tester) {
  const prefix = 'dev.steenbakker.mobile_scanner/scanner';
  final messenger = tester.binding.defaultBinaryMessenger
    ..setMockMethodCallHandler(
      const MethodChannel('$prefix/method'),
      (call) async => switch (call.method) {
        'state' => 2, // MobileScannerAuthorizationState.denied
        'request' => false,
        _ => null,
      },
    );
  for (final name in ['event', 'deviceOrientation']) {
    messenger.setMockStreamHandler(
      EventChannel('$prefix/$name'),
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
  }
  addTearDown(() {
    messenger.setMockMethodCallHandler(
      const MethodChannel('$prefix/method'),
      null,
    );
    for (final name in ['event', 'deviceOrientation']) {
      messenger.setMockStreamHandler(EventChannel('$prefix/$name'), null);
    }
  });
}
