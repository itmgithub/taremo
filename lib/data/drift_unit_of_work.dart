import 'package:taremo/data/db/database.dart';
import 'package:taremo/domain/repositories/unit_of_work.dart';

/// Drift transactions are zone-based, so repository calls made inside
/// [run] automatically take part in the transaction.
class DriftUnitOfWork implements UnitOfWork {
  DriftUnitOfWork(this._db);

  final AppDatabase _db;

  @override
  Future<T> run<T>(Future<T> Function() action) => _db.transaction(action);
}
