import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/ui/widgets/error_display.dart';

void main() {
  final original = ErrorWidget.builder;
  tearDown(() => ErrorWidget.builder = original);

  test('release builds show nothing in place of a failed widget', () {
    installErrorDisplay(releaseMode: true);
    final widget = ErrorWidget.builder(
      FlutterErrorDetails(exception: Exception('boom')),
    );
    expect(widget, isA<SizedBox>());
    expect(widget, isNot(isA<ErrorWidget>()));
  });

  test('debug and profile builds keep the error screen', () {
    // Tests run in debug mode.
    installErrorDisplay();
    expect(ErrorWidget.builder, same(original));
  });
}
