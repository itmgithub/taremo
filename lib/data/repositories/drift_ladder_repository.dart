import 'package:drift/drift.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/repositories/mappers.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/repositories/ladder_repository.dart';

class DriftLadderRepository implements LadderRepository {
  DriftLadderRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<LadderStep>> watchAll() =>
      (_db.select(_db.ladderSteps)
            ..orderBy([(s) => OrderingTerm.asc(s.points)]))
          .watch()
          .map((rows) => rows.map(ladderStepFromRow).toList());

  @override
  Future<bool> save(LadderStep step) async {
    final duplicate =
        await (_db.select(_db.ladderSteps)..where(
              (s) =>
                  s.points.equals(step.points) &
                  switch (step.id) {
                    final id? => s.id.equals(id).not(),
                    null => const Constant(true),
                  },
            ))
            .getSingleOrNull();
    if (duplicate != null) return false;
    final companion = LadderStepsCompanion(
      points: Value(step.points),
      name: Value(step.name),
      description: Value(step.description),
    );
    final id = step.id;
    if (id == null) {
      await _db.into(_db.ladderSteps).insert(companion);
    } else {
      await (_db.update(
        _db.ladderSteps,
      )..where((s) => s.id.equals(id))).write(companion);
    }
    return true;
  }

  @override
  Future<void> delete(int id) =>
      (_db.delete(_db.ladderSteps)..where((s) => s.id.equals(id))).go();
}
