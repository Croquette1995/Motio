import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/vocabulary/data/tatoeba_service.dart';
import 'package:lexiflow/src/features/vocabulary/data/wiktionary_provider.dart';
import 'package:lexiflow/src/features/vocabulary/domain/tatoeba_sentence.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word_details.dart';
import 'package:lexiflow/src/features/vocabulary/presentation/category_screen.dart';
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
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  const sampleWiktionary = WordDetails(
    term: 'hello',
    definitions: [
      WordDefinition(
        partOfSpeech: 'Interjection',
        text: 'Used as a greeting when meeting someone.',
        example: 'Hello, nice to meet you!',
      ),
    ],
    synonyms: ['hi', 'greetings'],
    translations: [WordTranslation(language: 'Français', term: 'bonjour')],
    linguisticBridge: 'Formule de salutation universelle en anglais.',
  );

  const sampleSentences = [
    TatoebaSentence(
      id: 401,
      textSource: 'Hello, how are you doing today?',
      textTarget: 'Bonjour, comment allez-vous aujourd’hui ?',
    ),
  ];

  late AppDatabase testDb;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    testDb = AppDatabase(NativeDatabase.memory());
    await testDb.seedInitialData();
  });

  tearDown(() async {
    await testDb.close();
  });

  Widget buildHarness({
    required WidgetTester tester,
    required Size size,
    TextScaler textScaler = TextScaler.noScaling,
    Key? appKey,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(testDb),
        tatoebaServiceProvider.overrideWithValue(
          _FakeTatoebaService(sampleSentences),
        ),
        wordDetailsProvider.overrideWith(
          (ref, term) async => sampleWiktionary,
        ),
      ],
      child: MaterialApp(
        key: appKey,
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
        home: const CategoryScreen(),
      ),
    );
  }

  group('CategoryScreen multi-breakpoint tests', () {
    testWidgets(
      'renders without overflow across all 4 reference viewports and TextScaler 1.35',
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
            expect(find.byKey(const ValueKey('vocab-list-pane')), findsOneWidget);
            final listScrollable = find.descendant(
              of: find.byKey(const ValueKey('vocab-list-pane')),
              matching: find.byType(Scrollable),
            );
            await tester.scrollUntilVisible(
              find.text('hello'),
              200,
              scrollable: listScrollable.first,
            );
            await tester.pumpAndSettle();
            expect(find.text('hello'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        }
      },
    );

    testWidgets(
      'compact and medium render expandable Wiktionary and modal Tatoeba sheet',
      (tester) async {
        for (final size in const [Size(390, 844), Size(768, 1024)]) {
          await tester.pumpWidget(buildHarness(tester: tester, size: size));
          await tester.pumpAndSettle();

          expect(find.text('Définitions et détails'), findsWidgets);
          await tester.tap(find.text('Définitions et détails').first);
          await tester.pumpAndSettle();
          expect(find.text('Définitions :'), findsOneWidget);

          final tatoebaBtn = find.text('Autres phrases Tatoeba').first;
          await tester.ensureVisible(tatoebaBtn);
          await tester.pumpAndSettle();
          await tester.tap(tatoebaBtn);
          await tester.pumpAndSettle();
          expect(
            find.text('Hello, how are you doing today?'),
            findsOneWidget,
          );

          if (size.width < MotioBreakpoints.widthMedium) {
            expect(find.byType(BottomSheet), findsOneWidget);
          } else {
            expect(find.byType(Dialog), findsOneWidget);
          }

          await tester.tap(find.byIcon(Icons.close));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'expanded+ uses 2-pane List-Detail with integrated Wiktionary and Tatoeba',
      (tester) async {
        for (final size in const [Size(844, 390), Size(1280, 800)]) {
          await tester.pumpWidget(
            buildHarness(
              tester: tester,
              size: size,
              textScaler: const TextScaler.linear(1.35),
              appKey: UniqueKey(),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text('Sélectionnez un élément pour afficher les détails.'),
            findsOneWidget,
          );

          final listScrollable = find.descendant(
            of: find.byKey(const ValueKey('vocab-list-pane')),
            matching: find.byType(Scrollable),
          );
          await tester.scrollUntilVisible(
            find.text('hello'),
            200,
            scrollable: listScrollable.first,
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('hello'));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byKey(const ValueKey('vocab-list-pane')), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith(
                    'vocab-detail-pane-',
                  ),
            ),
            findsOneWidget,
          );

          // Integrated Wiktionary + Tatoeba are shown directly without extra tap
          expect(find.text('Définitions :'), findsOneWidget);
          expect(find.text('EXEMPLES EN CONTEXTE TATOEBA'), findsOneWidget);
          expect(
            find.text('Hello, how are you doing today?'),
            findsOneWidget,
          );

          final listRect = tester.getRect(
            find.byKey(const ValueKey('vocab-list-pane')),
          );
          final detailRect = tester.getRect(
            find.byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith(
                    'vocab-detail-pane-',
                  ),
            ),
          );
          expect(detailRect.left, greaterThan(listRect.left));
        }
      },
    );

    testWidgets(
      'preserves selected word across 1-pane <-> 2-pane resize transitions',
      (tester) async {
        const appKey = ValueKey('category-resize-app');

        // 1. Start in desktop 2-pane and select a word
        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            size: const Size(1280, 800),
            appKey: appKey,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('hello'));
        await tester.pumpAndSettle();
        expect(find.text('Définitions :'), findsOneWidget);

        // 2. Resize to compact 1-pane -> selection stays open with back button
        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            size: const Size(390, 844),
            appKey: appKey,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('vocab-detail-back')), findsOneWidget);
        expect(find.byKey(const ValueKey('vocab-list-pane')), findsNothing);
        expect(find.text('Définitions :'), findsOneWidget);

        // 3. Resize back to desktop 2-pane -> selection still open alongside list
        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            size: const Size(1280, 800),
            appKey: appKey,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('vocab-list-pane')), findsOneWidget);
        expect(find.byKey(const ValueKey('vocab-detail-back')), findsNothing);
        expect(find.text('Définitions :'), findsOneWidget);

        // 4. Resize to compact, tap back to return to list, select from 1-pane, resize up
        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            size: const Size(390, 844),
            appKey: appKey,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('vocab-detail-back')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('vocab-list-pane')), findsOneWidget);

        await tester.tap(find.text('hello'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('vocab-detail-back')), findsOneWidget);

        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            size: const Size(1280, 800),
            appKey: appKey,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('vocab-list-pane')), findsOneWidget);
        expect(find.text('Définitions :'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
