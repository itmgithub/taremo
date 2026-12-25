import 'package:taremo/domain/models/occurrence.dart';

/// Storage of [Occurrence]s, which also form the history.
abstract interface class OccurrenceRepository {
  /// All open occurrences, oldest first.
  Stream<List<Occurrence>> watchOpen();

  Future<List<Occurrence>> getOpenForTask(int taskId);

  /// The most recent occurrence of [taskId], of any status.
  Future<Occurrence?> getLatestForTask(int taskId);

  /// Completed and missed occurrences, newest first.
  Stream<List<Occurrence>> watchHistory();

  Future<void> insertAll(List<Occurrence> occurrences);

  /// Updates the status, completion time and points of [occurrence].
  Future<void> update(Occurrence occurrence);

  /// Deletes completed and missed occurrences; open ones are kept.
  Future<void> clearHistory();
}
