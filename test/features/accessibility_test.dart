import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/domain/models/code_phrase.dart';
import 'package:taremo/domain/models/completion_method.dart';
import 'package:taremo/domain/models/ladder_step.dart';
import 'package:taremo/domain/models/task.dart';
import 'package:taremo/domain/recurrence/schedule.dart';
import 'package:taremo/domain/recurrence/time_of_day.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';

import '../support/fake_camera.dart';
import '../support/widget_app.dart';

/// Every screen with large text, Flutter's accessibility
/// guidelines, and on a tablet. VoiceOver and TalkBack
/// themselves still need a check on a device.
void main() {
  setUpAll(initTestTimeZone);

  const routes = [
    '/',
    // The scanner is in screens_smoke_test.dart; its camera streams outlive
    // the app in a test.
    '/task/2/complete', // typing a task code
    '/history',
    '/ladder',
    '/onboarding',
    '/settings',
    '/settings/tasks',
    '/settings/tasks/new',
    '/settings/tasks/1',
    '/settings/ladder',
    '/settings/ladder/new',
    '/settings/security',
    '/settings/permissions',
    '/settings/about',
    '/settings/about/third-party',
  ];

  Future<void> addData(ProviderContainer c) async {
    await c
        .read(taskRepositoryProvider)
        .save(
          Task(
            id: null,
            name: 'Water the plants in the living room',
            description: 'And the ones on the balcony',
            completion: QrCodeCompletion(CodePhrase.tryParse('plants')!),
            schedule: RecurringSchedule(
              preset: DailyPreset(const [ClockTime(8, 0), ClockTime(18, 0)]),
              startsAt: DateTime.utc(2026),
            ),
            points: 3,
            pointsWindowMinutes: 30,
            repeatAlarm: true,
          ),
        );
    await c
        .read(taskRepositoryProvider)
        .save(
          Task(
            id: null,
            name: 'Homework',
            completion: TaskCodeCompletion(CodePhrase.tryParse('2468')!),
            schedule: OnceSchedule(DateTime.utc(2026, 2)),
          ),
        );
    await c
        .read(ladderRepositoryProvider)
        .save(const LadderStep(id: null, points: 5, name: 'Bronze'));
    await c.read(pointsRepositoryProvider).add(3);
  }

  Future<void> forEveryScreen(
    WidgetTester tester,
    TargetPlatform platform,
    Future<void> Function(String route) check,
  ) async {
    fakeDeniedCamera(tester);
    final app = await WidgetTestApp.start(
      tester,
      platform: platform,
      setUp: addData,
    );
    for (final route in routes) {
      await app.go(route);
      expect(tester.takeException(), isNull, reason: route);
      await check(route);
    }
    await app.stop();
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group(platform.name, () {
      testWidgets('text at 200 %', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await forEveryScreen(tester, platform, (_) async {});
      });

      testWidgets('tap targets, labels and contrast', (tester) async {
        final semantics = tester.ensureSemantics();
        if (platform == TargetPlatform.iOS) {
          // iOS's secondary and tinted system colours are below WCAG AA on
          // purpose; with "Increase Contrast" (Settings → Accessibility) they
          // become darker. We keep the native colours and check contrast
          // with that setting on.
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(highContrast: true);
          addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
          );
        }
        final guidelines = [
          if (platform == TargetPlatform.iOS)
            iOSTapTargetGuideline
          else
            androidTapTargetGuideline,
          labeledTapTargetGuideline,
          textContrastGuideline,
        ];
        final problems = <String>[];
        await forEveryScreen(tester, platform, (route) async {
          for (final guideline in guidelines) {
            final result = await guideline.evaluate(tester);
            if (!result.passed) problems.add('$route: ${result.reason}');
          }
        });
        semantics.dispose();
        problems.removeWhere(
          (p) => platform == TargetPlatform.iOS && _acceptedOnIos(p),
        );
        expect(problems, isEmpty, reason: problems.join('\n\n'));
      });

      testWidgets(
        'tablet in landscape: content at most $maxContentWidth wide',
        (tester) async {
          tester.view.physicalSize = const Size(1366, 1024);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await forEveryScreen(tester, platform, (route) async {
            for (final element in find.byType(Text).evaluate()) {
              final box = element.renderObject! as RenderBox;
              if (!box.hasSize || !box.attached) continue;
              final left = box.localToGlobal(Offset.zero).dx;
              final right = left + box.size.width;
              // Inside the centred column (navigation bars excepted: they
              // span the full width).
              if (left < (1366 - maxContentWidth) / 2 - 1 ||
                  right > (1366 + maxContentWidth) / 2 + 1) {
                final inBar = find
                    .ancestor(
                      of: find.byWidget(element.widget),
                      matching: find.byWidgetPredicate(
                        (w) =>
                            w is CupertinoSliverNavigationBar ||
                            w is CupertinoNavigationBar ||
                            w is SliverAppBar ||
                            w is FloatingActionButton,
                      ),
                    )
                    .evaluate()
                    .isNotEmpty;
                expect(
                  inBar,
                  isTrue,
                  reason:
                      '$route: "${(element.widget as Text).data}" at '
                      '$left–$right',
                );
              }
            }
          });
        },
      );
    });
  }
}

/// Findings that are accepted on iOS, because the system apps look the same.
bool _acceptedOnIos(String problem) {
  // The segmented control (history filter) is 28 pt high, like
  // UISegmentedControl.
  if (problem.startsWith('/history: ') &&
      problem.contains('isInMutuallyExclusiveGroup') &&
      !problem.contains('Expected contrast')) {
    return true;
  }
  // iOS's secondaryLabel colour stays at 4.2:1 even with "Increase
  // Contrast" on (Apple's choice). Anything below 4.0 still fails.
  final ratios = [
    for (final m in RegExp(
      r'found (\d+\.\d+) for a font size',
    ).allMatches(problem))
      double.parse(m[1]!),
  ];
  return ratios.isNotEmpty && ratios.every((r) => r >= 4.0);
}
