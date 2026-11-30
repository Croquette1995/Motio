import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/core/database/app_database.dart';
import 'package:lexiflow/src/features/referentiel/data/drift_referentiel_repository.dart';

void main() {
  late AppDatabase db;
  late DriftReferentielRepository repo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.seedInitialData();
    repo = DriftReferentielRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'les leçons seedées n\'apparaissent jamais sous une autre langue',
    () async {
      final langs = await repo.getLanguages();
      expect(langs.map((l) => l.code), containsAll(['fr', 'ro', 'de', 'en']));

      final slugsByLang = <String, Set<String>>{};
      for (final lang in langs) {
        final lessons = await repo.getLessons(lang.id, publishedOnly: false);
        for (final lesson in lessons) {
          expect(
            lesson.langCode,
            lang.code,
            reason:
                'Fuite : leçon ${lesson.slug} (${lesson.langCode}) lue sous ${lang.code}.',
          );
        }
        slugsByLang[lang.code] = lessons.map((l) => l.slug).toSet();
      }

      for (final entry in slugsByLang.entries) {
        for (final other in slugsByLang.keys.where((c) => c != entry.key)) {
          for (final slug in entry.value) {
            final found = await repo.findLessonBySlug(
              langs.firstWhere((l) => l.code == other).id,
              slug,
            );
            expect(
              found,
              isNull,
              reason: 'Leçon ${entry.key}:$slug exposée sous $other.',
            );
          }
        }
      }
    },
  );

  test(
    'les conjugaisons et déclinaisons seedées restent mono-langue',
    () async {
      final langs = await repo.getLanguages();

      final de = langs.firstWhere((l) => l.code == 'de');
      final deVerbs = await repo.getConjugations(de.id, publishedOnly: false);
      expect(deVerbs.map((v) => v.lemma), contains('spielen'));
      for (final v in deVerbs) {
        expect(v.langCode, 'de');
      }

      final fr = langs.firstWhere((l) => l.code == 'fr');
      final frVerbs = await repo.getConjugations(fr.id, publishedOnly: false);
      expect(frVerbs.map((v) => v.lemma), contains('prendre'));
      expect(frVerbs.map((v) => v.lemma), isNot(contains('spielen')));

      for (final lang in langs) {
        for (final d in await repo.getDeclensions(
          lang.id,
          publishedOnly: false,
        )) {
          expect(d.langCode, lang.code);
        }
      }
    },
  );

  test(
    'les leçons d\'une langue sans leçons publiées n\'héritent de rien',
    () async {
      final jaId = await db
          .into(db.languagesTable)
          .insert(
            LanguagesTableCompanion.insert(
              code: 'ja',
              nameL10nJson: '{"fr":"Japonais"}',
              grammarProfileJson:
                  '{"has_verb_groups":false,"has_declensions":false,"paradigms":[]}',
            ),
          );

      final lessons = await repo.getLessons(jaId, publishedOnly: false);
      expect(lessons, isEmpty);

      final ja = (await repo.getLanguageByCode('ja'))!;
      expect(ja.grammarProfile.hasVerbParadigms, isFalse);
      expect(ja.grammarProfile.hasDeclensions, isFalse);
    },
  );
}
