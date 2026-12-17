import 'dart:io';

import 'package:emploi_du_temps/data/jeu_de_depart.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/type_seance.dart';
import 'package:emploi_du_temps/domain/regles/regles_export.dart';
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
      expect(TypeSeance.depuis('CM'), TypeSeance.cm);
      expect(TypeSeance.depuis('CM')!.estCours, isTrue);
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
      expect(TypeSeance.cm.code, 'CM');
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
  group('Prochaine séance et jour par défaut', () {
    // Mardi 17h45 seulement : comme le planning GI S5 G1 de démonstration.
    final planning = <int, List<Seance>>{
      1: [_seance(horaire: '17:45 - 19:15', type: 'Cours')],
      2: [
        _seance(horaire: '10:00 - 11:30', matiere: 'B'),
        _seance(horaire: '08:15 - 09:45', matiere: 'A'),
      ],
    };

    test('le dimanche n\'est pas un jour de planning', () {
      expect(indiceJourPlanning(DateTime(2026, 12, 13)), isNull); // dimanche
      expect(indiceJourPlanning(DateTime(2026, 12, 14)), 0); // lundi
      expect(indiceJourPlanning(DateTime(2026, 12, 19)), 5); // samedi
    });

    test('dimanche 15h16 : la séance de mardi est dans 50 h 29, pas 26 h', () {
      final resultat = prochaineSeance(planning, DateTime(2026, 12, 13, 15, 16));
      expect(resultat, isNotNull);
      expect(resultat!.jour, 1);
      expect(resultat.enCours, isFalse);
      expect(resultat.minutesAvant, 2 * 24 * 60 + (17 * 60 + 45) - (15 * 60 + 16));
    });

    test('une séance en cours est signalée avec 0 minute', () {
      final resultat = prochaineSeance(planning, DateTime(2026, 12, 15, 18, 0));
      expect(resultat!.enCours, isTrue);
      expect(resultat.minutesAvant, 0);
    });

    test('après la dernière séance, on passe au jour suivant', () {
      final resultat = prochaineSeance(planning, DateTime(2026, 12, 15, 20, 0));
      expect(resultat!.jour, 2);
      expect(resultat.seance.matiere, 'A'); // tri par heure de début
    });

    test('les séances annulées sont ignorées et le filtre est respecté', () {
      final avecAnnulee = <int, List<Seance>>{
        0: [_seance(horaire: '08:15 - 09:45', annulee: true)],
        3: [_seance(type: 'TP', horaire: '10:00 - 11:30')],
      };
      expect(
        prochaineSeance(avecAnnulee, DateTime(2026, 12, 14, 7, 0))!.jour,
        3,
      );
      expect(
        prochaineSeance(
          avecAnnulee,
          DateTime(2026, 12, 14, 7, 0),
          filtre: (seance) => seance.type == 'Cours',
        ),
        isNull,
      );
    });

    test('jour par défaut : aujourd\'hui, ou le premier jour avec cours', () {
      expect(jourParDefaut(planning, DateTime(2026, 12, 16)), 2); // mercredi
      expect(jourParDefaut(planning, DateTime(2026, 12, 13)), 1); // dimanche
      expect(jourParDefaut(const {}, DateTime(2026, 12, 13)), 0);
    });

    test('comparerHoraires trie sur l\'heure, pas sur le texte', () {
      final horaires = ['10:00 - 11:30', '9:00 - 10:00', '08:15 - 09:45']
        ..sort(comparerHoraires);
      expect(horaires, ['08:15 - 09:45', '9:00 - 10:00', '10:00 - 11:30']);
    });
  });

  group('Salles libres', () {
    // Lundi 14 décembre 2026 à 09:00.
    final lundi9h = DateTime(2026, 12, 14, 9);
    final planning = <int, List<Seance>>{
      0: [
        _seance(salle: 'Bloc C · Salle C1'),
        _seance(
          horaire: '08:15 - 09:45',
          salle: 'Amphi A',
          annulee: true,
        ),
      ],
    };
    const locaux = ['Bloc C · Salle C1', 'Amphi A', 'Labo Biologie'];

    test('une salle occupée est exclue, une salle annulée reste libre', () {
      expect(
        sallesLibres(
          locaux: locaux,
          plannings: [planning],
          maintenant: lundi9h,
        ),
        ['Amphi A', 'Labo Biologie'],
      );
    });

    test('hors des heures de cours, aucune liste (pas de « tout est libre »)', () {
      expect(
        sallesLibres(
          locaux: locaux,
          plannings: [planning],
          maintenant: DateTime(2026, 12, 14, 12),
        ),
        isEmpty,
      );
      // Dimanche : aucun cours.
      expect(
        sallesLibres(
          locaux: locaux,
          plannings: [planning],
          maintenant: DateTime(2026, 12, 13, 9),
        ),
        isEmpty,
      );
    });

    test('la fin du créneau est exclusive', () {
      expect(
        seancesEnCours([planning], DateTime(2026, 12, 14, 9, 45)),
        isEmpty,
      );
    });
  });

  group('Grille partagée', () {
    test('liste la semaine complète, jour par jour', () {
      final texte = grillePartage(
        planning: {
          0: [_seance(salle: 'Amphi A')],
          2: [_seance(salle: 'Salle D2', annulee: true)],
        },
        titre: 'GI · S3 · G3',
      );
      expect(texte, startsWith('📅 Emploi du temps · GI · S3 · G3'));
      expect(texte, contains('📌 LUNDI'));
      expect(texte, contains('📌 MERCREDI'));
      expect(texte, contains('Amphi A'));
      expect(texte, contains('❌ annulée'));
      expect(texte, isNot(contains('MARDI')));
    });

    test('semaine vide', () {
      expect(
        grillePartage(planning: {}, titre: 'X'),
        'Aucune séance cette semaine.',
      );
    });
  });

  group('Affichage des salles', () {
    test('le tri naturel place D2 avant D12', () {
      final noms = ['D12', 'D3', 'D2', 'D4']..sort(comparerNaturel);
      expect(noms, ['D2', 'D3', 'D4', 'D12']);
    });

    test('les salles sont regroupées par bâtiment', () {
      final groupes = grouperSallesParBloc([
        'Bloc D · Salle D12',
        'Bloc D · Salle D2',
        'Labo Chimie',
        'Amphi B',
        'Amphi A',
        'Salle Info 4',
        'Bloc C · Salle C1',
      ]);
      expect([for (final g in groupes) g.bloc], [
        'Amphithéâtres',
        'Bloc C',
        'Bloc D',
        'Informatique',
        'Laboratoires',
      ]);
      final blocD = groupes.firstWhere((g) => g.bloc == 'Bloc D');
      expect([for (final s in blocD.salles) s.libelle], ['D2', 'D12']);
      expect(blocD.salles.first.nom, 'Bloc D · Salle D2');
    });
  });
}
