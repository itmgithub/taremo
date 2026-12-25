// What the stores accept, checked on December 24, 2026:
// - https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications
// - https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/
// - https://support.google.com/googleplay/android-developer/answer/9866151

import 'dart:io';

import 'png.dart';

/// Artwork in git: path without language and extension, and its size.
const artwork = {
  'store/apple/app_store_5244x2950': (5244, 2950),
  'store/apple/app_store_3840x1646': (3840, 1646),
  'store/apple/app_store_3840x2560': (3840, 2560),
  'store/google/feature_graphic': (1024, 500),
};

const languages = ['en', 'nl'];

/// Google Play's icon, the only image that has an alpha channel.
const playIcon = 'store/google/app_icon_512.png';

/// Screenshot sizes by the first part of the file name.
const screenshotSizes = {
  'iphone-6.9': (1320, 2868),
  'iphone-6.3': (1206, 2622),
  'ipad-13': (2064, 2752),
  'android-phone': (1080, 2424),
  'android-tablet': (1440, 2560),
};

/// Screenshots per device that each store shows at most.
const maxScreenshots = {'apple': 10, 'google': 8};

/// What is wrong with the artwork in git; empty when all is well.
List<String> checkArtwork() => [
  for (final MapEntry(key: path, value: size) in artwork.entries)
    for (final language in languages)
      ..._check(File('${path}_$language.png'), size),
  ..._check(File(playIcon), (512, 512), alpha: true),
  if (File(playIcon).existsSync() && File(playIcon).lengthSync() > 1024 * 1024)
    '$playIcon: larger than 1024 KB',
];

/// What is wrong with the screenshots in docs/screenshots/.
List<String> checkScreenshots() {
  final problems = <String>[];
  for (final MapEntry(key: store, value: maximum) in maxScreenshots.entries) {
    final perSet = <String, int>{};
    final folder = Directory('docs/screenshots/$store');
    if (!folder.existsSync()) continue;
    for (final file in folder.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.png')) continue;
      final name = file.uri.pathSegments.last;
      final device = screenshotSizes.keys.where(name.startsWith).firstOrNull;
      if (device == null) {
        problems.add('${file.path}: unknown device');
        continue;
      }
      problems.addAll(_check(file, screenshotSizes[device]!));
      if (file.lengthSync() > 8 * 1024 * 1024) {
        problems.add('${file.path}: larger than 8 MB');
      }
      final set = '${file.parent.path}/$device';
      perSet[set] = (perSet[set] ?? 0) + 1;
    }
    for (final MapEntry(key: set, value: count) in perSet.entries) {
      if (count > maximum) problems.add('$set: $count, at most $maximum');
    }
  }
  return problems;
}

List<String> _check(File file, (int, int) size, {bool alpha = false}) {
  if (!file.existsSync()) return ['${file.path}: missing'];
  final info = readPngInfo(file.readAsBytesSync());
  final (width, height) = size;
  final found = '${info.width} × ${info.height}';
  return [
    if ((info.width, info.height) != size)
      '${file.path}: $found instead of $width × $height',
    if (info.hasAlpha != alpha)
      '${file.path}: ${alpha ? 'no alpha channel' : 'has an alpha channel'}',
  ];
}
