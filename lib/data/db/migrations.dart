import 'package:drift/drift.dart';

/// The schema of v1.0, the first release. A database with this schema or a
/// newer one holds data of users, which must never be lost.
const firstReleasedSchema = 3;

/// Brings a database with schema [from] up to schema [to].
Future<void> upgradeDatabase(Migrator m, int from, int to) async {
  // Drift also calls this when an older app opens a newer database, for
  // example after going back to an earlier test version. Refuse: the data is
  // still there when the app is updated again.
  if (from > to) {
    throw StateError('Database schema $from is newer than this app ($to)');
  }

  // Test versions before v1.0: not converted, start empty.
  if (from < firstReleasedSchema) {
    for (final table in m.database.allTables) {
      await m.deleteTable(table.actualTableName);
    }
    await m.createAll();
    return;
  }

  // All steps or none: a step that fails must not leave half a migration.
  await m.database.transaction(() => _migrate(m, from, to));
}

/// The steps between released schemas. There are none yet. DEVELOPER.md §9
/// explains how to replace this by the generated `stepByStep`.
///
/// Fails instead of opening a database that was not converted.
Future<void> _migrate(Migrator m, int from, int to) async =>
    throw UnsupportedError('No migration from schema $from to $to');
