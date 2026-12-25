import 'dart:convert';

import 'package:characters/characters.dart';
import 'package:meta/meta.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';

/// Identifies a taremo backup file.
const backupFormatName = 'taremo-backup';

/// Version of the backup format; files with another version are refused.
/// Increase it when the format changes. From v1.0 on, keep reading the older
/// versions.
const backupFormatVersion = 2;

/// Larger files are refused before they are parsed.
const int maxBackupBytes = 1024 * 1024;

/// What a backup holds: the tasks and the score ladder. Points, history,
/// settings and the password are never part of it.
@immutable
final class BackupContents {
  const BackupContents({required this.tasks, required this.ladder});

  /// Without ids and sync state; restoring saves them as new tasks.
  final List<Task> tasks;
  final List<LadderStep> ladder;
}

/// The file is not a valid taremo backup. Nothing has been changed.
final class BackupFormatException implements Exception {
  const BackupFormatException(this.reason);

  /// For developers and logs; the user sees one general message.
  final String reason;

  @override
  String toString() => 'BackupFormatException: $reason';
}

/// Encodes [contents] as indented JSON (readable and easy to compare).
String encodeBackup(BackupContents contents, {required DateTime createdAt}) =>
    const JsonEncoder.withIndent('  ').convert({
      'format': backupFormatName,
      'version': backupFormatVersion,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'tasks': [for (final task in contents.tasks) _taskToJson(task)],
      'ladder': [for (final step in contents.ladder) _stepToJson(step)],
    });

/// Parses and checks a backup completely, so a restore never stops halfway.
/// Throws [BackupFormatException] if anything is wrong.
BackupContents decodeBackup(List<int> bytes) {
  if (bytes.length > maxBackupBytes) {
    throw const BackupFormatException('file too large');
  }
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(bytes));
  } on FormatException catch (e) {
    throw BackupFormatException('not JSON: ${e.message}');
  }
  if (json case {
    'format': backupFormatName,
    'version': final int version,
    'tasks': final List<Object?> tasks,
    'ladder': final List<Object?> ladder,
  }) {
    if (version != backupFormatVersion) {
      throw BackupFormatException('version $version');
    }
    final contents = BackupContents(
      tasks: [for (final (i, t) in tasks.indexed) _taskFromJson(t, i)],
      ladder: [for (final (i, s) in ladder.indexed) _stepFromJson(s, i)],
    );
    _checkUnique(contents);
    return contents;
  }
  throw const BackupFormatException('not a taremo backup');
}

Map<String, Object?> _taskToJson(Task task) => {
  'name': task.name,
  if (task.description != null) 'description': task.description,
  'completion': task.completion.toJson(),
  'schedule': task.schedule.toJson(),
  if (task.points != null) 'points': task.points,
  if (task.pointsWindowMinutes != null)
    'pointsWindowMinutes': task.pointsWindowMinutes,
  'repeatAlarm': task.repeatAlarm,
  'repeatIntervalMinutes': task.repeatIntervalMinutes,
  'repeatCount': task.repeatCount,
  // Always present: null means never too late.
  'lateAfterMinutes': task.lateAfterMinutes,
  'active': task.isActive,
};

Map<String, Object?> _stepToJson(LadderStep step) => {
  'points': step.points,
  'name': step.name,
  if (step.description != null) 'description': step.description,
};

Task _taskFromJson(Object? json, int index) {
  BackupFormatException invalid(String what) =>
      BackupFormatException('task ${index + 1}: $what');
  if (json is! Map<String, Object?>) throw invalid('not an object');

  final name = json['name'];
  if (name is! String || name.trim().isEmpty) throw invalid('name');
  final description = json['description'];
  if (description != null && description is! String) {
    throw invalid('description');
  }
  final CompletionMethod completion;
  try {
    completion = CompletionMethod.fromJson(
      (json['completion']! as Map<Object?, Object?>).cast<String, Object?>(),
    );
  } on Object {
    throw invalid('completion');
  }

  final Schedule schedule;
  try {
    schedule = Schedule.fromJson(
      (json['schedule']! as Map<Object?, Object?>).cast<String, Object?>(),
    );
  } on Object {
    throw invalid('schedule');
  }
  if (schedule case RecurringSchedule(:final preset) when !preset.isValid) {
    throw invalid('schedule');
  }

  int? positive(String key) => switch (json[key]) {
    null => null,
    final int value when value > 0 => value,
    _ => throw invalid(key),
  };
  int choice(String key, List<int> options, int fallback) =>
      switch (json[key]) {
        null => fallback,
        final int value when options.contains(value) => value,
        _ => throw invalid(key),
      };
  bool flag(String key, {required bool fallback}) => switch (json[key]) {
    null => fallback,
    final bool value => value,
    _ => throw invalid(key),
  };

  final trimmedDescription = (description as String?)?.trim();
  final task = Task(
    id: null,
    name: name.trim(),
    description: trimmedDescription == null || trimmedDescription.isEmpty
        ? null
        : trimmedDescription,
    completion: completion,
    schedule: schedule,
    points: positive('points'),
    pointsWindowMinutes: positive('pointsWindowMinutes'),
    repeatAlarm: flag('repeatAlarm', fallback: false),
    repeatIntervalMinutes: choice(
      'repeatIntervalMinutes',
      repeatIntervalOptions,
      Task.defaultRepeatIntervalMinutes,
    ),
    repeatCount: choice(
      'repeatCount',
      repeatCountOptions,
      Task.defaultRepeatCount,
    ),
    isActive: flag('active', fallback: true),
  );
  final lateAfter = json.containsKey('lateAfterMinutes')
      ? positive('lateAfterMinutes')
      : Task.suggestedLateAfter(task.lastReminder);
  final result = task.copyWith(lateAfterMinutes: () => lateAfter);
  if (result.isLateBeforeLastReminder) throw invalid('lateAfterMinutes');
  return result;
}

LadderStep _stepFromJson(Object? json, int index) {
  BackupFormatException invalid(String what) =>
      BackupFormatException('ladder step ${index + 1}: $what');
  if (json is! Map<String, Object?>) throw invalid('not an object');
  final points = json['points'];
  if (points is! int || points <= 0) throw invalid('points');
  final name = json['name'];
  if (name is! String || name.trim().isEmpty) throw invalid('name');
  final description = switch (json['description']) {
    null => null,
    final String text when text.trim().isEmpty => null,
    final String text
        when text.trim().characters.length <= LadderStep.maxDescriptionLength =>
      text.trim(),
    _ => throw invalid('description'),
  };
  return LadderStep(
    id: null,
    points: points,
    name: name.trim(),
    description: description,
  );
}

/// QR codes and ladder points must be unique, as in the app.
void _checkUnique(BackupContents contents) {
  final scanKeys = <String>{};
  for (final task in contents.tasks) {
    final scanKey = task.completion.scanKey;
    if (scanKey != null && !scanKeys.add(scanKey)) {
      throw BackupFormatException('duplicate code "$scanKey"');
    }
  }
  final points = <int>{};
  for (final step in contents.ladder) {
    if (!points.add(step.points)) {
      throw BackupFormatException('duplicate ladder points ${step.points}');
    }
  }
}
