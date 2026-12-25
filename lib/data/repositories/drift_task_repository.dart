import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/repositories/mappers.dart';
import 'package:taremo/domain/clock.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/repositories/task_repository.dart';

class DriftTaskRepository implements TaskRepository {
  DriftTaskRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  SimpleSelectStatement<$TasksTable, TaskRow> get _all =>
      _db.select(_db.tasks)
        ..orderBy([(t) => OrderingTerm.asc(t.name.collate(Collate.noCase))]);

  @override
  Stream<List<Task>> watchAll() =>
      _all.watch().map((rows) => rows.map(taskFromRow).toList());

  @override
  Future<List<Task>> getAll() async =>
      (await _all.get()).map(taskFromRow).toList();

  @override
  Future<Task?> getById(int id) async {
    final row = await (_db.select(
      _db.tasks,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : taskFromRow(row);
  }

  @override
  Future<Task?> findByScanKey(String scanKey) async {
    final row = await (_db.select(
      _db.tasks,
    )..where((t) => t.scanKey.equals(scanKey))).getSingleOrNull();
    return row == null ? null : taskFromRow(row);
  }

  @override
  Future<int> save(Task task) async {
    final now = _clock.now();
    final companion = TasksCompanion(
      name: Value(task.name),
      description: Value(task.description),
      completionJson: Value(jsonEncode(task.completion.toJson())),
      scanKey: Value(task.completion.scanKey),
      scheduleJson: Value(jsonEncode(task.schedule.toJson())),
      points: Value(task.points),
      pointsWindowMinutes: Value(task.pointsWindowMinutes),
      repeatAlarm: Value(task.repeatAlarm),
      repeatIntervalMinutes: Value(task.repeatIntervalMinutes),
      repeatCount: Value(task.repeatCount),
      lateAfterMinutes: Value(task.lateAfterMinutes),
      isActive: Value(task.isActive),
      syncedUntil: Value(task.syncedUntil),
      updatedAt: Value(now),
    );
    final id = task.id;
    if (id == null) {
      return await _db
          .into(_db.tasks)
          .insert(companion.copyWith(createdAt: Value(now)));
    }
    await (_db.update(
      _db.tasks,
    )..where((t) => t.id.equals(id))).write(companion);
    return id;
  }

  @override
  Future<void> delete(int id) =>
      (_db.delete(_db.tasks)..where((t) => t.id.equals(id))).go();

  @override
  Future<void> setSyncedUntil(int id, DateTime syncedUntil) =>
      (_db.update(_db.tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(syncedUntil: Value(syncedUntil)),
      );
}
