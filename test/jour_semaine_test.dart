import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/jour_semaine.dart';

void main() {
  group('JourSemaine', () {
    test('reconnait les six jours de la semaine', () {
      expect(JourSemaine.depuisIndex(0), JourSemaine.lundi);
      expect(JourSemaine.depuisIndex(1), JourSemaine.mardi);
      expect(JourSemaine.depuisIndex(2), JourSemaine.mercredi);
      expect(JourSemaine.depuisIndex(3), JourSemaine.jeudi);
      expect(JourSemaine.depuisIndex(4), JourSemaine.vendredi);
      expect(JourSemaine.depuisIndex(5), JourSemaine.samedi);
    });

    test('retourne null pour un index invalide', () {
      expect(JourSemaine.depuisIndex(6), isNull);
      expect(JourSemaine.depuisIndex(-1), isNull);
    });

    test('Seance expose son jour sous forme enum', () {
      const seance = Seance(
        jour: 0,
        type: 'CM',
        matiere: 'Mathématiques',
        enseignant: 'Professeur',
        horaire: '08:00 - 10:00',
        salle: 'A1',
      );

      expect(seance.jourSemaine, JourSemaine.lundi);
    });

    test('Seance accepte un jour absent', () {
      const seance = Seance(
        type: 'CM',
        matiere: 'Mathématiques',
        enseignant: 'Professeur',
        horaire: '08:00 - 10:00',
        salle: 'A1',
      );

      expect(seance.jourSemaine, isNull);
    });
  });
}