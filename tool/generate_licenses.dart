// Generates assets/third_party_licenses.json: name, version, license name
// and full license text of every runtime dependency.
//
// Run after every change to pubspec.yaml / pubspec.lock:
//   dart run tool/generate_licenses.dart
//
// Only packages reachable from `dependencies` are included (not
// dev_dependencies). Flutter, the Dart SDK and bundled native libraries are
// added explicitly.

import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

Future<void> main() async {
  final root = Directory.current;
  final flutterRoot = _flutterRoot();
  final lock =
      loadYaml(File('${root.path}/pubspec.lock').readAsStringSync()) as YamlMap;
  final lockPackages = (lock['packages'] as YamlMap).cast<String, YamlMap>();
  final config = jsonDecode(
    File('${root.path}/.dart_tool/package_config.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final packageDirs = <String, Directory>{
    for (final p in (config['packages']! as List).cast<Map<String, Object?>>())
      p['name']! as String: Directory.fromUri(
        Uri.parse(p['rootUri']! as String).isAbsolute
            ? Uri.parse(p['rootUri']! as String)
            : root.uri.resolve('.dart_tool/').resolve(p['rootUri']! as String),
      ),
  };

  // Runtime closure, starting from the app's direct dependencies.
  final pubspec =
      loadYaml(File('${root.path}/pubspec.yaml').readAsStringSync()) as YamlMap;
  final queue = [...(pubspec['dependencies'] as YamlMap).keys.cast<String>()];
  final seen = <String>{};
  while (queue.isNotEmpty) {
    final name = queue.removeLast();
    if (!seen.add(name)) continue;
    final dir = packageDirs[name];
    if (dir == null) continue;
    final spec = File('${dir.path}/pubspec.yaml');
    if (!spec.existsSync()) continue;
    final deps = (loadYaml(spec.readAsStringSync()) as YamlMap)['dependencies'];
    if (deps is YamlMap) queue.addAll(deps.keys.cast<String>());
  }

  final entries = <Map<String, String>>[];
  for (final name in seen.toList()..sort()) {
    final info = lockPackages[name];
    // SDK packages (flutter, flutter_localizations, sky_engine …) are
    // covered by the Flutter entry below.
    if (info == null || info['source'] == 'sdk') continue;
    final dir = packageDirs[name]!;
    final text = _licenseText(dir);
    entries.add({
      'name': name,
      'version': '${info['version']}',
      'license': _licenseName(text),
      'text': text,
    });
  }

  final versionJson = jsonDecode(
    File('$flutterRoot/bin/cache/flutter.version.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final dartVersion = File('$flutterRoot/bin/cache/dart-sdk/version')
      .readAsStringSync()
      .trim();
  entries
    ..add({
      'name': 'Flutter',
      'version': '${versionJson['frameworkVersion']}',
      'license': 'BSD-3-Clause',
      'text': File('$flutterRoot/LICENSE').readAsStringSync().trim(),
    })
    ..add({
      'name': 'Dart SDK',
      'version': dartVersion,
      'license': 'BSD-3-Clause',
      'text': File('$flutterRoot/bin/cache/dart-sdk/LICENSE')
          .readAsStringSync()
          .trim(),
    })
    ..add({
      'name': 'SQLite',
      'version': _bundledSqliteVersion(root),
      'license': 'Public domain',
      'text':
          'SQLite is in the public domain. '
          'See https://sqlite.org/copyright.html',
    })
    ..sort(
      (a, b) => a['name']!.toLowerCase().compareTo(b['name']!.toLowerCase()),
    );

  final out = File('${root.path}/assets/third_party_licenses.json');
  await out.parent.create(recursive: true);
  await out.writeAsString(
    '${const JsonEncoder.withIndent('  ').convert(entries)}\n',
  );
  stdout.writeln('Wrote ${entries.length} entries to ${out.path}');
}

String _flutterRoot() {
  final env = Platform.environment['FLUTTER_ROOT'];
  if (env != null) return env;
  // `dart` lives in <flutter>/bin/cache/dart-sdk/bin/dart.
  final dart = File(Platform.resolvedExecutable);
  return dart.parent.parent.parent.parent.parent.path;
}

String _licenseText(Directory dir) {
  for (final name in ['LICENSE', 'LICENSE.md', 'LICENSE.txt', 'COPYING']) {
    final file = File('${dir.path}/$name');
    if (file.existsSync()) return file.readAsStringSync().trim();
  }
  return "See the package's repository for its license.";
}

String _licenseName(String text) {
  final t = text.toLowerCase();
  if (t.contains('apache license') && t.contains('version 2.0')) {
    return 'Apache-2.0';
  }
  if (t.contains('permission is hereby granted, free of charge')) return 'MIT';
  if (t.contains('redistribution and use in source and binary forms')) {
    return t.contains('neither the name') || t.contains('may not be used')
        ? 'BSD-3-Clause'
        : 'BSD-2-Clause';
  }
  if (t.contains('mozilla public license')) return 'MPL-2.0';
  if (t.contains("this software is provided 'as-is'")) return 'Zlib';
  if (t.contains('permission to use, copy, modify, and/or distribute')) {
    return 'ISC';
  }
  return 'Other';
}

/// The version of the SQLite library the `sqlite3` package bundles, read
/// from the library its build hook downloaded into `.dart_tool/`. Falls back
/// to "3" (with a warning) before the first build.
String _bundledSqliteVersion(Directory root) {
  final hooks = Directory('${root.path}/.dart_tool/hooks_runner');
  final pattern = RegExp(r'3\.\d{2}\.\d+');
  if (hooks.existsSync()) {
    for (final file in hooks.listSync(recursive: true).whereType<File>()) {
      final name = file.uri.pathSegments.last;
      if (!name.startsWith('libsqlite3')) continue;
      final match = pattern.firstMatch(latin1.decode(file.readAsBytesSync()));
      if (match != null) return match[0]!;
    }
  }
  stderr.writeln(
    'Warning: SQLite version not found; build the app once (flutter test or '
    'flutter build) and run this again.',
  );
  return '3';
}
