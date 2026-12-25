/// The points ledger.
abstract interface class PointsRepository {
  Stream<int> watchTotal();

  Future<void> add(int points, {int? occurrenceId});

  /// Sets the total back to 0. History is not affected.
  Future<void> reset();
}
