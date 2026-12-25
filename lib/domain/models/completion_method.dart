import 'package:meta/meta.dart';
import 'package:taremo/domain/models/code_phrase.dart';

/// The types of task, by how a task is completed.
///
/// The names are stored in the database and in backups: never rename one.
enum TaskType { qrCode, taskCode }

/// How a task is completed, with the settings that belong to that type.
///
/// Adding a type: add a value to [TaskType] and a subclass here, and the
/// compiler points out every `switch` that has to handle it (DEVELOPER.md
/// §5.7). The settings are stored as JSON, so no new column is needed.
@immutable
sealed class CompletionMethod {
  const CompletionMethod();

  /// Restores a method from [toJson] output. Throws a [FormatException] if
  /// [json] is not valid.
  factory CompletionMethod.fromJson(Map<String, Object?> json) {
    final type = TaskType.values.asNameMap()[json['type']];
    return switch (type) {
      TaskType.qrCode => QrCodeCompletion(_codeFrom(json)),
      TaskType.taskCode => TaskCodeCompletion(_codeFrom(json)),
      null => throw FormatException('Unknown task type: ${json['type']}'),
    };
  }

  static CodePhrase _codeFrom(Map<String, Object?> json) {
    final code = switch (json['code']) {
      final String raw => CodePhrase.tryParse(raw),
      _ => null,
    };
    return code ?? (throw const FormatException('Invalid code'));
  }

  TaskType get type;

  /// Identifies the task when something is scanned without choosing a task
  /// first; unique among all tasks. `null` for types that are only completed
  /// after opening the task.
  String? get scanKey;

  Map<String, Object?> toJson();
}

/// Completed by scanning a QR code that contains [code].
///
/// Typing that code in the scanner is only a fallback for when the QR code is
/// not at hand; it is not a [TaskCodeCompletion].
final class QrCodeCompletion extends CompletionMethod {
  const QrCodeCompletion(this.code);

  final CodePhrase code;

  /// The [scanKey] of the task whose QR code contains [code].
  static String scanKeyFor(CodePhrase code) =>
      '${TaskType.qrCode.name}:${code.value}';

  @override
  TaskType get type => TaskType.qrCode;

  @override
  String get scanKey => scanKeyFor(code);

  @override
  Map<String, Object?> toJson() => {'type': type.name, 'code': code.value};

  @override
  bool operator ==(Object other) =>
      other is QrCodeCompletion && other.code == code;

  @override
  int get hashCode => Object.hash(type, code);
}

/// Completed by typing [code] in the opened task, possibly by someone else
/// who checks that the task was done.
///
/// Several tasks may share a code, so one person can use the same code for
/// everything they check.
final class TaskCodeCompletion extends CompletionMethod {
  const TaskCodeCompletion(this.code);

  final CodePhrase code;

  @override
  TaskType get type => TaskType.taskCode;

  @override
  String? get scanKey => null;

  @override
  Map<String, Object?> toJson() => {'type': type.name, 'code': code.value};

  @override
  bool operator ==(Object other) =>
      other is TaskCodeCompletion && other.code == code;

  @override
  int get hashCode => Object.hash(type, code);
}
