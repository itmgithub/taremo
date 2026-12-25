// Renders the store artwork in English and Dutch into store/:
//
// - google/feature_graphic_<lang>.png: Google Play feature graphic
//   (1024 × 500).
// - apple/app_store_<w>x<h>_<lang>.png: App Store artwork: the product page
//   header (3840 × 1646), search results (3840 × 2560) and the universal
//   image for both (5244 × 2950). Icon and text stay inside Apple's safe
//   area, so they remain visible when the image is cropped.
//
//   flutter test tool/store_assets/render_artwork_test.dart
//
// Uses the app icon (assets/icon/icon.png, made by tool/app_icon) and
// Roboto from the Flutter SDK (Apache License 2.0). The files have no alpha
// channel: the stores refuse it.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'png.dart';

/// The design is drawn at 1024 × 500 and scaled to each output size.
const _designWidth = 1024.0;
const _designHeight = 500.0;
const _gradientStart = ui.Color(0xFF3BA88C);
const _gradientEnd = ui.Color(0xFF1B5A4C);
const _white = ui.Color(0xFFFFFFFF);

const _texts = {'en': 'Alarm. Done. Points.', 'nl': 'Alarm. Gedaan. Punten.'};

/// Apple's safe area per image size.
final _appleArtwork = {
  const ui.Size(5244, 2950): const ui.Rect.fromLTWH(1921, 660, 1402, 962),
  const ui.Size(3840, 1646): const ui.Rect.fromLTWH(1097, 493, 1646, 661),
  const ui.Size(3840, 2560): const ui.Rect.fromLTWH(836, 765, 2168, 1030),
};

void main() {
  test('render feature graphic', () async {
    await _loadRoboto();
    final icon = await _loadImage('assets/icon/icon.png');
    for (final MapEntry(key: language, value: line) in _texts.entries) {
      await _render(
        'store/google/feature_graphic_$language.png',
        _designWidth,
        _designHeight,
        icon,
        line,
      );
      for (final MapEntry(key: size, value: safeArea)
          in _appleArtwork.entries) {
        final (width, height) = (size.width, size.height);
        await _render(
          'store/apple/app_store_${width.toInt()}x${height.toInt()}_$language.png',
          width,
          height,
          icon,
          line,
          safeArea: safeArea,
        );
      }
    }
  });
}

Future<void> _render(
  String path,
  double width,
  double height,
  ui.Image icon,
  String line, {
  ui.Rect? safeArea,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);

  // The design (icon and text) at 1024 × 500, scaled to fit.
  var scale = 1.0;
  var dx = 0.0;
  var dy = 0.0;
  if (safeArea != null) {
    // As large as fits, and as close to the middle as the safe area allows.
    final group = _groupWidth(line);
    final widthScale = safeArea.width / group;
    final heightScale = safeArea.height / _iconSize;
    scale = widthScale < heightScale ? widthScale : heightScale;
    final halfIcon = _iconSize * scale / 2;
    final centerY = (height / 2).clamp(
      safeArea.top + halfIcon,
      safeArea.bottom - halfIcon,
    );
    dx = safeArea.center.dx - (_iconLeft + group / 2) * scale;
    dy = centerY - _designHeight / 2 * scale;
  }
  canvas
    // Background: the icon's gradient, over the whole image.
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width, height),
      ui.Paint()
        ..shader = ui.Gradient.linear(
          ui.Offset.zero,
          ui.Offset(width, height),
          [_gradientStart, _gradientEnd],
        ),
    )
    ..save()
    ..translate(dx, dy)
    ..scale(scale);
  _paint(canvas, icon, line);
  canvas.restore();

  final image = await recorder.endRecording().toImage(
    width.toInt(),
    height.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(withoutAlpha(bytes!.buffer.asUint8List()));
}

const _iconLeft = 96.0;
const _iconSize = 240.0;
const _textLeft = 400.0;

/// Width of icon plus text, from the icon's left edge to the end of the
/// longest line of text.
double _groupWidth(String line) {
  final widest = [
    _name(),
    _tagline(),
    _slogan(line),
  ].map((p) => p.longestLine).reduce((a, b) => a > b ? a : b);
  return _textLeft - _iconLeft + widest;
}

ui.Paragraph _name() => _text('taremo', 112, ui.FontWeight.w700, _white);

ui.Paragraph _tagline() =>
    _text('Task Reminder and Motivator', 38, ui.FontWeight.w500, _white);

ui.Paragraph _slogan(String line) =>
    _text(line, 32, ui.FontWeight.w400, const ui.Color(0xDDFFFFFF));

/// Paints icon and text in design coordinates (1024 × 500).
void _paint(ui.Canvas canvas, ui.Image icon, String line) {
  // The icon with rounded corners and a soft shadow.
  const iconSize = _iconSize;
  const iconRect = ui.Rect.fromLTWH(
    _iconLeft,
    (_designHeight - iconSize) / 2,
    iconSize,
    iconSize,
  );
  final rounded = ui.RRect.fromRectAndRadius(
    iconRect,
    const ui.Radius.circular(iconSize * 0.2237),
  );
  canvas
    ..drawRRect(
      rounded.shift(const ui.Offset(0, 10)),
      ui.Paint()
        ..color = const ui.Color(0x55000000)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 18),
    )
    ..save()
    ..clipRRect(rounded)
    ..drawImageRect(
      icon,
      ui.Rect.fromLTWH(0, 0, icon.width.toDouble(), icon.height.toDouble()),
      iconRect,
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    )
    ..restore()
    // A thin white edge, so the icon stands out from the same gradient.
    ..drawRRect(
      rounded,
      ui.Paint()
        ..color = const ui.Color(0x66FFFFFF)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 3,
    );

  // Text to the right of the icon.
  const left = _textLeft;
  final name = _name();
  final tagline = _tagline();
  final slogan = _slogan(line);
  final total = name.height + 4 + tagline.height + 18 + slogan.height;
  var y = (_designHeight - total) / 2;
  canvas.drawParagraph(name, ui.Offset(left, y));
  y += name.height + 4;
  canvas.drawParagraph(tagline, ui.Offset(left, y));
  y += tagline.height + 18;
  canvas.drawParagraph(slogan, ui.Offset(left, y));
}

ui.Paragraph _text(
  String text,
  double size,
  ui.FontWeight weight,
  ui.Color color,
) {
  final builder =
      ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: 'Roboto', maxLines: 1))
        ..pushStyle(
          ui.TextStyle(
            color: color,
            fontSize: size,
            fontWeight: weight,
            fontFamily: 'Roboto',
          ),
        )
        ..addText(text);
  return builder.build()
    ..layout(const ui.ParagraphConstraints(width: _designWidth - 420));
}

Future<void> _loadRoboto() async {
  final fonts =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    final bytes = File('$fonts/Roboto-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.syncValue(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<ui.Image> _loadImage(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}
