import 'package:taremo/domain/models/task.dart';

/// Storage of [Task]s.
abstract interface class TaskRepository {
  /// All tasks, sorted by name.
  Stream<List<Task>> watchAll();

  Future<List<Task>> getAll();

  Future<Task?> getById(int id);

  /// The task with this `CompletionMethod.scanKey`.
  Future<Task?> findByScanKey(String scanKey);

  /// Inserts or updates [task] and returns its id.
  Future<int> save(Task task);

  Future<void> delete(int id);

  Future<void> setSyncedUntil(int id, DateTime syncedUntil);
}
