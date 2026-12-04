import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/learning_engine/domain/practice_mode.dart';
import 'package:lexiflow/src/features/practice_cloze/presentation/cloze_view.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word.dart';

void main() {
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  final targetWord = Word(
    id: 1,
    term: 'journey',
    translation: 'voyage',
    contextSentence: 'Our journey across the mountains took three days.',
    category: 'travel',
    level: 'A2',
    createdAt: DateTime(2026),
  );

  final distractors = [
    Word(
      id: 2,
      term: 'station',
      translation: 'gare',
      contextSentence: 'Meet me at the station.',
      category: 'travel',
      level: 'A2',
      createdAt: DateTime(2026),
    ),
    Word(
      id: 3,
      term: 'ticket',
      translation: 'billet',
      contextSentence: 'I bought a ticket.',
      category: 'travel',
      level: 'A2',
      createdAt: DateTime(2026),
    ),
    Word(
      id: 4,
      term: 'luggage',
      translation: 'bagages',
      contextSentence: 'Pack your luggage.',
      category: 'travel',
      level: 'A2',
      createdAt: DateTime(2026),
    ),
  ];

  Widget buildHarness({
    required WidgetTester tester,
    required Size size,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('fr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: Builder(
          builder: (scopedContext) => ResponsiveScope.fromContext(
            context: scopedContext,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
      home: Scaffold(
        body: ClozePracticeView(
          key: UniqueKey(),
          word: targetWord,
          availableWords: [targetWord, ...distractors],
        ),
      ),
    );
  }

  group('ClozePracticeView multi-breakpoint tests', () {
    testWidgets(
      'renders without overflow across all 4 viewports and TextScaler 1.35 (before & after answer)',
      (tester) async {
        for (final (label, size) in referenceViewports) {
          for (final scaler in const [
            TextScaler.noScaling,
            TextScaler.linear(1.35),
          ]) {
            await tester.pumpWidget(
              buildHarness(tester: tester, size: size, textScaler: scaler),
            );
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Initial overflow on $label with $scaler',
            );
            expect(find.byType(ReadableMeasureBox), findsAtLeastNWidgets(1));

            await tester.tap(find.text('journey'));
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Answered overflow on $label with $scaler',
            );
            expect(
              find.text('Excellent ! Le mot est validé en contexte.'),
              findsOneWidget,
            );
          }
        }
      },
    );

    testWidgets(
      'uses 1 column on compact, 2 columns on medium, and side-by-side AdaptiveSupportingPane on expanded+',
      (tester) async {
        // Compact (390x844): 1 column of options below prompt
        await tester.pumpWidget(
          buildHarness(tester: tester, size: const Size(390, 844)),
        );
        await tester.pumpAndSettle();

        final compactGrid = tester.widget<AdaptiveResponsiveGrid>(
          find.byKey(const ValueKey('cloze-options-grid')),
        );
        expect(compactGrid.maxColumns, 1);

        final compactPrompt = tester.getTopLeft(
          find.byKey(const ValueKey('cloze-prompt-pane')),
        );
        final compactOptions = tester.getTopLeft(
          find.byKey(const ValueKey('cloze-options-pane')),
        );
        expect(compactOptions.dy, greaterThan(compactPrompt.dy));

        // Medium (768x1024): 2 columns of options below prompt
        await tester.pumpWidget(
          buildHarness(tester: tester, size: const Size(768, 1024)),
        );
        await tester.pumpAndSettle();

        final mediumGrid = tester.widget<AdaptiveResponsiveGrid>(
          find.byKey(const ValueKey('cloze-options-grid')),
        );
        expect(mediumGrid.maxColumns, 2);

        // Expanded+ (844x390 and 1280x800): prompt & options side-by-side
        for (final size in const [Size(844, 390), Size(1280, 800)]) {
          await tester.pumpWidget(buildHarness(tester: tester, size: size));
          await tester.pumpAndSettle();

          final promptTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('cloze-prompt-pane')),
          );
          final optionsTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey('cloze-options-pane')),
          );
          expect(optionsTopLeft.dx, greaterThan(promptTopLeft.dx));
          expect(optionsTopLeft.dy, closeTo(promptTopLeft.dy, 2.0));
        }
      },
    );

    testWidgets(
      'freeText mode renders without overflow across 4 viewports + TextScaler 1.35 and tracks hint usage',
      (tester) async {
        for (final (label, size) in referenceViewports) {
          for (final scaler in const [
            TextScaler.noScaling,
            TextScaler.linear(1.35),
          ]) {
            bool? submittedSuccess;
            bool? submittedHint;

            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.reset);

            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                locale: const Locale('fr'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: scaler),
                  child: Builder(
                    builder: (scopedContext) => ResponsiveScope.fromContext(
                      context: scopedContext,
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
                home: Scaffold(
                  body: ClozePracticeView(
                    key: UniqueKey(),
                    word: targetWord,
                    availableWords: [targetWord, ...distractors],
                    inputMode: ClozeInputMode.freeText,
                    onAnswerSubmittedWithMeta: (ok, {usedHint = false}) {
                      submittedSuccess = ok;
                      submittedHint = usedHint;
                    },
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'FreeText initial overflow on $label with $scaler',
            );

            await tester.tap(find.byKey(const ValueKey('cloze-hint-btn')));
            await tester.pumpAndSettle();

            await tester.enterText(
              find.byKey(const ValueKey('cloze-freetext-input')),
              'journey',
            );
            await tester.tap(find.byKey(const ValueKey('cloze-submit-btn')));
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'FreeText answered overflow on $label with $scaler',
            );
            expect(submittedSuccess, isTrue);
            expect(submittedHint, isTrue);
          }
        }
      },
    );
  });
}
