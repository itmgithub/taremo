import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../tool/store_assets/png.dart';

/// The PNG helpers of the store image tools.
void main() {
  group('withoutAlpha', () {
    Uint8List png(int alpha) {
      final image = img.Image(width: 3, height: 2, numChannels: 4);
      img.fill(image, color: img.ColorRgba8(10, 20, 30, alpha));
      return img.encodePng(image);
    }

    test('removes the channel and keeps size and colour', () {
      expect(readPngInfo(png(255)).hasAlpha, isTrue);
      final result = withoutAlpha(png(255));
      expect(readPngInfo(result), (width: 3, height: 2, hasAlpha: false));
      final pixel = img.decodePng(result)!.getPixel(0, 0);
      expect([pixel.r, pixel.g, pixel.b], [10, 20, 30]);
    });

    test('refuses a transparent image and other files', () {
      expect(() => withoutAlpha(png(100)), throwsFormatException);
      expect(() => readPngInfo(Uint8List(40)), throwsFormatException);
    });
  });
}
