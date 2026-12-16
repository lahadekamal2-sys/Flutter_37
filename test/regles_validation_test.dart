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
  });
}