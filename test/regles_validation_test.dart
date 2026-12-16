import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps/domain/regles/regles_validation.dart';

void main() {
  group('ReglesValidation', () {
    test('accepte un horaire valide', () {
      expect(horaireValide('08:00 - 09:45'), isTrue);
      expect(horaireValide('14:15 - 15:45'), isTrue);
    });

    test('refuse un horaire dont la fin est avant le debut', () {
      expect(horaireValide('10:00 - 08:00'), isFalse);
    });

    test('refuse un horaire dont la fin est egale au debut', () {
      expect(horaireValide('08:00 - 08:00'), isFalse);
    });

    test('refuse un horaire non reconnu', () {
      expect(horaireValide('horaire invalide'), isFalse);
    });

    test('verifie que la fin est apres le debut', () {
      expect(heureFinApresDebut('08:00 - 09:45'), isTrue);
      expect(heureFinApresDebut('10:00 - 08:00'), isFalse);
    });

    test('accepte un champ obligatoire non vide', () {
      expect(champObligatoireValide('Mathematiques'), isTrue);
    });

    test('refuse un champ obligatoire vide', () {
      expect(champObligatoireValide(''), isFalse);
    });

    test('refuse un champ contenant uniquement des espaces', () {
      expect(champObligatoireValide('   '), isFalse);
    });

    test('refuse une valeur null', () {
      expect(champObligatoireValide(null), isFalse);
    });
  });
}
