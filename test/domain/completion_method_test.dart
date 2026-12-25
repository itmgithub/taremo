import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/task.dart';

void main() {
  final code = CodePhrase.tryParse('Blue Door')!;

  group('CompletionMethod', () {
    /// One example per type; a new type must be added here.
    CompletionMethod example(TaskType type) => switch (type) {
      TaskType.qrCode => QrCodeCompletion(code),
      TaskType.taskCode => TaskCodeCompletion(code),
    };

    for (final type in TaskType.values) {
      test('${type.name}: JSON round trip and equality', () {
        final method = example(type);
        final restored = CompletionMethod.fromJson(method.toJson());
        expect(restored, method);
        expect(restored.hashCode, method.hashCode);
        expect(restored.type, type);
      });
    }

    test('types with the same code differ', () {
      expect(QrCodeCompletion(code), isNot(TaskCodeCompletion(code)));
    });

    test('only a QR code can be found by scanning', () {
      expect(QrCodeCompletion(code).scanKey, 'qrCode:Blue Door');
      expect(TaskCodeCompletion(code).scanKey, isNull);
    });

    test('invalid JSON is refused', () {
      for (final json in <Map<String, Object?>>[
        {},
        {'type': 'unknown', 'code': 'x'},
        {'type': 'qrCode'},
        {'type': 'taskCode', 'code': 5},
        {'type': 'taskCode', 'code': ' '},
      ]) {
        expect(
          () => CompletionMethod.fromJson(json),
          throwsFormatException,
          reason: '$json',
        );
      }
    });
  });

  group('suggestedLateAfter', () {
    for (final (last, chosen, expected) in [
      (0, 60, 60),
      (60, 60, 60),
      (61, 60, 90),
      (75, 60, 90),
      (15, 5, 15),
      (0, 5, 5),
      (2000, 60, 2000),
    ]) {
      test('last reminder $last min, wanted $chosen → $expected', () {
        expect(
          Task.suggestedLateAfter(Duration(minutes: last), chosen),
          expected,
        );
      });
    }
  });
}
