import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/src/features/vocabulary/data/linguistic_bridges.dart';

void main() {
  group('Registre des ponts linguistiques (Issue 73)', () {
    test('expose le pont FR→EN historique comme cas particulier', () {
      final frEn = linguisticBridgesFor(
        interfaceLanguage: 'fr',
        learningLanguage: 'en',
      );

      expect(frEn, isNotEmpty);
      expect(frEn['deadline'], contains('ligne de mort'));
    });

    test('renvoie un registre vide pour une paire sans contenu', () {
      expect(
        linguisticBridgesFor(interfaceLanguage: 'en', learningLanguage: 'de'),
        isEmpty,
      );
      expect(
        linguisticBridgesFor(interfaceLanguage: 'fr', learningLanguage: 'ro'),
        isEmpty,
      );
    });

    test('est insensible à la casse et aux espaces des codes langue', () {
      final bridges = linguisticBridgesFor(
        interfaceLanguage: ' FR ',
        learningLanguage: 'EN',
      );

      expect(bridges['brainstorm'], isNotNull);
    });

    test('linguisticBridgeFor retrouve un terme de la paire active', () {
      final bridge = linguisticBridgeFor(
        '  Deadline ',
        interfaceLanguage: 'fr',
        learningLanguage: 'en',
      );

      expect(bridge, contains('ligne de mort'));
      expect(
        linguisticBridgeFor(
          'motinconnu',
          interfaceLanguage: 'fr',
          learningLanguage: 'en',
        ),
        isNull,
      );
    });
  });
}
