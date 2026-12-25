// JSON and SQL that continue on the next line.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'package:sqlite3/sqlite3.dart';

/// Fills a database that has the schema of v1.0 (3) with data exactly as v1.0
/// stores it, also inside the JSON columns.
///
/// Never change this to make a test pass: this is what is on users' phones.
void insertV10Data(Database raw) {
  // Moments are stored in seconds. 1767603600 = 5 January 2026, 09:00 UTC.
  raw
    ..execute(_tasks)
    ..execute(
      'INSERT INTO occurrences (id, task_id, task_name, scheduled_at, '
      'completed_at, status, points_awarded) VALUES '
      "(1, 1, 'Plants', 1767603600, 1767603660, 'done', 2), "
      "(2, 1, 'Plants', 1767690000, NULL, 'open', 0), "
      "(3, NULL, 'Deleted task', 1767517200, NULL, 'missed', 0)",
    )
    ..execute(
      'INSERT INTO point_entries (occurrence_id, points, created_at) '
      'VALUES (1, 2, 1767603660), (NULL, 5, 1767603700)',
    )
    ..execute(
      'INSERT INTO ladder_steps (points, name, description) '
      "VALUES (10, 'Dessert', NULL), (100, 'Zoo', 'With grandma')",
    )
    ..execute(
      'INSERT INTO scan_events (task_id, task_name, scanned_at, reason, '
      "related_at) VALUES (1, 'Plants', 1767600000, 'tooEarly', 1767603600), "
      "(1, 'Plants', 1767610000, 'expired', NULL)",
    )
    ..execute(
      "INSERT INTO settings (key, value) VALUES ('language', 'dutch'), "
      "('theme', 'dark'), ('onboarding_done', 'true'), "
      "('manual_code_entry', 'true')",
    );
}

const _columns =
    'INSERT INTO tasks (id, name, description, completion_json, scan_key, '
    'schedule_json, points, points_window_minutes, repeat_alarm, '
    'repeat_interval_minutes, repeat_count, late_after_minutes, is_active, '
    'synced_until, created_at, updated_at) VALUES ';

/// One task per kind of schedule, and both task types.
const _tasks =
    '$_columns'
    "(1, 'Plants', 'In the kitchen', "
    '\'{"type":"qrCode","code":"plants é"}\', \'plants é\', '
    '\'{"type":"recurring","preset":{"kind":"daily","times":["08:00","20:30"]},'
    '"startsAt":"2026-01-01T00:00:00.000Z",'
    '"endsAt":"2026-12-31T22:59:00.000Z"}\', '
    '2, 30, 1, 10, 4, 120, 1, 1767603600, 1767000000, 1767000001), '
    "(2, 'Homework', NULL, "
    '\'{"type":"taskCode","code":"2468"}\', NULL, '
    '\'{"type":"once","at":"2026-02-01T15:00:00.000Z"}\', '
    'NULL, NULL, 0, 5, 3, NULL, 0, NULL, 1767000000, 1767000000), '
    "(3, 'Water', NULL, "
    '\'{"type":"qrCode","code":"water"}\', \'water\', '
    '\'{"type":"recurring","preset":{"kind":"interval","everyMinutes":60,'
    '"fromHour":8,"toHour":20},"startsAt":"2026-01-01T00:00:00.000Z",'
    '"endsAt":null}\', '
    'NULL, NULL, 0, 5, 3, 60, 1, NULL, 1767000000, 1767000000), '
    "(4, 'Bins', NULL, "
    '\'{"type":"qrCode","code":"bins"}\', \'bins\', '
    '\'{"type":"recurring","preset":{"kind":"weekly","weekdays":[2,5],'
    '"times":["19:00"]},"startsAt":"2026-01-01T00:00:00.000Z",'
    '"endsAt":null}\', '
    'NULL, NULL, 0, 5, 3, 60, 1, NULL, 1767000000, 1767000000), '
    "(5, 'Rent', NULL, "
    '\'{"type":"qrCode","code":"rent"}\', \'rent\', '
    '\'{"type":"recurring","preset":{"kind":"monthly","days":[1,31],'
    '"times":["09:15"]},"startsAt":"2026-01-01T00:00:00.000Z",'
    '"endsAt":null}\', '
    'NULL, NULL, 0, 5, 3, 60, 1, NULL, 1767000000, 1767000000), '
    "(6, 'Cron', NULL, "
    '\'{"type":"qrCode","code":"cron"}\', \'cron\', '
    '\'{"type":"recurring","preset":{"kind":"advanced",'
    '"expressions":["0 8 * * 1-5"]},"startsAt":"2026-01-01T00:00:00.000Z",'
    '"endsAt":null}\', '
    'NULL, NULL, 0, 5, 3, 60, 1, NULL, 1767000000, 1767000000)';
