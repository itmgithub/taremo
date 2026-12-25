import 'package:taremo/domain/models/scan_event.dart';

/// Storage of ignored scans.
abstract interface class ScanEventRepository {
  /// Newest first.
  Stream<List<ScanEvent>> watchAll();

  Future<void> add(ScanEvent event);

  Future<void> clear();
}
