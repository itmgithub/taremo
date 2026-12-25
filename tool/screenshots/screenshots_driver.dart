// Walks through the screens of screenshot_app.dart and takes a screenshot of
// the whole device screen (with the status bar) after each one.
//
// Run through tool/screenshots.sh, which sets:
//   SCREENSHOT_PLATFORM  ios | android
//   SCREENSHOT_DEVICE    simulator UDID or adb serial
//   SCREENSHOT_NAME      file name prefix, e.g. iphone-6.9
//   SCREENSHOT_DIR       output folder; files go to <dir>/<language>/

import 'dart:io';
import 'dart:isolate';

import 'package:flutter_driver/flutter_driver.dart';

import '../store_assets/png.dart';

/// Each screenshot: its name and the commands that lead to it.
const List<(String, List<String>)> _shots = [
  ('01-tasks', ['go:/']),
  ('02-scanner', ['go:/scan']),
  ('03-completed', ['scan:plants']),
  ('04-task-code', ['dismiss', 'complete:Homework', _typeCode]),
  ('05-ladder', ['go:/ladder']),
  ('06-history', ['go:/history']),
  ('07-settings', ['go:/settings']),
];

/// Types a task code in the focused field, through the driver itself.
const _typeCode = 'type-code';

Future<void> main() async {
  final env = Platform.environment;
  final platform = env['SCREENSHOT_PLATFORM']!;
  final device = env['SCREENSHOT_DEVICE']!;
  final name = env['SCREENSHOT_NAME']!;
  final dir = env['SCREENSHOT_DIR']!;

  final flattened = <Future<void>>[];
  final driver = await FlutterDriver.connect();
  try {
    // Only English: the stores show these for the other languages too.
    for (final language in ['en']) {
      await _send(driver, 'reset:$language');
      Directory('$dir/$language').createSync(recursive: true);
      for (final (shot, commands) in _shots) {
        for (final command in commands) {
          if (command == _typeCode) {
            await driver.enterText('2468');
          } else {
            await _send(driver, command);
          }
        }
        final path = '$dir/$language/$name-$shot.png';
        await _screenshot(platform, device, path);
        // In the background, while the next screen opens.
        flattened.add(Isolate.run(() => _removeAlpha(path)));
        stdout.writeln('  $path');
      }
    }
    await flattened.wait;
  } finally {
    await driver.close();
  }
}

void _removeAlpha(String path) {
  final file = File(path);
  file.writeAsBytesSync(withoutAlpha(file.readAsBytesSync()));
}

Future<void> _send(FlutterDriver driver, String command) async {
  final answer = await driver.requestData(command);
  if (answer != 'ok') throw StateError(answer);
}

Future<void> _screenshot(String platform, String device, String path) async {
  if (platform == 'ios') {
    final result = await Process.run('xcrun', [
      'simctl',
      'io',
      device,
      'screenshot',
      path,
    ]);
    if (result.exitCode != 0) throw StateError('${result.stderr}');
    return;
  }
  final process = await Process.start('adb', [
    '-s',
    device,
    'exec-out',
    'screencap',
    '-p',
  ]);
  final file = File(path).openWrite();
  await process.stdout.pipe(file);
  if (await process.exitCode != 0) throw StateError('screencap failed');
}
