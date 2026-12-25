import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/application/backup/backup_format.dart';
import 'package:taremo/domain/completion/completion_attempt.dart';
import 'package:taremo/domain/completion/completion_outcome.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../support/fake_clock.dart';
import '../support/test_app.dart';

void main() {
  late tz.Location ams;
  late TestApp app;

  setUpAll(() {
    tzdata.initializeTimeZones();
    ams = tz.getLocation('Europe/Amsterdam');
  });

  DateTime local(int y, int m, int d, [int h = 0, int min = 0]) =>
      tz.TZDateTime(ams, y, m, d, h, min).toUtc();

  setUp(() => app = TestApp(FakeClock(local(2026, 1, 5, 7)), ams));
  tearDown(() => app.dispose());

  Task task(String code, {String? name, int hour = 8}) => Task(
    id: null,
    name: name ?? code,
    completion: QrCodeCompletion(CodePhrase.tryParse(code)!),
    schedule: RecurringSchedule(
      preset: DailyPreset([ClockTime(hour, 0)]),
      startsAt: local(2026, 1, 1),
    ),
  );

  /// A valid backup as JSON, changed by [edit] before encoding.
  List<int> backupJson(void Function(Map<String, Object?> json) edit) {
    final json = jsonDecode(
      encodeBackup(
        BackupContents(
          tasks: [task('plants')],
          ladder: const [LadderStep(id: null, points: 10, name: 'Movie')],
        ),
        createdAt: local(2026, 1, 5),
      ),
    ) as Map<String, Object?>;
    edit(json);
    return utf8.encode(jsonEncode(json));
  }

  Map<String, Object?> firstTask(Map<String, Object?> json) =>
      (json['tasks']! as List<Object?>).first! as Map<String, Object?>;

  group('format', () {
    test('a backup made by the app restores every field', () {
      final original = Task(
        id: 1,
        name: 'Dentist',
        description: 'Bring the card',
        completion: QrCodeCompletion(CodePhrase.tryParse(' Blue Door ')!),
        schedule: OnceSchedule(local(2026, 2, 3, 14, 30)),
        points: 3,
        pointsWindowMinutes: 45,
        repeatAlarm: true,
        repeatIntervalMinutes: 2,
        repeatCount: 5,
        lateAfterMinutes: 90,
        isActive: false,
        syncedUntil: local(2026, 1, 4),
      );
      const step = LadderStep(
        id: 4,
        points: 25,
        name: 'Movie night',
        description: 'You choose',
      );
      final restored = decodeBackup(
        utf8.encode(
          encodeBackup(
            BackupContents(tasks: [original], ladder: const [step]),
            createdAt: local(2026, 1, 5),
          ),
        ),
      );

      final t = restored.tasks.single;
      // Saved as a new task, without sync state.
      expect(t.id, isNull);
      expect(t.syncedUntil, isNull);
      expect(t.name, 'Dentist');
      expect(t.description, 'Bring the card');
      expect(t.completion, original.completion);
      expect(
        (t.schedule as OnceSchedule).at.isAtSameMomentAs(
          local(2026, 2, 3, 14, 30),
        ),
        isTrue,
      );
      expect(t.points, 3);
      expect(t.pointsWindowMinutes, 45);
      expect(t.repeatAlarm, isTrue);
      expect(t.repeatIntervalMinutes, 2);
      expect(t.repeatCount, 5);
      expect(t.lateAfterMinutes, 90);
      expect(t.isActive, isFalse);

      final s = restored.ladder.single;
      expect(s.id, isNull);
      expect(
        (s.points, s.name, s.description),
        (25, 'Movie night', 'You choose'),
      );
    });

    test('invalid files are refused', () {
      void refused(List<int> bytes) => expect(
        () => decodeBackup(bytes),
        throwsA(isA<BackupFormatException>()),
      );

      refused(utf8.encode('not json'));
      refused(utf8.encode('{"tasks": [], "ladder": []}'));
      refused(utf8.encode('[]'));
      refused(List.filled(maxBackupBytes + 1, 32));
      refused(backupJson((j) => j['version'] = backupFormatVersion + 1));
      refused(backupJson((j) => firstTask(j)['name'] = ' '));
      refused(
        backupJson(
          (j) => firstTask(j)['completion'] = {'type': 'qrCode', 'code': ''},
        ),
      );
      refused(backupJson((j) => firstTask(j).remove('completion')));
      refused(
        backupJson((j) => firstTask(j)['completion'] = {'type': 'unknown'}),
      );
      refused(backupJson((j) => j['version'] = backupFormatVersion - 1));
      // Too late before the last reminder.
      refused(
        backupJson(
          (j) => firstTask(j)
            ..['repeatAlarm'] = true
            ..['lateAfterMinutes'] = 10,
        ),
      );
      refused(backupJson((j) => firstTask(j)['schedule'] = {'type': 'x'}));
      refused(backupJson((j) => firstTask(j)['points'] = 0));
      refused(backupJson((j) => firstTask(j)['repeatCount'] = 9));
      refused(backupJson((j) => firstTask(j)['active'] = 'yes'));
      refused(
        backupJson(
          (j) => (j['tasks']! as List<Object?>).add(Map.of(firstTask(j))),
        ),
      );
      refused(
        backupJson(
          (j) => j['ladder'] = [
            {'points': 10, 'name': 'A'},
            {'points': 10, 'name': 'B'},
          ],
        ),
      );
    });

    test('missing optional fields get the defaults', () {
      final contents = decodeBackup(
        backupJson((j) {
          firstTask(j)
            ..remove('repeatAlarm')
            ..remove('repeatIntervalMinutes')
            ..remove('repeatCount')
            ..remove('lateAfterMinutes')
            ..remove('active');
        }),
      );
      final t = contents.tasks.single;
      expect(t.repeatAlarm, isFalse);
      expect(t.repeatIntervalMinutes, Task.defaultRepeatIntervalMinutes);
      expect(t.repeatCount, Task.defaultRepeatCount);
      expect(t.lateAfterMinutes, Task.defaultLateAfterMinutes);
      expect(t.isActive, isTrue);
    });

    test('a task code and "never too late" are restored', () {
      final completion = TaskCodeCompletion(CodePhrase.tryParse('2468')!);
      final restored = decodeBackup(
        utf8.encode(
          encodeBackup(
            BackupContents(
              // Shared task codes are allowed.
              tasks: [
                for (final name in ['a', 'b'])
                  task(name).copyWith(
                    completion: completion,
                    lateAfterMinutes: () => null,
                  ),
              ],
              ladder: const [],
            ),
            createdAt: local(2026, 1, 5),
          ),
        ),
      );
      expect(restored.tasks.map((t) => t.completion), [completion, completion]);
      expect(restored.tasks.map((t) => t.lateAfterMinutes), [null, null]);
    });

    test('the demo backups in docs/demo/ can be restored', () {
      for (final language in ['en', 'nl']) {
        final contents = decodeBackup(
          File('docs/demo/taremo-demo-$language.json').readAsBytesSync(),
        );
        expect(contents.tasks, hasLength(6), reason: language);
        expect(contents.ladder, hasLength(4), reason: language);
      }
    });
  });

  group('restore', () {
    test('replaces tasks and ladder; keeps points and history', () async {
      // Before: one task, done once (points and history), one ladder step.
      await app.saveTask(task('old').copyWith(points: () => 3));
      await app.ladder.save(
        const LadderStep(id: null, points: 5, name: 'Old step'),
      );
      app.clock.advance(const Duration(hours: 1, minutes: 5)); // 08:05
      await app.completeScan('old');
      final pointsBefore = await app.points.watchTotal().first;
      expect(pointsBefore, 3);
      final historyBefore = await app.occurrences.watchHistory().first;
      expect(historyBefore, hasLength(1));

      final backup = decodeBackup(
        utf8.encode(
          encodeBackup(
            BackupContents(
              tasks: [task('plants', name: 'Plants', hour: 18)],
              ladder: const [LadderStep(id: null, points: 10, name: 'Movie')],
            ),
            createdAt: app.clock.now(),
          ),
        ),
      );
      await app.restoreBackup(backup);

      final tasks = await app.tasks.getAll();
      expect(tasks.map((t) => t.name), ['Plants']);
      final ladder = await app.ladder.watchAll().first;
      expect(ladder.map((s) => s.name), ['Movie']);
      expect(await app.points.watchTotal().first, pointsBefore);
      final history = await app.occurrences.watchHistory().first;
      expect(history.single.taskName, 'old');

      // Alarms are planned for the restored task only.
      final titles = app.notifications.scheduled.values.map((r) => r.title);
      expect(titles, everyElement('Plants'));
      expect(titles, isNotEmpty);
    });

    for (final language in ['en', 'nl']) {
      test('the demo backup works in the app: $language', () async {
        // Monday, January 5, 2026, 07:00.
        await app.restoreBackup(
          decodeBackup(
            File('docs/demo/taremo-demo-$language.json').readAsBytesSync(),
          ),
        );
        final tasks = await app.tasks.getAll();
        expect(tasks, hasLength(6));
        expect(await app.ladder.watchAll().first, hasLength(4));
        expect(
          tasks.map((t) => t.isLateBeforeLastReminder),
          everyElement(false),
        );
        // Every task has an alarm.
        expect(
          app.notifications.scheduled.values.map((r) => r.title).toSet(),
          containsAll(tasks.map((t) => t.name)),
        );

        app.clock.advance(const Duration(hours: 1, minutes: 5)); // 08:05
        expect(await app.completeScan('plants'), isA<Completed>());
        app.clock.advance(const Duration(hours: 8)); // 16:05
        final homework = tasks.singleWhere(
          (t) => t.completion.type == TaskType.taskCode,
        );
        expect(
          await app.completeTask(TypedTaskCode('2468', taskId: homework.id!)),
          isA<Completed>(),
        );
        expect(await app.points.watchTotal().first, 5);
      });
    }

    test('export and restore give the same tasks and ladder', () async {
      await app.saveTask(task('plants', name: 'Plants'));
      await app.saveTask(task('dishes', name: 'Dishes', hour: 19));
      await app.ladder.save(
        const LadderStep(id: null, points: 10, name: 'Movie'),
      );
      final bytes = await app.exportBackup();

      final other = TestApp(FakeClock(app.clock.now()), ams);
      addTearDown(other.dispose);
      await other.restoreBackup(decodeBackup(bytes));

      final names = (await other.tasks.getAll()).map((t) => t.name);
      expect(names, unorderedEquals(['Plants', 'Dishes']));
      expect((await other.ladder.watchAll().first).single.name, 'Movie');
    });

    test('file name has the date', () {
      expect(app.exportBackup.fileName(), 'taremo-backup-2026-01-05.json');
    });
  });
}
