import 'package:drift/drift.dart';

/// Status values as stored; mirrors `OccurrenceStatus`.
enum OccurrenceStatusColumn { open, done, missed }

/// Reason values as stored; mirrors `IgnoredScanReason`.
enum ScanReasonColumn { tooEarly, expired }

@DataClassName('TaskRow')
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();

  /// `CompletionMethod.toJson()` as JSON text: the task type with its
  /// settings.
  TextColumn get completionJson => text()();

  /// `CompletionMethod.scanKey`, to find the task that belongs to a scan.
  TextColumn get scanKey => text().nullable().unique()();

  /// `Schedule.toJson()` as JSON text.
  TextColumn get scheduleJson => text()();
  IntColumn get points => integer().nullable()();
  IntColumn get pointsWindowMinutes => integer().nullable()();
  BoolColumn get repeatAlarm => boolean().withDefault(const Constant(false))();

  IntColumn get repeatIntervalMinutes =>
      integer().withDefault(const Constant(5))();

  IntColumn get repeatCount => integer().withDefault(const Constant(3))();

  /// `null` = never too late.
  IntColumn get lateAfterMinutes => integer().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get syncedUntil => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

@DataClassName('OccurrenceRow')
@TableIndex(name: 'occurrences_status', columns: {#status, #scheduledAt})
class Occurrences extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get taskId => integer().nullable().references(
    Tasks,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get taskName => text()();
  DateTimeColumn get scheduledAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get status => textEnum<OccurrenceStatusColumn>()();
  IntColumn get pointsAwarded => integer().withDefault(const Constant(0))();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {taskId, scheduledAt},
  ];
}

@DataClassName('PointEntryRow')
class PointEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get occurrenceId => integer().nullable()();
  IntColumn get points => integer()();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('LadderStepRow')
class LadderSteps extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get points =>
      // ignore: recursive_getters, drift references the column in its check.
      integer().unique().check(points.isBiggerThanValue(0))();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
}

@DataClassName('ScanEventRow')
class ScanEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get taskId => integer().nullable().references(
    Tasks,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get taskName => text()();
  DateTimeColumn get scannedAt => dateTime()();
  TextColumn get reason => textEnum<ScanReasonColumn>()();
  DateTimeColumn get relatedAt => dateTime().nullable()();
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
