import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/features/referentiel/data/referentiel_seed_data.dart';
import 'package:lexiflow/src/features/referentiel/domain/bundle_validator.dart';
import 'package:lexiflow/src/features/referentiel/domain/exercise_type_policy.dart';
import 'package:lexiflow/src/features/referentiel/domain/grammar_lesson.dart';
import 'package:lexiflow/src/features/referentiel/domain/grammar_profile.dart';

LanguageRecord _langFromSpec(SeedLanguageSpec spec, int id) {
  return LanguageRecord(
    id: id,
    code: spec.code,
    nameL10n: spec.nameL10n,
    isNonLatin: spec.isNonLatin,
    grammarProfile: GrammarProfile.fromJson(spec.grammarProfile),
  );
}

Map<String, dynamic> _bundleFor(String code) => {
  'schema_version': '1.3',
  'lang': code,
  'conjugations': seedConjugationsV13.where((e) => e['lang'] == code).toList(),
  'declensions': seedDeclensionsV13.where((e) => e['lang'] == code).toList(),
  'lessons': seedLessonsV13.where((e) => e['lang'] == code).toList(),
};

LanguageRecord _jaLang() {
  return LanguageRecord(
    id: 10,
    code: 'ja',
    nameL10n: const {'fr': 'Japonais'},
    isNonLatin: true,
    grammarProfile: GrammarProfile.fromJson({
      'has_verb_groups': false,
      'has_declensions': false,
      'paradigms': <Map<String, dynamic>>[],
    }),
  );
}

void main() {
  group('Contenu pédagogique propre à chaque langue cible (Issue 72)', () {
    test('chaque langue seedée valide son bundle mono-langue sans erreur', () {
      for (final spec in seedLanguagesV13) {
        final lang = _langFromSpec(spec, 1);
        final result = BundleValidator.validateBundle(
          bundle: _bundleFor(spec.code),
          language: lang,
        );
        expect(
          result.errors,
          isEmpty,
          reason: 'Erreurs pour ${spec.code} : ${result.errors.join(' | ')}',
        );
      }
    });

    test(
      'chaque langue seedée a au moins une leçon publiée par niveau A1 à B2',
      () {
        const levels = ['A1', 'A2', 'B1', 'B2'];
        for (final spec in seedLanguagesV13) {
          for (final level in levels) {
            final published = seedLessonsV13.where(
              (l) =>
                  l['lang'] == spec.code &&
                  l['level'] == level &&
                  l['is_published'] == true,
            );
            expect(
              published,
              isNotEmpty,
              reason: 'Aucune leçon publiée $level pour ${spec.code}.',
            );
          }
        }
      },
    );

    test(
      "les types d'exercices seedés respectent la policy de chaque langue",
      () {
        for (final spec in seedLanguagesV13) {
          final lang = _langFromSpec(spec, 1);
          final allowed = ExerciseTypePolicy.allowedTypes(lang);
          final lessons = seedLessonsV13.where((l) => l['lang'] == spec.code);
          for (final lesson in lessons) {
            for (final ex in (lesson['exercises'] as List)) {
              final type = LessonExerciseType.fromCode(ex['type'] as String);
              expect(
                allowed.contains(type),
                isTrue,
                reason:
                    'Type ${type.code} non autorisé pour ${spec.code} (${lesson['slug']}).',
              );
            }
          }
        }
      },
    );

    test('un bundle mélangeant deux langues est refusé', () {
      final deLang = _langFromSpec(
        seedLanguagesV13.firstWhere((s) => s.code == 'de'),
        3,
      );
      final mixed = _bundleFor('de');
      mixed['lessons'] = [
        ...(mixed['lessons'] as List),
        {
          'lang': 'fr',
          'slug': 'lecon-francaise-dans-bundle-de',
          'level': 'A1',
          'title': {'fr': 'Leçon française'},
          'exercises': <Map<String, dynamic>>[],
        },
      ];
      final result = BundleValidator.validateBundle(
        bundle: mixed,
        language: deLang,
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.any((e) => e.message.contains('Mélange de langues')),
        isTrue,
      );
    });

    test("une conjugaison d'une autre langue dans le bundle est refusée", () {
      final enLang = _langFromSpec(
        seedLanguagesV13.firstWhere((s) => s.code == 'en'),
        4,
      );
      final mixed = _bundleFor('en');
      mixed['conjugations'] = [
        ...(mixed['conjugations'] as List),
        {'lang': 'fr', 'lemma': 'prendre', 'forms': <Map<String, dynamic>>[]},
      ];
      final result = BundleValidator.validateBundle(
        bundle: mixed,
        language: enLang,
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.any((e) => e.message.contains('Mélange de langues')),
        isTrue,
      );
    });

    test('une langue sans paradigmes verbaux refuse les conjugaisons', () {
      final jaLang = _jaLang();
      expect(jaLang.grammarProfile.hasVerbParadigms, isFalse);
      expect(jaLang.grammarProfile.hasDeclensions, isFalse);

      final bundle = {
        'schema_version': '1.3',
        'lang': 'ja',
        'conjugations': [
          {'lang': 'ja', 'lemma': 'taberu', 'forms': <Map<String, dynamic>>[]},
        ],
        'declensions': <Map<String, dynamic>>[],
        'lessons': <Map<String, dynamic>>[],
      };
      final result = BundleValidator.validateBundle(
        bundle: bundle,
        language: jaLang,
      );
      expect(result.isValid, isFalse);
      expect(
        result.errors.any((e) => e.message.contains('conjugaisons refusées')),
        isTrue,
      );
    });

    test(
      'une langue non latine : transcription/qcm acceptés, cloze refusé',
      () {
        final jaLang = _jaLang();

        final recommended = ExerciseTypePolicy.recommendedTypes(jaLang);
        expect(recommended.first, LessonExerciseType.transcription);

        Map<String, dynamic> lessonWith(String exType) => {
          'schema_version': '1.3',
          'lang': 'ja',
          'conjugations': <Map<String, dynamic>>[],
          'declensions': <Map<String, dynamic>>[],
          'lessons': [
            {
              'lang': 'ja',
              'slug': 'hiragana-basics',
              'level': 'A1',
              'title': {'fr': 'Les bases du hiragana'},
              'exercises': [
                {
                  'id': 'ex_1',
                  'type': exType,
                  'answer': 'ne',
                  'explanation': {'fr': 'Transcription.'},
                },
              ],
            },
          ],
        };

        final ok = BundleValidator.validateBundle(
          bundle: lessonWith('transcription'),
          language: jaLang,
        );
        expect(ok.errors, isEmpty, reason: ok.errors.join(' | '));

        final ko = BundleValidator.validateBundle(
          bundle: lessonWith('cloze'),
          language: jaLang,
        );
        expect(ko.isValid, isFalse);
        expect(ko.errors.any((e) => e.message.contains('non adapté')), isTrue);
      },
    );

    test('les langues seedées exposent toutes une morphologie verbale', () {
      for (final spec in seedLanguagesV13) {
        final profile = GrammarProfile.fromJson(spec.grammarProfile);
        expect(
          profile.hasVerbParadigms,
          isTrue,
          reason: "${spec.code} devrait afficher l'onglet Conjugaisons.",
        );
      }
    });
  });
}
