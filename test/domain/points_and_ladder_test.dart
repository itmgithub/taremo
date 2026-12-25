import 'package:flutter_test/flutter_test.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/points/ladder_progress.dart';
import 'package:taremo/domain/points/points_calculator.dart';
import 'package:taremo/domain/recurrence/schedule.dart';

void main() {
  final scheduled = DateTime.utc(2026, 1, 1, 8);

  Task task({int? points, int? window}) => Task(
    id: 1,
    name: 'Dishes',
    completion: QrCodeCompletion(CodePhrase.tryParse('dishes')!),
    schedule: OnceSchedule(scheduled),
    points: points,
    pointsWindowMinutes: window,
  );

  group('pointsFor', () {
    test('no points configured', () {
      expect(pointsFor(task(), scheduled, scheduled), 0);
    });

    test('no time limit', () {
      final late = scheduled.add(const Duration(hours: 5));
      expect(pointsFor(task(points: 3), scheduled, late), 3);
    });

    test('within the time limit, inclusive', () {
      final t = task(points: 3, window: 30);
      expect(
        pointsFor(t, scheduled, scheduled.add(const Duration(minutes: 30))),
        3,
      );
      expect(
        pointsFor(t, scheduled, scheduled.add(const Duration(minutes: 31))),
        0,
      );
    });
  });

  group('LadderProgress', () {
    const steps = [
      LadderStep(id: 3, points: 15, name: 'Gold'),
      LadderStep(id: 1, points: 5, name: 'Bronze'),
      LadderStep(id: 2, points: 10, name: 'Silver'),
    ];

    test('example from the specification: 3 + 2 + 4 points', () {
      final progress = LadderProgress(3 + 2 + 4, steps);
      expect(progress.total, 9);
      expect(progress.current?.points, 5);
      expect(progress.next?.points, 10);
      expect(progress.steps.map((s) => s.points), [5, 10, 15]);
    });

    test('reaching a step exactly', () {
      final progress = LadderProgress(10, steps);
      expect(progress.current?.name, 'Silver');
      expect(progress.next?.name, 'Gold');
    });

    test('at the top', () {
      final progress = LadderProgress(20, steps);
      expect(progress.isAtTop, isTrue);
      expect(progress.next, isNull);
    });

    test('without a ladder', () {
      final progress = LadderProgress(9, const []);
      expect(progress.hasLadder, isFalse);
      expect(progress.isAtTop, isFalse);
    });
  });

  group('CodePhrase', () {
    test('exact inside, whitespace at the ends ignored', () {
      final code = CodePhrase.tryParse(' Blue Door ')!;
      expect(code.value, 'Blue Door');
      expect(code.matches('Blue Door'), isTrue);
      expect(code.matches('  Blue Door '), isTrue);
      expect(code.matches('Blue Door\n'), isTrue); // added by a generator
      expect(code.matches('blue door'), isFalse);
      expect(code.matches('Blue  Door'), isFalse);
      expect(code.matches('Blue\nDoor'), isFalse);
      expect(CodePhrase.tryParse('   '), isNull);
      expect(CodePhrase.tryParse(''), isNull);
      // One word or one sentence: no line breaks.
      expect(CodePhrase.tryParse('Blue\nDoor'), isNull);
      expect(CodePhrase.tryParse('Blue\r\nDoor'), isNull);
    });

    test('composed and decomposed accents are the same code', () {
      const composed = 'caf\u00e9'; // é as one character
      const decomposed = 'cafe\u0301'; // e + combining acute accent
      expect(composed, isNot(decomposed));
      final code = CodePhrase.tryParse(decomposed)!;
      expect(code.value, composed);
      expect(code, CodePhrase.tryParse(composed));
      expect(code.matches(composed), isTrue);
      expect(code.matches('CAFÉ'), isFalse);
    });
  });

  group('fractionToNext', () {
    const steps = [
      LadderStep(id: 1, points: 10, name: 'Bronze'),
      LadderStep(id: 2, points: 20, name: 'Silver'),
    ];
    for (final (total, expected) in [
      (0, 0.0),
      (5, 0.5),
      (10, 0.0),
      (15, 0.5),
    ]) {
      test('$total points', () {
        expect(LadderProgress(total, steps).fractionToNext, expected);
      });
    }

    test('no next step', () {
      expect(LadderProgress(20, steps).fractionToNext, isNull);
      expect(LadderProgress(5, const []).fractionToNext, isNull);
    });
  });
}
