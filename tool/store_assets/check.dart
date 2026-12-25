// Checks the size and alpha channel of all store images and
// screenshots:
//
//   dart run tool/store_assets/check.dart

import 'dart:io';

import 'specs.dart';

void main() {
  final problems = [...checkArtwork(), ...checkScreenshots()];
  if (problems.isNotEmpty) {
    stderr.writeln(problems.join('\n'));
    exit(1);
  }
  stdout.writeln('Store images: OK');
}
