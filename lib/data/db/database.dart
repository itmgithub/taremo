import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:taremo/data/db/migrations.dart';
import 'package:taremo/data/db/tables.dart';

part 'database.g.dart';

/// The app's SQLite database.
@DriftDatabase(
  tables: [Tasks, Occurrences, PointEntries, LadderSteps, ScanEvents, Settings],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the database file in the app's private documents directory.
  factory AppDatabase.open() => AppDatabase(
    LazyDatabase(() async {
      final dir = await getApplicationSupportDirectory();
      final file = File(p.join(dir.path, 'taremo.sqlite'));
      return NativeDatabase.createInBackground(file);
    }),
  );

  /// An in-memory database, for tests.
  factory AppDatabase.memory() => AppDatabase(NativeDatabase.memory());

  /// Increase it with every change in `tables.dart`, and add a migration
  /// (DEVELOPER.md §9).
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: upgradeDatabase,
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
