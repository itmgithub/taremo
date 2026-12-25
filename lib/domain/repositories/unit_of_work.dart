/// Runs several repository calls atomically (Unit of Work).
abstract interface class UnitOfWork {
  /// Runs [action] in a transaction; if it throws, nothing is persisted.
  Future<T> run<T>(Future<T> Function() action);
}
