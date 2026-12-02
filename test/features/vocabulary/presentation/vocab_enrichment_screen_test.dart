import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/core/database/database_providers.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/bauhaus_theme.dart';
import 'package:lexiflow/src/features/settings/domain/cefr_level.dart';
import 'package:lexiflow/src/features/vocabulary/application/vocab_enrichment_service.dart';
import 'package:lexiflow/src/features/vocabulary/data/tatoeba_service.dart';
import 'package:lexiflow/src/features/vocabulary/domain/tatoeba_sentence.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word_frequency_service.dart';
import 'package:lexiflow/src/features/vocabulary/presentation/vocab_enrichment_controller.dart';
import 'package:lexiflow/src/features/vocabulary/presentation/vocab_enrichment_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ScriptedTatoebaService extends TatoebaService {
  _ScriptedTatoebaService(this.fetchScript);

  final Future<List<TatoebaSentence>> Function() fetchScript;

  @override
  Future<List<TatoebaSentence>> searchSentences({
    required String from,
    required String to,
    String query = '',
    bool random = true,
    int pageSize = 5,
    int wordCountMin = 3,
    int wordCountMax = 12,
  }) =>
      fetchScript();
}

class _FixedEnrichmentNotifier extends VocabEnrichmentNotifier {
  _FixedEnrichmentNotifier(this._initialState);

  final VocabEnrichmentState _initialState;

  @override
  VocabEnrichmentState build() => _initialState;
}

