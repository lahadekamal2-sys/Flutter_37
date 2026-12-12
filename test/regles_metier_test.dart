import 'dart:io';

import 'package:emploi_du_temps/data/jeu_de_depart.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/type_seance.dart';
import 'package:emploi_du_temps/domain/regles/regles_planning.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:flutter_test/flutter_test.dart';

Seance _seance({
  String type = 'TD',
  String matiere = 'Algèbre',
  String enseignant = 'Pr. Tazi',
  String horaire = '08:15 - 09:45',
  String salle = 'Bloc C · Salle C1',
  String? ancienneSalle,
  bool annulee = false,
}) => Seance(
  type: type,
  matiere: matiere,
  enseignant: enseignant,
  horaire: horaire,
  salle: salle,
  ancienneSalle: ancienneSalle,
  annulee: annulee,
);

void main() {
  group('TypeSeance', () {
    test('reconnaît les codes CM, TD, TP et le mot « Cours »', () {
      expect(TypeSeance.depuis('CM'), TypeSeance.cours);
      expect(TypeSeance.depuis('Cours'), TypeSeance.cours);
      expect(TypeSeance.depuis(' cours '), TypeSeance.cours);
      expect(TypeSeance.depuis('td'), TypeSeance.td);
      expect(TypeSeance.depuis('TP'), TypeSeance.tp);
    });

    test('un type inconnu donne null, jamais une erreur', () {
      expect(TypeSeance.depuis('Conférence'), isNull);
      expect(TypeSeance.depuis(''), isNull);
      expect(_seance(type: 'Atelier').typeSeance, isNull);
    });

    test('chaque type a son code de stockage', () {
      expect(TypeSeance.cours.code, 'CM');
      expect(TypeSeance.td.code, 'TD');
      expect(TypeSeance.tp.code, 'TP');
      expect(_seance(type: 'TP').typeSeance, TypeSeance.tp);
    });
  });

  group('collisions', () {
    test('une séance annulée libère la salle et l’enseignant', () {
      final plannings = <String, PlanningParJour>{
        'IA|S5|G1': {
          0: [_seance(annulee: true)],
        },
        'IA|S5|G2': {
          0: [_seance(matiere: 'Analyse')],
        },
      };
      expect(detecterCollisions(plannings), isEmpty);
    });

    test('la même salle utilisée par deux groupes en même temps collisionne', () {
      final plannings = <String, PlanningParJour>{
        'IA|S5|G1': {
          0: [_seance()],
        },
        'GI|S5|G1': {
          0: [_seance(matiere: 'Réseaux', enseignant: 'Pr. Idrissi')],
        },
      };
      final motifs = detecterCollisions(plannings).map((c) => c.motif).toList();
      expect(motifs, ['salle']);
    });

    test('des créneaux voisins qui ne se chevauchent pas sont acceptés', () {
      final plannings = <String, PlanningParJour>{
        'IA|S5|G1': {
          0: [_seance(horaire: '08:15 - 09:45')],
        },
        'GI|S5|G1': {
          0: [_seance(matiere: 'Réseaux', horaire: '09:45 - 11:15')],
        },
      };
      expect(detecterCollisions(plannings), isEmpty);
    });

    test('le jeu de départ embarqué ne contient aucune collision', () async {
      final jeu = JeuDeDepart.depuisJson(
        await File(cheminJeuDeDepart).readAsString(),
      );
      expect(detecterCollisions(jeu.plannings), isEmpty);
    });
  });

  group('modifications du planning', () {
    test('détecte un changement de salle, puis son annulation', () {
      final avant = {
        0: [_seance()],
      };
      final salleChangee = {
        0: [_seance(salle: 'Bloc C · Salle C3', ancienneSalle: 'Bloc C · Salle C1')],
      };
      final modifications = detecterModifications(avant, salleChangee);
      expect(modifications.single, isA<SalleChangee>());

      final annulee = {
        0: [_seance(annulee: true)],
      };
      expect(
        detecterModifications(avant, annulee).single,
        isA<AnnulationSeance>(),
      );
      expect(
        detecterModifications(annulee, avant).single,
        isA<RetablissementSeance>(),
      );
      expect(detecterModifications(avant, avant), isEmpty);
    });

    test('revenir à la salle d’origine efface l’alerte de changement', () {
      final deplacee = _seance(
        salle: 'Bloc C · Salle C3',
        ancienneSalle: 'Bloc C · Salle C1',
      );
      expect(
        ancienneSalleApresModification(deplacee, 'Bloc C · Salle C1'),
        isNull,
      );
      expect(
        ancienneSalleApresModification(deplacee, 'Bloc D · Salle D2'),
        'Bloc C · Salle C1',
      );
      expect(salleModifiee(deplacee), isTrue);
      expect(salleModifiee(_seance()), isFalse);
    });
  });

  group('horaires', () {
    test('lit un horaire valide et refuse les autres', () {
      expect(lireHoraire('08:15 - 09:45'), (debut: 495, fin: 585));
      expect(lireHoraire('09:45 - 08:15'), isNull);
      expect(lireHoraire('25:00 - 26:00'), isNull);
      expect(lireHoraire('matin'), isNull);
    });

    test('le statut d’une séance suit l’heure courante', () {
      const horaire = '08:15 - 09:45';
      expect(statutHoraire(horaire, DateTime(2026, 12, 14, 8, 14)),
          StatutSeance.aVenir);
      expect(statutHoraire(horaire, DateTime(2026, 12, 14, 8, 15)),
          StatutSeance.enCours);
      expect(statutHoraire(horaire, DateTime(2026, 12, 14, 9, 44)),
          StatutSeance.enCours);
      expect(statutHoraire(horaire, DateTime(2026, 12, 14, 9, 45)),
          StatutSeance.passee);
    });

    test('les créneaux du jeu de départ n’ont aucun chevauchement dans un groupe',
        () async {
      final jeu = JeuDeDepart.depuisJson(
        await File(cheminJeuDeDepart).readAsString(),
      );
      for (final planning in jeu.plannings.values) {
        for (final journee in planning.values) {
          for (var i = 0; i < journee.length; i++) {
            for (var j = i + 1; j < journee.length; j++) {
              expect(
                seanceEnConflit([journee[i]], journee[j].horaire),
                isNull,
              );
            }
          }
        }
      }
    });
  });
}
