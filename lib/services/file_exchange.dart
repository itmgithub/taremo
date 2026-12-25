import 'package:flutter/services.dart';

/// The system's dialogs to save a file somewhere the user chooses, and to
/// pick a file (iOS: Files, iCloud Drive; Android: Downloads, Drive, …).
/// The app needs no storage permission for this, and sends nothing
/// anywhere itself.
abstract interface class FileExchange {
  /// Asks where to save [bytes] as [fileName]. `false` when cancelled.
  Future<bool> save({required String fileName, required List<int> bytes});

  /// Lets the user pick a file and returns its contents. `null` when
  /// cancelled.
  Future<List<int>?> open();
}

/// [FileExchange] via the `nl.notmi.taremo/files` method channel,
/// implemented natively in `MainActivity.kt` and `AppDelegate.swift`.
class MethodChannelFileExchange implements FileExchange {
  const MethodChannelFileExchange();

  static const _channel = MethodChannel('nl.notmi.taremo/files');

  @override
  Future<bool> save({
    required String fileName,
    required List<int> bytes,
  }) async =>
      await _channel.invokeMethod<bool>('save', {
        'fileName': fileName,
        'bytes': Uint8List.fromList(bytes),
      }) ??
      false;

  @override
  Future<List<int>?> open() => _channel.invokeMethod<Uint8List>('open');
}
