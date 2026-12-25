import 'package:drift/drift.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/db/tables.dart';
import 'package:taremo/data/repositories/mappers.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/repositories/occurrence_repository.dart';

class DriftOccurrenceRepository implements OccurrenceRepository {
  DriftOccurrenceRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Occurrence>> watchOpen() =>
      (_db.select(_db.occurrences)
            ..where((o) => o.status.equalsValue(OccurrenceStatusColumn.open))
            ..orderBy([(o) => OrderingTerm.asc(o.scheduledAt)]))
          .watch()
          .map((rows) => rows.map(occurrenceFromRow).toList());

  @override
  Future<List<Occurrence>> getOpenForTask(int taskId) async {
    final rows =
        await (_db.select(_db.occurrences)
              ..where(
                (o) =>
                    o.taskId.equals(taskId) &
                    o.status.equalsValue(OccurrenceStatusColumn.open),
              )
              ..orderBy([(o) => OrderingTerm.asc(o.scheduledAt)]))
            .get();
    return rows.map(occurrenceFromRow).toList();
  }

  @override
  Future<Occurrence?> getLatestForTask(int taskId) async {
    final row =
        await (_db.select(_db.occurrences)
              ..where((o) => o.taskId.equals(taskId))
              ..orderBy([(o) => OrderingTerm.desc(o.scheduledAt)])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : occurrenceFromRow(row);
  }

  @override
  Stream<List<Occurrence>> watchHistory() =>
      (_db.select(_db.occurrences)
            ..where(
              (o) => o.status.equalsValue(OccurrenceStatusColumn.open).not(),
            )
            ..orderBy([(o) => OrderingTerm.desc(o.scheduledAt)]))
          .watch()
          .map((rows) => rows.map(occurrenceFromRow).toList());

  @override
  Future<void> insertAll(List<Occurrence> occurrences) async {
    if (occurrences.isEmpty) return;
    await _db.batch((batch) {
      batch.insertAll(
        _db.occurrences,
        [
          for (final o in occurrences)
            OccurrencesCompanion.insert(
              taskId: Value(o.taskId),
              taskName: o.taskName,
              scheduledAt: o.scheduledAt,
              status: statusToColumn(o.status),
              completedAt: Value(o.completedAt),
              pointsAwarded: Value(o.pointsAwarded),
            ),
        ],
        // A moment that already exists (e.g. after a race) is kept as is.
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  @override
  Future<void> update(Occurrence occurrence) async {
    final id = occurrence.id;
    if (id == null) throw ArgumentError('Occurrence has no id');
    await (_db.update(_db.occurrences)..where((o) => o.id.equals(id))).write(
      OccurrencesCompanion(
        status: Value(statusToColumn(occurrence.status)),
        completedAt: Value(occurrence.completedAt),
        pointsAwarded: Value(occurrence.pointsAwarded),
      ),
    );
  }

  @override
  Future<void> clearHistory() =>
      (_db.delete(_db.occurrences)..where(
            (o) => o.status.equalsValue(OccurrenceStatusColumn.open).not(),
          ))
          .go();
}
