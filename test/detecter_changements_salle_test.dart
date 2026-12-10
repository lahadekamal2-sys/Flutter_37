import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/regles/regles_planning.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Signale uniquement les changements de salle d’une séance existante',
    () {
      const ancienne = Seance(
        id: 12,
        type: 'CM',
        matiere: 'Math',
        enseignant: 'Prof',
        horaire: '08:00 - 10:00',
        salle: 'A',
      );
      const nouvelle = Seance(
        id: 12,
        type: 'CM',
        matiere: 'Math',
        enseignant: 'Prof',
        horaire: '08:00 - 10:00',
        salle: 'B',
      );
      const inchangee = Seance(
        id: 13,
        type: 'TD',
        matiere: 'Physique',
        enseignant: 'Prof',
        horaire: '10:00 - 12:00',
        salle: 'C',
      );

      final changements = detecterChangementsSalle(
        {
          0: [ancienne, inchangee],
        },
        {
          0: [nouvelle, inchangee],
          1: [
            const Seance(
              id: 14,
              type: 'TP',
              matiere: 'Chimie',
              enseignant: 'Prof',
              horaire: '14:00 - 16:00',
              salle: 'D',
            ),
          ],
        },
      );

      expect(changements, hasLength(1));
      expect(changements.single.ancienne.salle, 'A');
      expect(changements.single.nouvelle.salle, 'B');
      expect(changements.single.ancienJour, 0);
      expect(changements.single.nouveauJour, 0);
    },
  );
}
