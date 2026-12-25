import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/application/use_cases/maintenance.dart';
import 'package:taremo/data/db/database.dart';
import 'package:taremo/domain/models/ladder_step.dart';

import '../support/widget_app.dart';

/// The score ladder.
void main() {
  setUpAll(initTestTimeZone);

  Future<void> addLadder(ProviderContainer c) async {
    // Saved out of order on purpose.
    for (final (points, name) in [
      (15, 'Gold'),
      (5, 'Bronze'),
      (10, 'Silver'),
    ]) {
      await c
          .read(ladderRepositoryProvider)
          .save(LadderStep(id: null, points: points, name: name));
    }
  }

  /// The texts in [texts] on screen, from top to bottom.
  List<String> topToBottom(WidgetTester tester, Set<String> texts) {
    final rows = [
      for (final element in find.byType(Text).evaluate())
        if (element.widget case Text(:final data?) when texts.contains(data))
          (
            text: data,
            top: tester.getTopLeft(find.byWidget(element.widget)).dy,
          ),
    ]..sort((a, b) => a.top.compareTo(b.top));
    return [for (final row in rows) row.text];
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group(platform.name, () {
      testWidgets('read-only ladder: lowest first, current step marked', (
        tester,
      ) async {
        final app = await WidgetTestApp.start(
          tester,
          platform: platform,
          setUp: (c) async {
            await addLadder(c);
            await c.read(pointsRepositoryProvider).add(12);
          },
        );
        await app.go('/ladder');

        expect(topToBottom(tester, {'Bronze', 'Silver', 'Gold'}), [
          'Bronze',
          'Silver',
          'Gold',
        ]);
        // 12 points: Bronze reached, Silver is the current step, Gold not yet.
        expect(
          topToBottom(tester, {'Bronze', 'Reached', 'Silver', 'Current step'}),
          ['Bronze', 'Reached', 'Silver', 'Current step'],
        );
        expect(find.text('Reached'), findsOneWidget);
        expect(find.text('Current step'), findsOneWidget);

        await app.stop();
      });

      testWidgets('ladder management lists the steps lowest first', (
        tester,
      ) async {
        final app = await WidgetTestApp.start(
          tester,
          platform: platform,
          setUp: addLadder,
        );
        await app.go('/settings/ladder');
        expect(topToBottom(tester, {'Bronze', 'Silver', 'Gold'}), [
          'Bronze',
          'Silver',
          'Gold',
        ]);
        await app.stop();
      });

      testWidgets('the editor refuses points that another step has', (
        tester,
      ) async {
        final app = await WidgetTestApp.start(
          tester,
          platform: platform,
          setUp: addLadder,
        );
        await app.go('/settings/ladder/new');

        final fields = find.byType(EditableText);
        await tester.enterText(fields.at(0), 'Copper'); // name
        await tester.enterText(fields.at(1), '5'); // points
        await tester.tap(find.text('Save'));
        await app.settle();

        expect(
          find.text('There is already a step with 5 points.'),
          findsOneWidget,
        );
        expect(app.location, '/settings/ladder/new');
        final steps = await tester.runAsync(
          () => app.container.read(ladderRepositoryProvider).watchAll().first,
        );
        expect(steps!.map((s) => s.name), ['Bronze', 'Silver', 'Gold']);

        await app.stop();
      });

      testWidgets('the description field stops at 140 characters', (
        tester,
      ) async {
        final app = await WidgetTestApp.start(tester, platform: platform);
        await app.go('/settings/ladder/new');

        final description = find.byType(EditableText).at(2);
        await tester.enterText(description, 'x' * 150);
        await tester.pump();
        expect(
          tester.widget<EditableText>(description).controller.text,
          hasLength(LadderStep.maxDescriptionLength),
        );

        await app.stop();
      });
    });
  }

  group('SaveLadderStep', () {
    late ProviderContainer container;
    late SaveLadderStep save;

    setUp(() {
      container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(AppDatabase.memory())],
      );
      save = container.read(saveLadderStepProvider);
    });
    tearDown(() async {
      await container.read(databaseProvider).close();
      container.dispose();
    });

    test('a description of up to 140 characters is accepted', () async {
      expect(
        await save(
          LadderStep(id: null, points: 5, name: 'A', description: 'x' * 140),
        ),
        isNull,
      );
      // An emoji counts as one character, as in the text field.
      expect(
        await save(
          LadderStep(
            id: null,
            points: 6,
            name: 'B',
            description: '👩‍👩‍👧' * 140,
          ),
        ),
        isNull,
      );
    });

    test('a longer description is refused', () async {
      expect(
        await save(
          LadderStep(id: null, points: 5, name: 'A', description: 'x' * 141),
        ),
        SaveLadderStepError.descriptionTooLong,
      );
    });
  });
}
