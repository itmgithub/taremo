// Renders the app icon source images into assets/icon/.
//
//   flutter test tool/app_icon/render_app_icon_test.dart
//   dart run flutter_launcher_icons
//   dart run flutter_native_splash:create
//
// The icon is drawn in code so it can be changed and regenerated without
// any image editor: a green gradient with a QR viewfinder and a check mark
// ("scan to complete").

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _size = 1024.0;
const _gradientStart = ui.Color(0xFF3BA88C);
const _gradientEnd = ui.Color(0xFF1B5A4C);
const _white = ui.Color(0xFFFFFFFF);

/// flutter_launcher_icons already insets the adaptive foreground by 16 %,
/// which keeps the motif inside Android's 66 % safe zone; no extra scaling.
const _adaptiveScale = 1.0;

/// Size of the splash image (Android 10/11 and iOS). flutter_native_splash
/// reads it as 4x on Android (90 dp) and 3x on iOS (120 pt).
const _splashSize = 360.0;

/// Corner radius of the splash icon, as a fraction of its size (close to the
/// iOS app icon mask).
const _splashCornerRadius = 0.2237;

void main() {
  test('render app icon images', () async {
    final dir = Directory('assets/icon')..createSync(recursive: true);
    await _write('${dir.path}/icon.png', (c) {
      _paintBackground(c);
      _paintMotif(c, 1);
    });
    await _write('${dir.path}/background.png', _paintBackground);
    await _write(
      '${dir.path}/foreground.png',
      (c) => _paintMotif(c, _adaptiveScale),
    );
    await _write(
      '${dir.path}/monochrome.png',
      (c) => _paintMotif(c, _adaptiveScale),
    );
    // Splash screen before Android 12 and on iOS: the icon with rounded
    // corners on a transparent background. Android 12+ shows the adaptive
    // launcher icon itself.
    await _write('${dir.path}/splash.png', size: _splashSize, (c) {
      c
        ..scale(_splashSize / _size)
        ..clipRRect(
          ui.RRect.fromRectAndRadius(
            const ui.Rect.fromLTWH(0, 0, _size, _size),
            const ui.Radius.circular(_size * _splashCornerRadius),
          ),
        );
      _paintBackground(c);
      _paintMotif(c, 1);
    });
  });
}

Future<void> _write(
  String path,
  void Function(ui.Canvas) paint, {
  double size = _size,
}) async {
  final recorder = ui.PictureRecorder();
  paint(ui.Canvas(recorder));
  final image = await recorder.endRecording().toImage(
    size.toInt(),
    size.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void _paintBackground(ui.Canvas canvas) {
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, _size, _size),
    ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset.zero,
        const ui.Offset(_size, _size),
        [_gradientStart, _gradientEnd],
      ),
  );
}

/// The white viewfinder corners and check mark, scaled around the centre.
void _paintMotif(ui.Canvas canvas, double scale) {
  canvas
    ..save()
    ..translate(_size / 2, _size / 2)
    ..scale(scale)
    ..translate(-_size / 2, -_size / 2);

  final stroke = ui.Paint()
    ..color = _white
    ..style = ui.PaintingStyle.stroke
    ..strokeCap = ui.StrokeCap.round
    ..strokeJoin = ui.StrokeJoin.round
    // Viewfinder: four rounded corners.
    ..strokeWidth = _size * 0.05;
  const inset = _size * 0.2;
  const arm = _size * 0.15;
  const radius = _size * 0.06;
  for (final (x, y, dx, dy) in [
    (inset, inset, 1.0, 1.0),
    (_size - inset, inset, -1.0, 1.0),
    (inset, _size - inset, 1.0, -1.0),
    (_size - inset, _size - inset, -1.0, -1.0),
  ]) {
    final path = ui.Path()
      ..moveTo(x, y + dy * arm)
      ..lineTo(x, y + dy * radius)
      ..quadraticBezierTo(x, y, x + dx * radius, y)
      ..lineTo(x + dx * arm, y);
    canvas.drawPath(path, stroke);
  }

  // Check mark.
  stroke.strokeWidth = _size * 0.075;
  final check = ui.Path()
    ..moveTo(_size * 0.35, _size * 0.52)
    ..lineTo(_size * 0.46, _size * 0.63)
    ..lineTo(_size * 0.66, _size * 0.40);
  canvas
    ..drawPath(check, stroke)
    ..restore();
}
