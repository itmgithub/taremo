import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/db/migrations.dart';
import 'package:taremo/data/repositories/drift_ladder_repository.dart';
import 'package:taremo/data/repositories/drift_occurrence_repository.dart';
import 'package:taremo/data/repositories/drift_points_repository.dart';
import 'package:taremo/data/repositories/drift_scan_event_repository.dart';
import 'package:taremo/data/repositories/drift_settings_repository.dart';
import 'package:taremo/data/repositories/drift_task_repository.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/scan_event.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';

import '../drift/taremo/generated/schema.dart';
import '../support/fake_clock.dart';
import '../support/v1_0_data.dart';

/// Databases since v1.0 are converted and keep their data (DEVELOPER.md §9).
void main() {
  final verifier = SchemaVerifier(GeneratedHelper());
  final clock = FakeClock(DateTime.utc(2026, 1, 5, 10));
  final start = DateTime.utc(2026);

  test('the current schema has been exported and is unchanged', () async {
    // Fails after a change in tables.dart without a higher schemaVersion, or
    // without `dart run drift_dev make-migrations`.
    final db = AppDatabase.memory();
    addTearDown(db.close);
    expect(GeneratedHelper.versions.last, db.schemaVersion);
    final exported = AppDatabase(await verifier.startAt(db.schemaVersion));
    addTearDown(exported.close);
    await exported.validateDatabaseSchema();
  });

  for (final version in GeneratedHelper.versions) {
    test('schema $version is upgraded to the current one', () async {
      final db = AppDatabase(await verifier.startAt(version));
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, db.schemaVersion);
    });
  }

  test('all data of v1.0 is kept', () async {
    final schema = await verifier.schemaAt(firstReleasedSchema);
    insertV10Data(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    final tasks = {
      for (final t in await DriftTaskRepository(db, clock).getAll()) t.id: t,
    };
    expect(tasks.keys, unorderedEquals([1, 2, 3, 4, 5, 6]));
    final plants = tasks[1]!;
    expect(plants.name, 'Plants');
    expect(plants.description, 'In the kitchen');
    expect(
      plants.completion,
      QrCodeCompletion(CodePhrase.tryParse('plants é')!),
    );
    expect((plants.points, plants.pointsWindowMinutes), (2, 30));
    expect(plants.repeatAlarm, isTrue);
    expect((plants.repeatIntervalMinutes, plants.repeatCount), (10, 4));
    expect(plants.lateAfterMinutes, 120);
    expect(plants.syncedUntil, DateTime.utc(2026, 1, 5, 9));
    final homework = tasks[2]!;
    expect(
      homework.completion,
      TaskCodeCompletion(CodePhrase.tryParse('2468')!),
    );
    expect(homework.lateAfterMinutes, isNull);
    expect(homework.isActive, isFalse);

    expect(
      [for (var id = 1; id <= 6; id++) tasks[id]!.schedule],
      [
        RecurringSchedule(
          preset: DailyPreset(const [ClockTime(8, 0), ClockTime(20, 30)]),
          startsAt: start,
          endsAt: DateTime.utc(2026, 12, 31, 22, 59),
        ),
        OnceSchedule(DateTime.utc(2026, 2, 1, 15)),
        for (final preset in [
          const IntervalPreset(everyMinutes: 60, fromHour: 8, toHour: 20),
          WeeklyPreset(weekdays: const [2, 5], times: const [ClockTime(19, 0)]),
          MonthlyPreset(days: const [1, 31], times: const [ClockTime(9, 15)]),
          AdvancedPreset(const ['0 8 * * 1-5']),
        ])
          RecurringSchedule(preset: preset, startsAt: start),
      ],
    );

    final occurrences = DriftOccurrenceRepository(db);
    final open = (await occurrences.watchOpen().first).single;
    expect((open.taskId, open.scheduledAt), (1, DateTime.utc(2026, 1, 6, 9)));
    final history = {
      for (final o in await occurrences.watchHistory().first) o.id: o,
    };
    expect(history.keys, unorderedEquals([1, 3]));
    expect(history[1]!.status, OccurrenceStatus.done);
    expect(history[1]!.completedAt, DateTime.utc(2026, 1, 5, 9, 1));
    expect(history[1]!.pointsAwarded, 2);
    expect(history[3]!.status, OccurrenceStatus.missed);
    expect((history[3]!.taskId, history[3]!.taskName), (null, 'Deleted task'));

    expect(await DriftPointsRepository(db, clock).watchTotal().first, 7);
    final ladder = await DriftLadderRepository(db).watchAll().first;
    expect(
      [for (final s in ladder) (s.points, s.name, s.description)],
      [(10, 'Dessert', null), (100, 'Zoo', 'With grandma')],
    );
    final scans = await DriftScanEventRepository(db).watchAll().first;
    expect(
      [for (final s in scans) s.reason],
      [IgnoredScanReason.expired, IgnoredScanReason.tooEarly],
    );

    final settings = DriftSettingsRepository(db);
    expect(await settings.watchLanguage().first, LanguagePreference.dutch);
    expect(await settings.watchTheme().first, ThemePreference.dark);
    expect(await settings.watchManualCodeEntry().first, isTrue);
    expect(await settings.isOnboardingDone(), isTrue);

    expect(
      await db.customSelect('PRAGMA foreign_key_check').get(),
      isEmpty,
      reason: 'a migration broke a reference between tables',
    );
  });

  test('a database of a newer app is refused, not emptied', () async {
    final schema = await verifier.schemaAt(GeneratedHelper.versions.last);
    insertV10Data(schema.rawDatabase);
    schema.rawDatabase.userVersion = GeneratedHelper.versions.last + 1;
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await expectLater(
      DriftTaskRepository(db, clock).getAll(),
      throwsStateError,
    );
    final count = schema.rawDatabase.select('SELECT count(*) AS n FROM tasks');
    expect(count.single['n'], 6);
  });

  test('an upgrade without a migration fails instead of emptying', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    await DriftLadderRepository(db).watchAll().first;
    await expectLater(
      upgradeDatabase(db.createMigrator(), 998, 999),
      throwsA(anything),
    );
    await db.validateDatabaseSchema();
  });
}
