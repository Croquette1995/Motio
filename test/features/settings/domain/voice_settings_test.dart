import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/features/settings/domain/voice_settings.dart';

void main() {
  group('LearningLanguage.forCode (Issue 73 : TTS suit la langue apprise)', () {
    test('reconnaît les langues apprenables des wordlists Zipf', () {
      expect(LearningLanguage.forCode('en').defaultLocale, 'en-US');
      expect(LearningLanguage.forCode('fr').defaultLocale, 'fr-FR');
      expect(LearningLanguage.forCode('de').defaultLocale, 'de-DE');
      expect(LearningLanguage.forCode('ES').defaultLocale, 'es-ES');
      expect(LearningLanguage.forCode('it').defaultLocale, 'it-IT');
      expect(LearningLanguage.forCode('pt').defaultLocale, 'pt-PT');
      expect(LearningLanguage.forCode('nl').defaultLocale, 'nl-NL');
      expect(LearningLanguage.forCode('sv').defaultLocale, 'sv-SE');
      expect(LearningLanguage.forCode('ro').defaultLocale, 'ro-RO');
      expect(LearningLanguage.forCode('pl').defaultLocale, 'pl-PL');
    });

    test('normalise les codes régionaux et retombe sur l\u2019anglais sinon', () {
      expect(LearningLanguage.forCode('fr-CA').code, 'fr');
      expect(LearningLanguage.forCode('xx'), same(LearningLanguage.english));
    });

    test('VoiceSettings.language suit le code de langue apprise', () {
      const settings = VoiceSettings(languageCode: 'de');

      expect(settings.language.code, 'de');
      expect(settings.language.defaultLocale, 'de-DE');
    });
  });
}
