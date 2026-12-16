import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/type_seance.dart';

void main() {
  group('TypeSeance', () {
    test('reconnait les quatre types de séances', () {
      expect(TypeSeance.depuisCode('CM'), TypeSeance.cm);
      expect(TypeSeance.depuisCode('Cours'), TypeSeance.cours);
      expect(TypeSeance.depuisCode('TD'), TypeSeance.td);
      expect(TypeSeance.depuisCode('TP'), TypeSeance.tp);
    });

    test('retourne null pour un type inconnu', () {
      expect(TypeSeance.depuisCode('Inconnu'), isNull);
    });

    test('Seance expose son type sous forme enum', () {
      const seance = Seance(
        type: 'CM',
        matiere: 'Mathématiques',
        enseignant: 'Professeur',
        horaire: '08:00 - 10:00',
        salle: 'A1',
      );

      expect(seance.typeSeance, TypeSeance.cm);
    });
  });
}