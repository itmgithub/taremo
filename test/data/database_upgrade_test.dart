import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/repositories/drift_task_repository.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';

import '../support/fake_clock.dart';

/// A database of a test version before v1.0 is emptied, so the app starts and
/// works; its data is not converted (DEVELOPER.md §9). Databases since v1.0:
/// see database_migration_test.dart.
void main() {
  for (final version in [1, 2]) {
    test('a database of schema version $version is replaced', () async {
      final raw = sqlite3.openInMemory()
        ..execute(
          'CREATE TABLE tasks (id INTEGER PRIMARY KEY, code_phrase TEXT)',
        )
        ..execute("INSERT INTO tasks (code_phrase) VALUES ('plants')")
        ..execute('PRAGMA user_version = $version');
      final db = AppDatabase(NativeDatabase.opened(raw));
      addTearDown(db.close);
      final tasks = DriftTaskRepository(db, FakeClock(DateTime.utc(2026)));

      expect(await tasks.getAll(), isEmpty);
      await tasks.save(
        Task(
          id: null,
          name: 'Plants',
          completion: QrCodeCompletion(CodePhrase.tryParse('plants')!),
          schedule: OnceSchedule(DateTime.utc(2026, 2)),
        ),
      );
      expect((await tasks.getAll()).single.name, 'Plants');
      expect(raw.userVersion, db.schemaVersion);
    });
  }
}
