import 'package:drift/drift.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/data/db/tables.dart';
import 'package:taremo/data/repositories/mappers.dart';
import 'package:taremo/domain/models/scan_event.dart';
import 'package:taremo/domain/repositories/scan_event_repository.dart';

class DriftScanEventRepository implements ScanEventRepository {
  DriftScanEventRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<ScanEvent>> watchAll() =>
      (_db.select(_db.scanEvents)
            ..orderBy([(s) => OrderingTerm.desc(s.scannedAt)]))
          .watch()
          .map((rows) => rows.map(scanEventFromRow).toList());

  @override
  Future<void> add(ScanEvent event) => _db
      .into(_db.scanEvents)
      .insert(
        ScanEventsCompanion.insert(
          taskId: Value(event.taskId),
          taskName: event.taskName,
          scannedAt: event.scannedAt,
          reason: ScanReasonColumn.values.byName(event.reason.name),
          relatedAt: Value(event.relatedAt),
        ),
      );

  @override
  Future<void> clear() => _db.delete(_db.scanEvents).go();
}
