import 'package:taremo/domain/models/ladder_step.dart';

/// Storage of the score ladder.
abstract interface class LadderRepository {
  /// All steps, sorted by points (low to high).
  Stream<List<LadderStep>> watchAll();

  /// Inserts or updates [step]. Returns `false` if another step already has
  /// the same number of points.
  Future<bool> save(LadderStep step);

  Future<void> delete(int id);
}
