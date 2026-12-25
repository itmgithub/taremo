// The app with made-up example data, for the store screenshots.
//
// Started by tool/screenshots.sh through `flutter drive`; the driver
// (screenshots_driver.dart) sends commands and takes the screenshots.
// Nothing here is part of the app that is released.

import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_driver/driver_extension.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:taremo/app.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/domain/clock.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/models/occurrence.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/repositories/settings_repository.dart';
import 'package:taremo/features/scanner/scanner_view.dart';
import 'package:taremo/router.dart';
import 'package:taremo/services/time_zone.dart';

import '../../test/support/fake_notification_service.dart';
import '../../test/support/fake_system_settings.dart';
import '../../test/support/memory_password_store.dart';
import '../demo/example_data.dart';

/// The moment shown in the screenshots: today at 9:41, the time the
/// simulator's status bar shows. Today, so the date in the iPad's status
/// bar matches the app.
final DateTime _now = () {
  final today = DateTime.now();
  return DateTime(today.year, today.month, today.day, 9, 41);
}();

class _FixedClock implements Clock {
  @override
  DateTime now() => _now.toUtc();
}

Future<void> main() async {
  late final ProviderContainer container;
  enableFlutterDriverExtension(
    handler: (command) => _handle(container, command),
  );
  WidgetsFlutterBinding.ensureInitialized();
  await refreshLocalTimeZone();

  final clock = _FixedClock();
  container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(AppDatabase.memory()),
      clockProvider.overrideWithValue(clock),
      notificationServiceProvider.overrideWithValue(FakeNotificationService()),
      systemSettingsProvider.overrideWithValue(
        FakeSystemSettings()
          ..fullScreen = true
          ..batteryUnrestricted = true,
      ),
      passwordServiceProvider.overrideWithValue(testPasswordService(clock.now)),
      scannerPreviewProvider.overrideWithValue(_fakePreview),
    ],
  );
  await _seed(container, _Language.en);
  runApp(
    UncontrolledProviderScope(container: container, child: const TaremoApp()),
  );
}

enum _Language { en, nl }

/// Commands from the driver: `reset:en`, `go:/history`, `scan:<code>`,
/// `complete:<task>`, `dismiss`. Answers `ok` once the screen has settled.
Future<String> _handle(ProviderContainer container, String? command) async {
  final (name, argument) = switch (command?.split(':')) {
    [final name] => (name, ''),
    [final name, ...final rest] => (name, rest.join(':')),
    _ => ('', ''),
  };
  final router = container.read(routerProvider);
  switch (name) {
    case 'reset':
      router.go('/');
      await _settle();
      await _seed(container, _Language.values.byName(argument));
    case 'go':
      router.go(argument);
    case 'complete':
      // The screen that completes the example task with this English name.
      final example = exampleTasks.firstWhere((t) => t.en == argument);
      final tasks = await container
          .read(taskRepositoryProvider)
          .watchAll()
          .first;
      final task = tasks.firstWhere(
        (t) => t.name == example.en || t.name == example.nl,
      );
      router.go('/task/${task.id}/complete');
    case 'scan':
      _detect?.call(argument);
    case 'dismiss':
      router.routerDelegate.navigatorKey.currentState?.pop();
    default:
      return 'unknown command: $command';
  }
  await _settle();
  return 'ok';
}

/// Waits for navigation, dialogs and data streams to finish.
Future<void> _settle() async {
  for (var i = 0; i < 3; i++) {
    await WidgetsBinding.instance.endOfFrame;
  }
  await Future<void>.delayed(const Duration(milliseconds: 900));
}

// --- Example data ---------------------------------------------------------

