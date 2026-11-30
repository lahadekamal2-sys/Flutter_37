import '../models/seance.dart';

class DonneesExemplePlanning {
  static const filiere = 'IA — Intelligence artificielle';
  static const anneeUniversitaire = '2026/2027';
  static const semestre = 'S5';
  static const groupes = ['G1', 'G2', 'G3', 'G4'];
  static const creneaux = ['08:00 - 12:00', '14:00 - 16:00', '16:00 - 18:00'];

  static const filieresEtGroupes = <String, Map<String, List<String>>>{
    filiere: {
      'S5': ['G1', 'G2', 'G3', 'G4'],
      'S6': ['G1', 'G2'],
    },
    'GI — Génie informatique': {
      'S3': ['G1', 'G2', 'G3'],
      'S5': ['G1', 'G2'],
    },
    'RT — Réseaux et télécommunications': {
      'S3': ['G1', 'G2'],
      'S5': ['G1', 'G2', 'G3'],
    },
  };

  static const _matieresParFiliereEtSemestre =
      <String, Map<String, List<String>>>{
        filiere: {
          'S6': [
            'Apprentissage automatique',
            'Traitement du langage naturel',
            'Vision par ordinateur',
          ],
        },
        'GI — Génie informatique': {
          'S3': [
            'Algorithmique avancée',
            'Bases de données',
            'Applications Web',
          ],
          'S5': [
            'Architecture logicielle',
            'Sécurité applicative',
            'Cloud computing',
          ],
        },
        'RT — Réseaux et télécommunications': {
          'S3': [
            'Réseaux locaux',
            'Transmission numérique',
            'Administration systèmes',
          ],
          'S5': ['Réseaux sans fil', 'Cybersécurité', 'Télécommunications'],
        },
      };

  static const Map<String, Map<int, List<Seance>>> seancesParGroupe = {
    'G1': {
      0: [
        Seance(
          type: 'CM',
          horaire: '14:00 - 16:00',
          matiere: 'Programmation orientée objet',
          enseignant: 'Pr. Amrani',
          salle: 'Amphi A',
        ),
      ],
      1: [
        Seance(
          type: 'TD',
          horaire: '14:00 - 16:00',
          matiere: 'Bases de données',
          enseignant: 'Pr. Bennis',
          salle: 'Salle 12',
        ),
      ],
      2: [
        Seance(
          type: 'TP',
          horaire: '16:00 - 18:00',
          matiere: 'Développement Web',
          enseignant: 'Pr. Alaoui',
          salle: 'Salle Info 2',
        ),
      ],
      4: [
        Seance(
          type: 'TP',
          horaire: '08:00 - 12:00',
          matiere: 'Développement Mobile',
          enseignant: 'Pr. Serraj',
          salle: 'Salle non précisée',
        ),
      ],
    },
    'G2': {
      0: [
        Seance(
          type: 'CM',
          horaire: '08:00 - 12:00',
          matiere: 'Réseaux informatiques',
          enseignant: 'Pr. Idrissi',
          salle: 'Amphi B',
        ),
      ],
      1: [
        Seance(
          type: 'TD',
          horaire: '14:00 - 16:00',
          matiere: 'Programmation orientée objet',
          enseignant: 'Pr. Amrani',
          salle: 'Salle 8',
        ),
      ],
      3: [
        Seance(
          type: 'TP',
          horaire: '14:00 - 16:00',
          matiere: 'Développement Web',
          enseignant: 'Pr. Alaoui',
          salle: 'Salle Info 3',
        ),
      ],
      4: [
        Seance(
          type: 'TP',
          horaire: '16:00 - 18:00',
          matiere: 'Développement Mobile',
          enseignant: 'Pr. Serrhini',
          salle: 'Salle non précisée',
        ),
      ],
    },
    'G3': {
      0: [
        Seance(
          type: 'CM',
          horaire: '14:00 - 16:00',
          matiere: 'Bases de données',
          enseignant: 'Pr. Bennis',
          salle: 'Amphi A',
        ),
      ],
      1: [
        Seance(
          type: 'TD',
          horaire: '08:00 - 12:00',
          matiere: 'Réseaux informatiques',
          enseignant: 'Pr. Idrissi',
          salle: 'Salle 6',
        ),
      ],
      2: [
        Seance(
          type: 'TP',
          horaire: '16:00 - 18:00',
          matiere: 'Développement Web',
          enseignant: 'Pr. Alaoui',
          salle: 'Salle Info 1',
        ),
      ],
      4: [
        Seance(
          type: 'TP',
          horaire: '14:00 - 16:00',
          matiere: 'Développement Mobile',
          enseignant: 'Pr. Serraj',
          salle: 'Salle non précisée',
        ),
      ],
    },
    'G4': {
      0: [
        Seance(
          type: 'CM',
          horaire: '08:00 - 12:00',
          matiere: 'Programmation orientée objet',
          enseignant: 'Pr. Amrani',
          salle: 'Amphi B',
        ),
      ],
      1: [
        Seance(
          type: 'TD',
          horaire: '14:00 - 16:00',
          matiere: 'Bases de données',
          enseignant: 'Pr. Bennis',
          salle: 'Salle 10',
        ),
      ],
      3: [
        Seance(
          type: 'TP',
          horaire: '08:00 - 12:00',
          matiere: 'Développement Web',
          enseignant: 'Pr. Alaoui',
          salle: 'Salle Info 4',
        ),
      ],
      2: [
        Seance(
          type: 'TP',
          horaire: '16:00 - 18:00',
          matiere: 'Développement Mobile',
          enseignant: 'Pr. Serrhini',
          salle: 'Salle non précisée',
        ),
      ],
    },
  };

  static Map<int, List<Seance>> seancesPour({
    required String filiere,
    required String semestre,
    required String groupe,
  }) {
    if (filiere == DonneesExemplePlanning.filiere &&
        semestre == DonneesExemplePlanning.semestre) {
      return seancesParGroupe[groupe] ?? const <int, List<Seance>>{};
    }

    final matieres = _matieresParFiliereEtSemestre[filiere]?[semestre];
    if (matieres == null) return const <int, List<Seance>>{};

    final numeroGroupe = int.tryParse(groupe.replaceAll('G', '')) ?? 1;
    return {
      0: [
        Seance(
          type: 'CM',
          horaire: '08:00 - 10:00',
          matiere: matieres[0],
          enseignant: 'Enseignant',
          salle: 'Amphi ${numeroGroupe == 1 ? 'A' : 'B'}',
        ),
      ],
      1: [
        Seance(
          type: 'TD',
          horaire: '10:00 - 12:00',
          matiere: matieres[1],
          enseignant: 'Enseignant',
          salle: 'Salle ${numeroGroupe + 5}',
        ),
      ],
      3: [
        Seance(
          type: 'TP',
          horaire: '14:00 - 16:00',
          matiere: matieres[2],
          enseignant: 'Enseignant',
          salle: 'Salle Info $numeroGroupe',
        ),
      ],
    };
  }

  static const List<Map<String, String>> notifications = [
    {
      'titre': 'Rappel de séance',
      'detail': 'TP Développement Mobile avec Pr. Serraj vendredi de 08:00 à 12:00. Salle non précisée.',
    },
  ];
}
