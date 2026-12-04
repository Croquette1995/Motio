import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/practice_matching/presentation/matching_view.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word.dart';

void main() {
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  final words = List<Word>.generate(
    8,
    (i) => Word(
      id: i + 1,
      term: 'term_${i + 1}',
      translation: 'traduction_${i + 1}',
      contextSentence: 'Sample context sentence ${i + 1}.',
      category: 'general',
      level: 'A1',
      createdAt: DateTime(2026),
    ),
  );

  Widget buildHarness({
    required WidgetTester tester,
    required Size size,
    int pairCount = 6,
    VoidCallback? onComplete,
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
        body: MatchingPracticeView(
          words: words,
          pairCount: pairCount,
          onComplete: onComplete,
        ),
      ),
    );
  }

  group('MatchingPracticeView multi-breakpoint tests', () {
    testWidgets(
      'renders without overflow across all 4 viewports and TextScaler 1.35',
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
              reason: 'Overflow on $label with $scaler',
            );
            expect(find.text('PAIRES ASSOCIÉES : 0 / 6'), findsOneWidget);
          }
        }
      },
    );

    testWidgets(
      'caps board width on desktop and splits each side into 2 sub-columns on compactHeight/expanded+',
      (tester) async {
        // Portrait compact: 1 column per side
        await tester.pumpWidget(
          buildHarness(tester: tester, size: const Size(390, 844)),
        );
        await tester.pumpAndSettle();

        final compactLeftGrid = tester.widget<AdaptiveResponsiveGrid>(
          find.descendant(
            of: find.byKey(const ValueKey('matching-left-column')),
            matching: find.byType(AdaptiveResponsiveGrid),
          ),
        );
        expect(compactLeftGrid.maxColumns, 1);

        // Mobile landscape (844x390): 2 sub-columns per side to fit height cleanly
        await tester.pumpWidget(
          buildHarness(tester: tester, size: const Size(844, 390)),
        );
        await tester.pumpAndSettle();

        final landscapeLeftGrid = tester.widget<AdaptiveResponsiveGrid>(
          find.descendant(
            of: find.byKey(const ValueKey('matching-left-column')),
            matching: find.byType(AdaptiveResponsiveGrid),
          ),
        );
        expect(landscapeLeftGrid.maxColumns, 2);

        // Desktop (1280x800): board width bounded below 900dp
        await tester.pumpWidget(
          buildHarness(tester: tester, size: const Size(1280, 800)),
        );
        await tester.pumpAndSettle();

        final boardWidth = tester
            .getSize(find.byKey(const ValueKey('matching-board-container')))
            .width;
        expect(boardWidth, lessThanOrEqualTo(880.0));
      },
    );

    testWidgets('completes matching pairs and triggers onComplete', (
      tester,
    ) async {
      var completed = false;
      final twoWords = words.take(2).toList();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => ResponsiveScope.fromContext(
            context: context,
            child: child ?? const SizedBox.shrink(),
          ),
          home: Scaffold(
            body: MatchingPracticeView(
              words: twoWords,
              pairCount: 2,
              onComplete: () => completed = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('term_1'));
      await tester.pump();
      await tester.tap(find.text('traduction_1'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('PAIRES ASSOCIÉES : 1 / 2'), findsOneWidget);
      expect(completed, isFalse);

      await tester.tap(find.text('term_2'));
      await tester.pump();
      await tester.tap(find.text('traduction_2'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('PAIRES ASSOCIÉES : 2 / 2'), findsOneWidget);
      expect(completed, isTrue);
    });

    testWidgets('onCompleteWithResult records mistakes per wordId on mismatch', (
      tester,
    ) async {
      MatchingResult? result;
      final twoWords = words.take(2).toList();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => ResponsiveScope.fromContext(
            context: context,
            child: child ?? const SizedBox.shrink(),
          ),
          home: Scaffold(
            body: MatchingPracticeView(
              words: twoWords,
              pairCount: 2,
              sourceLanguageLabel: 'ALLEMAND',
              targetLanguageLabel: 'FRANÇAIS',
              onCompleteWithResult: (r) => result = r,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ALLEMAND'), findsOneWidget);
      expect(find.text('FRANÇAIS'), findsOneWidget);

      // Mismatch term_1 with traduction_2
      await tester.tap(find.text('term_1'));
      await tester.pump();
      await tester.tap(find.text('traduction_2'));
      await tester.pump(const Duration(milliseconds: 600));

      // Now match both correctly
      await tester.tap(find.text('term_1'));
      await tester.pump();
      await tester.tap(find.text('traduction_1'));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('term_2'));
      await tester.pump();
      await tester.tap(find.text('traduction_2'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(result, isNotNull);
      expect(result!.hasErrorFor(1), isTrue);
      expect(result!.hasErrorFor(2), isTrue);
    });
  });
}