/// Clears the database and fills it with the example data in [language].
Future<void> _seed(ProviderContainer container, _Language language) async {
  final db = container.read(databaseProvider);
  await db.transaction(() async {
    for (final table in db.allTables) {
      await db.delete(table).go();
    }
  });
  final settings = container.read(settingsRepositoryProvider);
  await settings.setLanguage(
    language == _Language.nl
        ? LanguagePreference.dutch
        : LanguagePreference.english,
  );
  await settings.setOnboardingDone();
  await settings.setSecureStorageClaimed();
  await container.read(passwordServiceProvider).setPassword('example');

  final tasks = container.read(taskRepositoryProvider);
  final occurrences = container.read(occurrenceRepositoryProvider);
  final location = container.read(locationProvider)();
  final today = DateTime(_now.year, _now.month, _now.day);
  final historyFrom = today.subtract(const Duration(days: 6));
  final random = Random(7);
  var total = 0;

  for (final example in exampleTasks) {
    final name = language == _Language.nl ? example.nl : example.en;
    final task = Task(
      id: null,
      name: name,
      completion: exampleCompletion(example),
      schedule: RecurringSchedule(
        preset: example.preset,
        startsAt: historyFrom.toUtc(),
      ),
      points: example.points,
      pointsWindowMinutes: example.window,
      repeatAlarm: example.repeat,
      lateAfterMinutes: example.lateAfter,
      // Today's moments up to now are generated when the app starts.
      syncedUntil: today.toUtc(),
    );
    final id = await tasks.save(task);

    // Earlier days, and this morning's moments that are already done.
    final done = <Occurrence>[];
    for (final at in task.schedule.occurrencesBetween(
      historyFrom.toUtc(),
      _now.toUtc(),
      location,
    )) {
      final isToday = !at.isBefore(today.toUtc());
      // Water the plants is still open this morning (overdue).
      if (isToday && example.code == 'plants') continue;
      final missed = !isToday && random.nextInt(6) == 0;
      final completedAt = at.add(Duration(minutes: 2 + random.nextInt(25)));
      final points = missed
          ? 0
          : example.window != null &&
                completedAt.difference(at).inMinutes > example.window!
          ? 0
          : example.points;
      total += points;
      done.add(
        Occurrence(
          id: null,
          taskId: id,
          taskName: name,
          scheduledAt: at,
          status: missed ? OccurrenceStatus.missed : OccurrenceStatus.done,
          completedAt: missed ? null : completedAt,
          pointsAwarded: points,
        ),
      );
    }
    await occurrences.insertAll(done);
  }
  await container.read(pointsRepositoryProvider).add(total);

  final ladder = container.read(ladderRepositoryProvider);
  for (final step in exampleLadder) {
    await ladder.save(
      LadderStep(
        id: null,
        points: step.points,
        name: language == _Language.nl ? step.nl : step.en,
      ),
    );
  }
  await container.read(afterChangeProvider).call();
}

// --- Scanner --------------------------------------------------------------

/// Delivers a scanned code to the open scanner.
void Function(String code)? _detect;

/// Simulators have no camera: a QR code on a sticker on a dark surface.
Widget _fakePreview(
  BuildContext context, {
  required MobileScannerController controller,
  required void Function(BarcodeCapture capture) onDetect,
  required Widget Function(BuildContext, MobileScannerException) errorBuilder,
}) {
  _detect = (code) =>
      onDetect(BarcodeCapture(barcodes: [Barcode(rawValue: code)]));
  return const DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        radius: 1.1,
        colors: [Color(0xFF5B5148), Color(0xFF231F1B)],
      ),
    ),
    child: Center(
      child: SizedBox(
        width: 190,
        height: 190,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xFFF7F4EE),
            borderRadius: BorderRadius.all(Radius.circular(14)),
            boxShadow: [BoxShadow(blurRadius: 18, color: Color(0x66000000))],
          ),
          child: Padding(
            padding: EdgeInsets.all(18),
            child: CustomPaint(painter: _QrPainter()),
          ),
        ),
      ),
    ),
  );
}

/// Paints something that looks like a QR code (it does not need to scan).
class _QrPainter extends CustomPainter {
  const _QrPainter();

  static const _modules = 25;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _modules;
    final paint = Paint()..color = const Color(0xFF1C1C1C);
    final random = Random(42);

    bool inFinder(int x, int y) {
      bool near(int fx, int fy) =>
          x >= fx && x < fx + 8 && y >= fy && y < fy + 8;
      return near(0, 0) || near(_modules - 8, 0) || near(0, _modules - 8);
    }

    for (var y = 0; y < _modules; y++) {
      for (var x = 0; x < _modules; x++) {
        if (!inFinder(x, y) && random.nextBool()) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
        }
      }
    }
    for (final (fx, fy) in [(0, 0), (_modules - 7, 0), (0, _modules - 7)]) {
      final outer = Rect.fromLTWH(fx * cell, fy * cell, 7 * cell, 7 * cell);
      canvas
        ..drawRect(outer, paint)
        ..drawRect(
          outer.deflate(cell),
          Paint()..color = const Color(0xFFF7F4EE),
        )
        ..drawRect(outer.deflate(2 * cell), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
