// Writes the demo backups (example tasks and score ladder) to docs/demo/:
//
//   flutter test tool/demo/render_demo_backups_test.dart
//
// Restore one in the app with Settings → Restore backup. The files are made
// with the app's own encoder, and test/application/backup_test.dart checks
// that they can still be restored.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/application/backup/backup_format.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';

import 'example_data.dart';

/// Fixed, so the files only change when the example data changes.
final _startsAt = DateTime.utc(2026);
final _createdAt = DateTime.utc(2026, 12, 20);

void main() {
  test('render demo backups', () {
    Directory('docs/demo').createSync(recursive: true);
    for (final dutch in [false, true]) {
      final contents = BackupContents(
        tasks: [
          for (final example in exampleTasks)
            Task(
              id: null,
              name: dutch ? example.nl : example.en,
              completion: exampleCompletion(example),
              schedule: RecurringSchedule(
                preset: example.preset,
                startsAt: _startsAt,
              ),
              points: example.points,
              pointsWindowMinutes: example.window,
              repeatAlarm: example.repeat,
              lateAfterMinutes: example.lateAfter,
            ),
        ],
        ladder: [
          for (final step in exampleLadder)
            LadderStep(
              id: null,
              points: step.points,
              name: dutch ? step.nl : step.en,
            ),
        ],
      );
      File(
        'docs/demo/taremo-demo-${dutch ? 'nl' : 'en'}.json',
      ).writeAsStringSync('${encodeBackup(contents, createdAt: _createdAt)}\n');
    }
  });
}
