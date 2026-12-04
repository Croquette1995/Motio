import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/learning_engine/domain/study_session.dart';
import 'package:lexiflow/src/features/learning_engine/domain/word_progress.dart';
import 'package:lexiflow/src/features/learning_engine/presentation/session_controller.dart';
import 'package:lexiflow/src/features/learning_engine/presentation/session_screen.dart';
import 'package:lexiflow/src/features/vocabulary/domain/word.dart';
import 'package:lexiflow/src/features/vocabulary/presentation/vocabulary_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedSessionNotifier extends SessionNotifier {
  _FixedSessionNotifier(this._initialState);
  final SessionState _initialState;

  @override
  SessionState build() => _initialState;
}

void main() {
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  final sampleWords = List<Word>.generate(
    8,
    (i) => Word(
      id: i + 1,
      term: 'word$i',
      translation: 'mot$i',
      contextSentence: 'This is a sentence containing word$i in context.',
      category: 'general',
      level: 'A1',
      createdAt: DateTime(2026),
    ),
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildHarness({
    required WidgetTester tester,
    required SessionState sessionState,
    required Size size,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return ProviderScope(
      overrides: [
        sessionControllerProvider.overrideWith(
          () => _FixedSessionNotifier(sessionState),
        ),
        allWordsProvider.overrideWith((ref) async => sampleWords),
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
        home: const SessionScreen(),
      ),
    );
  }

  SessionState buildActiveState({PracticeMode mode = PracticeMode.canvas}) {
    final cards = sampleWords
        .map(
          (w) => SessionCard(
            word: w,
            progress: WordProgress(wordId: w.id),
          ),
        )
        .toList();
    final session = StudySession(initialCards: cards);
    session.completedCards.add(session.remainingQueue.removeFirst());
    return SessionState(
      studySession: session,
      currentMode: mode,
      correctAnswers: 1,
      failedAnswers: 0,
    );
  }

  group('SessionScreen multi-breakpoint tests', () {
    testWidgets(
      'active session with BauhausProgress renders without overflow across all 4 viewports and TextScaler 1.35',
      (tester) async {
        for (final mode in PracticeMode.values) {
          for (final (label, size) in referenceViewports) {
            for (final scaler in const [
              TextScaler.noScaling,
              TextScaler.linear(1.35),
            ]) {
              await tester.pumpWidget(
                buildHarness(
                  tester: tester,
                  sessionState: buildActiveState(mode: mode),
                  size: size,
                  textScaler: scaler,
                ),
              );
              await tester.pumpAndSettle();

              expect(
                tester.takeException(),
                isNull,
                reason: 'Overflow in $mode on $label with $scaler',
              );
              expect(
                find.byKey(const ValueKey('session-progress-bar')),
                findsOneWidget,
              );
              expect(find.text('CARTE 2 / 8'), findsOneWidget);
            }
          }
        }
      },
    );

    testWidgets(
      'finished summary screen renders without overflow across all 4 viewports and TextScaler 1.35',
      (tester) async {
        const finishedState = SessionState(
          isFinished: true,
          correctAnswers: 14,
          failedAnswers: 3,
        );

        for (final (label, size) in referenceViewports) {
          for (final scaler in const [
            TextScaler.noScaling,
            TextScaler.linear(1.35),
          ]) {
            await tester.pumpWidget(
              buildHarness(
                tester: tester,
                sessionState: finishedState,
                size: size,
                textScaler: scaler,
              ),
            );
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason: 'Summary overflow on $label with $scaler',
            );
            expect(find.text('FÉLICITATIONS !'), findsOneWidget);
            expect(
              find.byKey(const ValueKey('session-summary-stats-card')),
              findsOneWidget,
            );
            expect(find.text('RETOUR À L\'ACCUEIL'), findsOneWidget);
          }
        }
      },
    );

    testWidgets(
      'displays relearning badge for failed/relearning card and consolidation summary count',
      (tester) async {
        final relearningCard = SessionCard(
          word: sampleWords.first,
          progress: WordProgress(
            wordId: sampleWords.first.id,
            status: WordStatus.learning,
            step: 0,
            relearningRemaining: 1,
            lapses: 1,
            lastReviewedAt: DateTime(2026),
          ),
          hasFailedOnce: true,
        );
        final activeSession = StudySession(initialCards: [relearningCard]);

        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            sessionState: SessionState(
              studySession: activeSession,
              currentMode: PracticeMode.adaptive,
            ),
            size: const Size(390, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('À CONSOLIDER'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Finished session with 1 card still in relearning
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        final finishedSession = StudySession(initialCards: [relearningCard]);
        finishedSession.completedCards.add(
          finishedSession.remainingQueue.removeFirst(),
        );
        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            sessionState: SessionState(
              studySession: finishedSession,
              isFinished: true,
              correctAnswers: 1,
              failedAnswers: 1,
            ),
            size: const Size(390, 844),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('1 mot(s) à consolider dès la prochaine séance.'),
          findsOneWidget,
        );
      },
    );
  });
}
