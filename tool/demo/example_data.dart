// Made-up example tasks and score ladder in English and Dutch, shared by
// the store screenshots (tool/screenshots/) and the demo backups
// (tool/demo/). Not part of the app.

import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';

typedef ExampleTask = ({
  String en,
  String nl,
  TaskType type,
  String code,
  RecurrencePreset preset,
  int points,
  int? window,
  int? lateAfter,
  bool repeat,
});

final List<ExampleTask> exampleTasks = [
  (
    en: 'Water the plants',
    nl: 'Planten water geven',
    type: TaskType.qrCode,
    code: 'plants',
    preset: DailyPreset(const [ClockTime(8, 0)]),
    points: 2,
    window: null,
    lateAfter: 240,
    repeat: true,
  ),
  (
    en: 'Brush teeth',
    nl: 'Tandenpoetsen',
    type: TaskType.qrCode,
    code: 'teeth',
    preset: DailyPreset(const [ClockTime(7, 30), ClockTime(19, 30)]),
    points: 1,
    window: 30,
    lateAfter: 60,
    repeat: true,
  ),
  (
    en: 'Take vitamins',
    nl: 'Vitamine innemen',
    type: TaskType.qrCode,
    code: 'vitamins',
    preset: DailyPreset(const [ClockTime(8, 30)]),
    points: 1,
    window: null,
    lateAfter: 60,
    repeat: false,
  ),
  (
    en: 'Homework',
    nl: 'Huiswerk maken',
    type: TaskType.taskCode,
    code: '2468',
    preset: WeeklyPreset(
      weekdays: const [1, 2, 3, 4, 5],
      times: const [ClockTime(16, 0)],
    ),
    points: 3,
    window: 60,
    lateAfter: 60,
    repeat: true,
  ),
  (
    en: 'Empty the dishwasher',
    nl: 'Vaatwasser uitruimen',
    type: TaskType.qrCode,
    code: 'dishes',
    preset: DailyPreset(const [ClockTime(18, 30)]),
    points: 2,
    window: null,
    lateAfter: 60,
    repeat: false,
  ),
  (
    en: 'Put out the bins',
    nl: 'Vuilnis buiten zetten',
    type: TaskType.qrCode,
    code: 'bins',
    preset: WeeklyPreset(
      weekdays: const [DateTime.tuesday],
      times: const [ClockTime(19, 0)],
    ),
    points: 2,
    window: null,
    lateAfter: null,
    repeat: false,
  ),
];

/// The completion method of [example].
CompletionMethod exampleCompletion(ExampleTask example) {
  final code = CodePhrase.tryParse(example.code)!;
  return switch (example.type) {
    TaskType.qrCode => QrCodeCompletion(code),
    TaskType.taskCode => TaskCodeCompletion(code),
  };
}

const List<({int points, String en, String nl})> exampleLadder = [
  (points: 10, en: 'Choose dessert', nl: 'Toetje kiezen'),
  (points: 25, en: 'Pick the movie', nl: 'Film uitkiezen'),
  (points: 50, en: 'Stay up 30 minutes later', nl: 'Half uur later naar bed'),
  (points: 100, en: 'Day at the zoo', nl: 'Dagje dierentuin'),
];
