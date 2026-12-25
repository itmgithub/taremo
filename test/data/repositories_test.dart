import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/repositories/drift_ladder_repository.dart';
import 'package:taremo/data/repositories/drift_occurrence_repository.dart';
import 'package:taremo/data/repositories/drift_points_repository.dart';
import 'package:taremo/data/repositories/drift_scan_event_repository.dart';
import 'package:taremo/data/repositories/drift_settings_repository.dart';
import 'package:taremo/data/repositories/drift_task_repository.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/scan_event.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';

import '../support/fake_clock.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  final clock = FakeClock(DateTime.utc(2026, 1, 5, 9));

  setUp(() => db = AppDatabase.memory());
  tearDown(() => db.close());

  Task newTask(String code) => Task(
    id: null,
    name: 'Plants',
    description: 'Water them',
    completion: QrCodeCompletion(CodePhrase.tryParse(code)!),
    schedule: RecurringSchedule(
      preset: DailyPreset(const [ClockTime(8, 0)]),
      startsAt: DateTime.utc(2026),
    ),
    points: 3,
    pointsWindowMinutes: 30,
    repeatAlarm: true,
  );

  test('tasks: save, read back, find by code, update, delete', () async {
    final repo = DriftTaskRepository(db, clock);
    final id = await repo.save(newTask('plants'));
    final loaded = (await repo.getById(id))!;
    expect(loaded.name, 'Plants');
    expect(loaded.schedule, newTask('plants').schedule);
    expect(loaded.points, 3);
    expect(loaded.repeatAlarm, isTrue);
    expect((await repo.findByScanKey('qrCode:plants'))?.id, id);

    await repo.save(loaded.copyWith(name: 'Garden'));
    expect((await repo.getById(id))!.name, 'Garden');

    await repo.delete(id);
    expect(await repo.getById(id), isNull);
  });

  test('tasks: code phrases are unique', () async {
    final repo = DriftTaskRepository(db, clock);
    await repo.save(newTask('same'));
    await expectLater(repo.save(newTask('same')), throwsA(anything));
  });

  test('occurrences: history survives deleting the task', () async {
    final tasks = DriftTaskRepository(db, clock);
    final occurrences = DriftOccurrenceRepository(db);
    final id = await tasks.save(newTask('plants'));
    await occurrences.insertAll([
      Occurrence(
        id: null,
        taskId: id,
        taskName: 'Plants',
        scheduledAt: DateTime.utc(2026, 1, 4, 7),
        status: OccurrenceStatus.missed,
      ),
      Occurrence(
        id: null,
        taskId: id,
        taskName: 'Plants',
        scheduledAt: DateTime.utc(2026, 1, 5, 7),
      ),
    ]);
    final open = await occurrences.getOpenForTask(id);
    expect(open, hasLength(1));
    await occurrences.update(open.single.complete(clock.now(), 3));
    expect(await occurrences.getOpenForTask(id), isEmpty);

    await tasks.delete(id);
    final history = await occurrences.watchHistory().first;
    expect(history, hasLength(2));
    expect(history.first.taskId, isNull);
    expect(history.first.taskName, 'Plants');
    expect(history.first.pointsAwarded, 3);

    await occurrences.clearHistory();
    expect(await occurrences.watchHistory().first, isEmpty);
  });

  test('points: total and reset', () async {
    final repo = DriftPointsRepository(db, clock);
    expect(await repo.watchTotal().first, 0);
    await repo.add(3);
    await repo.add(2);
    await repo.add(4);
    expect(await repo.watchTotal().first, 9);
    await repo.reset();
    expect(await repo.watchTotal().first, 0);
  });

  test('ladder: sorted and unique', () async {
    final repo = DriftLadderRepository(db);
    expect(
      await repo.save(const LadderStep(id: null, points: 10, name: 'Silver')),
      isTrue,
    );
    expect(
      await repo.save(const LadderStep(id: null, points: 5, name: 'Bronze')),
      isTrue,
    );
    expect(
      await repo.save(const LadderStep(id: null, points: 5, name: 'Other')),
      isFalse,
    );
    final steps = await repo.watchAll().first;
    expect(steps.map((s) => s.points), [5, 10]);
    // Saving a step with its own points is not a duplicate.
    expect(
      await repo.save(
        LadderStep(id: steps.first.id, points: 5, name: 'Bronze!'),
      ),
      isTrue,
    );
  });

  test('scan events', () async {
    final repo = DriftScanEventRepository(db);
    await repo.add(
      ScanEvent(
        id: null,
        taskId: null,
        taskName: 'Plants',
        scannedAt: clock.now(),
        reason: IgnoredScanReason.tooEarly,
        relatedAt: DateTime.utc(2026, 1, 6, 7),
      ),
    );
    final events = await repo.watchAll().first;
    expect(events.single.reason, IgnoredScanReason.tooEarly);
    await repo.clear();
    expect(await repo.watchAll().first, isEmpty);
  });

  test('settings: defaults and persistence', () async {
    final repo = DriftSettingsRepository(db);
    expect(await repo.watchLanguage().first, LanguagePreference.system);
    expect(await repo.watchTheme().first, ThemePreference.system);
    await repo.setLanguage(LanguagePreference.dutch);
    await repo.setTheme(ThemePreference.dark);
    expect(await repo.watchLanguage().first, LanguagePreference.dutch);
    expect(await repo.watchTheme().first, ThemePreference.dark);
    expect(await repo.watchManualCodeEntry().first, isFalse);
    await repo.setManualCodeEntry(enabled: true);
    expect(await repo.watchManualCodeEntry().first, isTrue);
    expect(await repo.isOnboardingDone(), isFalse);
    await repo.setOnboardingDone();
    expect(await repo.isOnboardingDone(), isTrue);
    expect(await repo.isSecureStorageClaimed(), isFalse);
    await repo.setSecureStorageClaimed();
    expect(await repo.isSecureStorageClaimed(), isTrue);
  });
}
