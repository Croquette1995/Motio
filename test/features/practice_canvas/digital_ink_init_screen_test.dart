import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/l10n/generated/app_localizations.dart';
import 'package:lexiflow/src/core/responsive/responsive.dart';
import 'package:lexiflow/src/core/theme/app_theme.dart';
import 'package:lexiflow/src/features/practice_canvas/presentation/digital_ink_init_screen.dart';
import 'package:lexiflow/src/features/practice_canvas/presentation/digital_ink_providers.dart';
import 'package:lexiflow/src/features/practice_canvas/services/digital_ink_service.dart';

class _FakeInkService extends DigitalInkRecognitionService {
  @override
  bool get isPlatformSupported => false;
}

class _FixedStateInkNotifier extends DigitalInkModelNotifier {
  _FixedStateInkNotifier(ModelInitState fixedState) : super(_FakeInkService()) {
    state = fixedState;
  }
}

void main() {
  const referenceViewports = <(String, Size)>[
    ('mobile portrait', Size(390, 844)),
    ('mobile landscape / compact height', Size(844, 390)),
    ('tablet portrait', Size(768, 1024)),
    ('desktop', Size(1280, 800)),
  ];

  Widget buildHarness({
    required WidgetTester tester,
    required Size size,
    required ModelInitState initState,
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return ProviderScope(
      overrides: [
        digitalInkModelNotifierProvider.overrideWith(
          (_) => _FixedStateInkNotifier(initState),
        ),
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
        home: const DigitalInkInitScreen(),
      ),
    );
  }

  group('DigitalInkInitScreen multi-breakpoint tests', () {
    testWidgets(
      'renders checking, downloading and error states without overflow across all 4 viewports + TextScaler 1.35',
      (tester) async {
        const states = [
          ModelInitState(status: ModelInitStatus.checking),
          ModelInitState(
            status: ModelInitStatus.downloading,
            currentLanguage: 'en',
            progress: 0.45,
          ),
          ModelInitState(
            status: ModelInitStatus.error,
            errorMessage: 'Échec du téléchargement des modèles de langue.',
          ),
        ];

        for (final state in states) {
          for (final (label, size) in referenceViewports) {
            for (final scaler in const [
              TextScaler.noScaling,
              TextScaler.linear(1.35),
            ]) {
              await tester.pumpWidget(
                buildHarness(
                  tester: tester,
                  size: size,
                  initState: state,
                  textScaler: scaler,
                ),
              );
              await tester.pump();

              expect(
                tester.takeException(),
                isNull,
                reason:
                    'Overflow in ${state.status} on $label with $scaler',
              );
              expect(find.text('Motio'), findsOneWidget);
            }
          }
        }
      },
    );

    testWidgets(
      'error action buttons sit side-by-side on wide desktop and stack vertically on narrow screen with TextScaler 1.35',
      (tester) async {
        const errorState = ModelInitState(
          status: ModelInitStatus.error,
          errorMessage: 'Erreur réseau.',
        );

        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            size: const Size(1280, 800),
            initState: errorState,
          ),
        );
        await tester.pump();

        final wideIgnore = tester.getTopLeft(find.text('IGNORER'));
        final wideRetry = tester.getTopLeft(find.text('RÉESSAYER'));
        expect(wideRetry.dx, greaterThan(wideIgnore.dx));
        expect(wideRetry.dy, equals(wideIgnore.dy));

        await tester.pumpWidget(
          buildHarness(
            tester: tester,
            size: const Size(390, 844),
            initState: errorState,
            textScaler: const TextScaler.linear(1.35),
          ),
        );
        await tester.pump();

        final narrowIgnore = tester.getTopLeft(find.text('IGNORER'));
        final narrowRetry = tester.getTopLeft(find.text('RÉESSAYER'));
        expect(narrowRetry.dy, greaterThan(narrowIgnore.dy));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
