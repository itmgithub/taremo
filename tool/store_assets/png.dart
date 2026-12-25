// PNG helpers for the store images. The App Store refuses images with an
// alpha channel, and Google Play refuses them for everything but the icon.

import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Size and transparency of a PNG file, read from its header.
typedef PngInfo = ({int width, int height, bool hasAlpha});

/// Reads the header of the PNG file in [bytes].
PngInfo readPngInfo(Uint8List bytes) {
  const signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (bytes.length < 33) throw const FormatException('Not a PNG file');
  for (var i = 0; i < signature.length; i++) {
    if (bytes[i] != signature[i]) throw const FormatException('Not a PNG file');
  }
  final data = ByteData.sublistView(bytes);
  // Colour types 4 (grey) and 6 (RGB) have an alpha channel.
  final colorType = bytes[25];
  return (
    width: data.getUint32(16),
    height: data.getUint32(20),
    hasAlpha: colorType == 4 || colorType == 6,
  );
}

/// The PNG file in [bytes] as a 24-bit PNG without alpha channel. The image
/// must be opaque already: a transparent pixel would get a wrong colour.
Uint8List withoutAlpha(Uint8List bytes) {
  final image = img.decodePng(bytes);
  if (image == null) throw const FormatException('Not a PNG file');
  if (image.numChannels == 4 && image.any((pixel) => pixel.a != 255)) {
    throw const FormatException('The image has transparent pixels');
  }
  return img.encodePng(image.convert(numChannels: 3));
}
