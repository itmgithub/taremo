import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

/// Guards assets/third_party_licenses.json: every
/// runtime dependency is listed with its current version and a license.
/// When this fails, run `dart run tool/generate_licenses.dart`.
void main() {
  final entries = [
    for (final e in jsonDecode(
      File('assets/third_party_licenses.json').readAsStringSync(),
    ) as List)
      (e as Map).cast<String, String>(),
  ];
  final byName = {for (final e in entries) e['name']!: e};
  final lock =
      (loadYaml(File('pubspec.lock').readAsStringSync()) as YamlMap)['packages']
          as YamlMap;
  final pubspec = loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;

  test('every direct runtime dependency is listed', () {
    final direct = (pubspec['dependencies'] as YamlMap).keys.cast<String>();
    final missing = [
      for (final name in direct)
        if ((lock[name] as YamlMap?)?['source'] != 'sdk' &&
            !byName.containsKey(name))
          name,
    ];
    expect(missing, isEmpty, reason: 'Run tool/generate_licenses.dart');
  });

  test('versions match pubspec.lock', () {
    final stale = [
      for (final e in entries)
        if (lock[e['name']] case final YamlMap info
            when '${info['version']}' != e['version'])
          '${e['name']}: ${e['version']} ≠ ${info['version']}',
    ];
    expect(stale, isEmpty, reason: 'Run tool/generate_licenses.dart');
  });

  test('every entry has a recognised license and its text', () {
    for (final e in entries) {
      expect(e['text'], isNotEmpty, reason: e['name']);
      expect(
        e['license'],
        isNot(anyOf('Other', 'Unknown', '')),
        reason: e['name'],
      );
    }
  });

  test('Flutter, the Dart SDK and SQLite are listed', () {
    final fvmrc =
        jsonDecode(File('.fvmrc').readAsStringSync()) as Map<String, Object?>;
    expect(byName['Flutter']?['version'], fvmrc['flutter']);
    expect(byName['Dart SDK']?['version'], matches(RegExp(r'^\d+\.\d+\.\d+')));
    expect(byName['SQLite']?['version'], matches(RegExp(r'^3\.\d+\.\d+$')));
  });
}
