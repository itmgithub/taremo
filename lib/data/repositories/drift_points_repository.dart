import 'package:drift/drift.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/domain/clock.dart';
import 'package:taremo/domain/repositories/points_repository.dart';

class DriftPointsRepository implements PointsRepository {
  DriftPointsRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  @override
  Stream<int> watchTotal() {
    final sum = _db.pointEntries.points.sum();
    return (_db.selectOnly(
      _db.pointEntries,
    )..addColumns([sum])).map((row) => row.read(sum) ?? 0).watchSingle();
  }

  @override
  Future<void> add(int points, {int? occurrenceId}) async {
    if (points == 0) return;
    await _db
        .into(_db.pointEntries)
        .insert(
          PointEntriesCompanion.insert(
            occurrenceId: Value(occurrenceId),
            points: points,
            createdAt: _clock.now(),
          ),
        );
  }

  @override
  Future<void> reset() => _db.delete(_db.pointEntries).go();
}