void main() {
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  late AppDatabase testDb;

  setUpAll(() async {
    await WordFrequencyService.preloadLanguage('en');
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'user_level_onboarded': true,
      'user_cefr_level': 'A1',
    });
    testDb = AppDatabase(NativeDatabase.memory());
    await testDb.seedInitialData();
  });

  tearDown(() async {
    await testDb.close();
  });

  TatoebaSentence sentenceOf(String textSource, int id) =>
      TatoebaSentence(
        id: id,
        textSource: textSource,
        textTarget: 'traduction $textSource',
      );

  Widget harness({
    required AppDatabase db,
    required TatoebaService tatoeba,
    required Widget child,
    TextScaler textScaler = TextScaler.noScaling,
    VocabEnrichmentState? fixedState,
  }) {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        tatoebaServiceProvider.overrideWithValue(tatoeba),
        vocabEnrichmentServiceProvider.overrideWith((ref) {
          return VocabEnrichmentService(
            wordRepository: ref.watch(wordRepositoryProvider),
            tatoebaService: tatoeba,
            translationResolver: (term) async => 'trad-$term',
          );
        }),
        if (fixedState != null)
          vocabEnrichmentProvider.overrideWith(
            () => _FixedEnrichmentNotifier(fixedState),
          ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('fr'),
        theme: bauhausTheme(),
        builder: (context, inner) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: Builder(
            builder: (scopedContext) => ResponsiveScope.fromContext(
              context: scopedContext,
              child: inner ?? const SizedBox.shrink(),
            ),
          ),
        ),
        home: child,
      ),
    );
  }

  testWidgets('idle state exposes the active level and the 1-click button',
      (tester) async {
    await tester.pumpWidget(harness(
      db: testDb,
      tatoeba: _ScriptedTatoebaService(() async => []),
      child: const VocabEnrichmentScreen(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('ENRICHIR MON NIVEAU A1'), findsOneWidget);
    expect(find.text('Couverture du A1 : 20 / 500 mots'), findsOneWidget);
    expect(find.text('ENRICHIR MON NIVEAU'), findsOneWidget);
  });

  testWidgets('running state shows live progress and cancellation',
      (tester) async {
    final gates = <Completer<List<TatoebaSentence>>>[];
    var callIndex = 0;
    final tatoeba = _ScriptedTatoebaService(() {
      final completer = Completer<List<TatoebaSentence>>();
      gates.add(completer);
      callIndex++;
      if (callIndex == 1) {
        completer.complete([sentenceOf('the dog wandered station', 1)]);
      }
      return completer.future;
    });

    await tester.pumpWidget(harness(
      db: testDb,
      tatoeba: tatoeba,
      child: const VocabEnrichmentScreen(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ENRICHIR MON NIVEAU'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ENRICHISSEMENT DU A1'), findsOneWidget);
    expect(find.textContaining('21 / 500 mots ajoutés'), findsOneWidget);

    await tester.tap(find.text('ANNULER'));
    await tester.pump();
    completerRelease(gates, [sentenceOf('station office', 3)]);
    await tester.pumpAndSettle();

    expect(find.text('ENRICHISSEMENT INTERROMPU'), findsOneWidget);
    expect(find.textContaining('1 mots ajoutés au A1'), findsOneWidget);
  });

  testWidgets('network failure surfaces a retry', (tester) async {
    final tatoeba = _ScriptedTatoebaService(
      () async => throw const TatoebaFetchException('Network error'),
    );

    await tester.pumpWidget(harness(
      db: testDb,
      tatoeba: tatoeba,
      child: const VocabEnrichmentScreen(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ENRICHIR MON NIVEAU'));
    await tester.pumpAndSettle();

    expect(find.text('ENRICHISSEMENT SUSPENDU'), findsOneWidget);
    expect(find.textContaining('Impossible de joindre Tatoeba'), findsOneWidget);
    expect(find.text('RÉESSAYER'), findsOneWidget);
  });

  testWidgets('quota already reached is detected as done without any fetch',
      (tester) async {
    for (var i = 0; i < 479; i++) {
      await testDb.into(testDb.wordsTable).insert(WordsTableCompanion.insert(
            term: 'zzfill$i',
            translation: '$i',
            contextSentence: 'filler $i',
            category: 'Daily Life & Home',
            level: 'A1',
          ));
    }

    var fetchCalls = 0;
    final tatoeba = _ScriptedTatoebaService(() {
      fetchCalls++;
      return fetchCalls == 1
          ? Future.value([sentenceOf('the dog likes station', 9)])
          : Future.value([]);
    });

    await tester.pumpWidget(harness(
      db: testDb,
      tatoeba: tatoeba,
      child: const VocabEnrichmentScreen(),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('Couverture du A1 : 499 / 500'), findsOneWidget);

    await tester.tap(find.text('ENRICHIR MON NIVEAU'));
    await tester.pumpAndSettle();

    expect(fetchCalls, 1,
        reason: 'le niveau A1 n\'a plus qu\'un mot manquant : 1 page suffit');
    expect(find.text('ENRICHISSEMENT TERMINÉ'), findsOneWidget);
    expect(find.textContaining('1 mots ajoutés au A1'), findsOneWidget);
  });

  group('VocabEnrichmentScreen multi-breakpoint tests', () {
    final phaseStates = <(String, VocabEnrichmentState)>[
      ('idle', const VocabEnrichmentState(phase: VocabEnrichmentPhase.idle)),
      (
        'running',
        const VocabEnrichmentState(
          phase: VocabEnrichmentPhase.running,
          level: CefrLevel.a1,
          baseWords: 20,
          addedWords: 12,
          targetWords: 500,
          sentencesAnalyzed: 45,
        ),
      ),
      (
        'done',
        const VocabEnrichmentState(
          phase: VocabEnrichmentPhase.done,
          level: CefrLevel.a1,
          addedWords: 12,
          sentencesAnalyzed: 45,
        ),
      ),
      (
        'cancelled',
        const VocabEnrichmentState(
          phase: VocabEnrichmentPhase.cancelled,
          level: CefrLevel.a1,
          addedWords: 5,
          sentencesAnalyzed: 18,
        ),
      ),
      (
        'failed',
        const VocabEnrichmentState(
          phase: VocabEnrichmentPhase.failed,
          level: CefrLevel.a1,
          errorMessage: 'Impossible de joindre Tatoeba',
        ),
      ),
    ];

    testWidgets(
      'renders all 5 phases cleanly without overflow across 4 viewports and TextScaler 1.35',
      (tester) async {
        for (final (phaseLabel, phaseState) in phaseStates) {
          for (final (viewportLabel, size) in referenceViewports) {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.reset);

            await tester.pumpWidget(
              harness(
                db: testDb,
                tatoeba: _ScriptedTatoebaService(() async => []),
                textScaler: const TextScaler.linear(1.35),
                fixedState: phaseState,
                child: const VocabEnrichmentScreen(),
              ),
            );
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow on phase=$phaseLabel, viewport=$viewportLabel',
            );
            expect(find.byType(AdaptivePageContainer), findsOneWidget);
          }
        }
      },
    );
  });
}

void completerRelease(
  List<Completer<List<TatoebaSentence>>> gates,
  List<TatoebaSentence> sentences,
) {
  for (final gate in gates) {
    if (!gate.isCompleted) {
      gate.complete(sentences);
      return;
    }
  }
}
