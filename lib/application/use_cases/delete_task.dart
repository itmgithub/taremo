import 'package:taremo/application/use_cases/after_change.dart';
import 'package:taremo/domain/repositories/task_repository.dart';

/// Deletes a task. Its history stays, under the task's name.
class DeleteTask {
  DeleteTask({required this._tasks, required this._afterChange});

  final TaskRepository _tasks;
  final AfterChange _afterChange;

  Future<void> call(int id) async {
    await _tasks.delete(id);
    await _afterChange();
  }
}
