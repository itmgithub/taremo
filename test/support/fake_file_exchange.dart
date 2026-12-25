import 'package:taremo/services/file_exchange.dart';

/// [FileExchange] for tests: records what is saved, and returns
/// [toOpen] as the picked file (`null`: the user cancels).
class FakeFileExchange implements FileExchange {
  String? savedName;
  List<int>? savedBytes;
  List<int>? toOpen;

  @override
  Future<bool> save({
    required String fileName,
    required List<int> bytes,
  }) async {
    savedName = fileName;
    savedBytes = bytes;
    return true;
  }

  @override
  Future<List<int>?> open() async => toOpen;
}
