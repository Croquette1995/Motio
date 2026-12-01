import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/vocabulary/data/tatoeba_service.dart';
import 'package:lexiflow/src/features/vocabulary/domain/tatoeba_sentence.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word.dart';
import 'package:lexiflow/src/features/vocabulary/presentation/widgets/tatoeba_examples_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTatoebaService extends TatoebaService {
  _FakeTatoebaService(this.sentences);

  final List<TatoebaSentence> sentences;

  @override
  Future<List<TatoebaSentence>> getExamplesForWord({
    required String word,
    required String from,
    required String to,
    int limit = 10,
    bool random = false,
  }) async {
    return sentences;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  final sampleWord = Word(
    id: 1,
    term: 'serendipity',
    translation: 'sérendipité / heureuse trouvaille',
    contextSentence: 'Finding this book was pure serendipity.',
    category: 'Culture',
    level: 'B2',
    createdAt: DateTime(2025, 1, 1),
  );

  final sampleSentences = [
    const TatoebaSentence(
      id: 101,
      textSource:
          'Finding this quiet little bookshop in the middle of town was pure serendipity.',
      textTarget:
          'Trouver cette petite librairie calme en centre-ville fut une pure sérendipité.',
    ),
    const TatoebaSentence(
      id: 102,
      textSource: 'Many scientific discoveries happen by serendipity.',
      textTarget:
          'De nombreuses découvertes scientifiques se produisent par hasard heureux.',
    ),
  ];

  Widget buildHarness({
    required WidgetTester tester,
    required Size size,
    required TextScaler textScaler,
    required List<TatoebaSentence> sentences,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return ProviderScope(
      overrides: [
        tatoebaServiceProvider.overrideWithValue(_FakeTatoebaService(sentences)),
      ],
      child: MaterialApp(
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
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => TatoebaExamplesSheet.show(context, sampleWord),
                child: const Text('OPEN_TATOEBA'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'uses BottomSheet on compact and Dialog on medium+ across all 4 viewports + TextScaler 1.35',
    (tester) async {
      for (final (label, size) in referenceViewports) {
        for (final scaler in const [
          TextScaler.noScaling,
          TextScaler.linear(1.35),
        ]) {
          await tester.pumpWidget(
            buildHarness(
              tester: tester,
              size: size,
              textScaler: scaler,
              sentences: sampleSentences,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('OPEN_TATOEBA'));
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow on $label with $scaler',
          );
          expect(find.text('serendipity'), findsOneWidget);
          expect(
            find.textContaining('pure serendipity'),
            findsOneWidget,
          );

          if (size.width < MotioBreakpoints.widthMedium) {
            expect(find.byType(BottomSheet), findsOneWidget);
            expect(find.byType(Dialog), findsNothing);
          } else {
            expect(find.byType(Dialog), findsOneWidget);
            expect(find.byType(BottomSheet), findsNothing);
          }

          await tester.tap(find.byIcon(Icons.close));
          await tester.pumpAndSettle();
        }
      }
    },
  );

  testWidgets('renders empty state cleanly on compact height + TextScaler 1.35', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildHarness(
        tester: tester,
        size: const Size(844, 390),
        textScaler: const TextScaler.linear(1.35),
        sentences: const [],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('OPEN_TATOEBA'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.textContaining('Aucun exemple supplémentaire'), findsOneWidget);
  });
}
