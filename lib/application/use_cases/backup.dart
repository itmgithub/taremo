import 'dart:convert';

import 'package:taremo/application/backup/backup_format.dart';
import 'package:taremo/application/use_cases/after_change.dart';
import 'package:taremo/domain/clock.dart';
import 'package:taremo/domain/repositories/ladder_repository.dart';
import 'package:taremo/domain/repositories/task_repository.dart';
import 'package:taremo/domain/repositories/unit_of_work.dart';

/// Makes a backup of the tasks and the score ladder.
class ExportBackup {
  ExportBackup({
    required this._tasks,
    required this._ladder,
    required this._clock,
  });

  final TaskRepository _tasks;
  final LadderRepository _ladder;
  final Clock _clock;

  /// The backup file's contents (UTF-8 JSON).
  Future<List<int>> call() async {
    final contents = BackupContents(
      tasks: await _tasks.getAll(),
      ladder: await _ladder.watchAll().first,
    );
    return utf8.encode(encodeBackup(contents, createdAt: _clock.now()));
  }

  /// A file name such as `taremo-backup-2026-12-20.json`.
  String fileName() {
    final now = _clock.now().toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'taremo-backup-${now.year}-${two(now.month)}-${two(now.day)}.json';
  }
}

/// Replaces the tasks and the score ladder by those in a backup. Points,
/// history, settings and the password stay as they are.
class RestoreBackup {
  RestoreBackup({
    required this._tasks,
    required this._ladder,
    required this._unitOfWork,
    required this._afterChange,
  });

  final TaskRepository _tasks;
  final LadderRepository _ladder;
  final UnitOfWork _unitOfWork;
  final AfterChange _afterChange;

  /// All or nothing: [contents] was checked completely by [decodeBackup],
  /// and the replacement runs in one transaction. Afterwards occurrences
  /// and alarms are planned for the restored tasks.
  Future<void> call(BackupContents contents) async {
    await _unitOfWork.run(() async {
      // As when deleting a task by hand: its history stays, under its name.
      for (final task in await _tasks.getAll()) {
        await _tasks.delete(task.id!);
      }
      for (final step in await _ladder.watchAll().first) {
        await _ladder.delete(step.id!);
      }
      for (final task in contents.tasks) {
        await _tasks.save(task);
      }
      for (final step in contents.ladder) {
        await _ladder.save(step);
      }
    });
    await _afterChange();
  }
}
