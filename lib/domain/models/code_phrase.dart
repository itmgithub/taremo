import 'package:meta/meta.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

/// The text a task's QR code contains, or the task code someone types.
///
/// One word or one sentence. Whitespace at the start and end is ignored, also
/// in a scanned code (some QR generators add a line break); everything else
/// is compared exactly: case-sensitive, and spaces inside the code count.
/// The only other normalization is Unicode NFC, so "é" matches whether a QR
/// generator wrote it as one character or as "e" plus an accent. Cannot be
/// empty or contain a line break.
@immutable
final class CodePhrase {
  const CodePhrase._(this.value);

  /// Returns `null` if [raw] is empty after trimming, or contains a line
  /// break.
  static CodePhrase? tryParse(String raw) {
    final normalized = _normalize(raw);
    if (normalized.isEmpty || normalized.contains(_lineBreak)) return null;
    return CodePhrase._(normalized);
  }

  static final _lineBreak = RegExp('[\n\r\u2028\u2029]');

  static String _normalize(String raw) => unorm.nfc(raw.trim());

  final String value;

  /// Whether [input], scanned or typed, is this code.
  bool matches(String input) => _normalize(input) == value;

  @override
  bool operator ==(Object other) => other is CodePhrase && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
