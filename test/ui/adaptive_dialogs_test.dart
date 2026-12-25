import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    // Regression: the prompt's controller was disposed as soon as the result
    // was returned, while the dialog was still animating out ("Code invoeren"
    // in the scanner ended in a red error screen).
    testWidgets('text prompt, then another dialog: ${platform.name}', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      String? result;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  final code = await showAdaptiveTextPrompt(
                    context,
                    title: 'Enter code',
                    message: 'Type the code',
                    confirmLabel: 'OK',
                    fieldLabel: 'Code',
                  );
                  result = code;
                  if (code == null || !context.mounted) return;
                  await showAdaptiveMessage(
                    context,
                    title: 'Done',
                    message: code,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'blue whale');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(result, 'blue whale');
      expect(find.text('Done'), findsOneWidget);
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
