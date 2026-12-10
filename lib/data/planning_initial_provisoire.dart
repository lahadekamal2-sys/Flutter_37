import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import 'catalogue_stockage.dart';
import 'stockage_planning.dart';

typedef _CoursProvisoire = ({
  int jour,
  String type,
  String matiere,
  String horaire,
});

typedef _ProgrammeProvisoire = ({
  String filiere,
  String semestre,
  List<String> groupes,
  List<_CoursProvisoire> cours,
});

const _programmes = <_ProgrammeProvisoire>[
  (
    filiere: 'IA — Intelligence artificielle',
    semestre: 'S5',
    groupes: ['G1', 'G2', 'G3', 'G4'],
    cours: [
      (
        jour: 0,
        type: 'CM',
        matiere: 'Apprentissage automatique',
        horaire: '08:30 - 10:00',
      ),
      (
        jour: 0,
        type: 'TD',
        matiere: 'Bases de données avancées',
        horaire: '10:15 - 11:45',
      ),
      (
        jour: 1,
        type: 'CM',
        matiere: 'Réseaux et protocoles',
        horaire: '08:30 - 10:00',
      ),
      (
        jour: 1,
        type: 'TP',
        matiere: 'Programmation Python',
        horaire: '14:00 - 16:00',
      ),
      (
        jour: 2,
        type: 'CM',
        matiere: 'Génie logiciel',
        horaire: '10:15 - 11:45',
      ),
      (
        jour: 2,
        type: 'TD',
        matiere: 'Probabilités et statistiques',
        horaire: '14:00 - 15:30',
      ),
      (
        jour: 3,
        type: 'TP',
        matiere: 'Développement mobile',
        horaire: '08:30 - 10:30',
      ),
      (
        jour: 3,
        type: 'CM',
        matiere: 'Systèmes d’exploitation',
        horaire: '14:00 - 15:30',
      ),
      (
        jour: 4,
        type: 'CM',
        matiere: 'Communication et anglais',
        horaire: '10:15 - 11:45',
      ),
    ],
  ),
  (
    filiere: 'GI — Génie informatique',
    semestre: 'S3',
    groupes: ['G1', 'G2', 'G3'],
    cours: [
      (
        jour: 0,
        type: 'CM',
        matiere: 'Algorithmique avancée',
        horaire: '08:30 - 10:00',
      ),
      (
        jour: 0,
        type: 'TD',
        matiere: 'Structures de données',
        horaire: '10:15 - 11:45',
      ),
      (
        jour: 1,
        type: 'CM',
        matiere: 'Bases de données',
        horaire: '08:30 - 10:00',
      ),
      (
        jour: 1,
        type: 'TP',
        matiere: 'Programmation en langage C',
        horaire: '14:00 - 16:00',
      ),
      (
        jour: 2,
        type: 'CM',
        matiere: 'Architecture des ordinateurs',
        horaire: '10:15 - 11:45',
      ),
      (
        jour: 2,
        type: 'TD',
        matiere: 'Mathématiques discrètes',
        horaire: '14:00 - 15:30',
      ),
      (
        jour: 3,
        type: 'TP',
        matiere: 'Développement Web',
        horaire: '08:30 - 10:30',
      ),
      (
        jour: 3,
        type: 'CM',
        matiere: 'Systèmes d’exploitation',
        horaire: '14:00 - 15:30',
      ),
      (
        jour: 4,
        type: 'CM',
        matiere: 'Langue et communication',
        horaire: '10:15 - 11:45',
      ),
    ],
  ),
  (
    filiere: 'BG-Géologie',
    semestre: 'S3',
    groupes: ['G1', 'G2'],
    cours: [
      (
        jour: 0,
        type: 'CM',
        matiere: 'Pétrographie sédimentaire',
        horaire: '08:30 - 10:00',
      ),
      (
        jour: 0,
        type: 'TD',
        matiere: 'Cartographie géologique',
        horaire: '10:15 - 11:45',
      ),
      (
        jour: 1,
        type: 'CM',
        matiere: 'Tectonique globale',
        horaire: '08:30 - 10:00',
      ),
      (
        jour: 1,
        type: 'TP',
        matiere: 'Travaux pratiques de géologie',
        horaire: '14:00 - 16:00',
      ),
      (jour: 2, type: 'CM', matiere: 'Hydrogéologie', horaire: '10:15 - 11:45'),
      (
        jour: 2,
        type: 'TD',
        matiere: 'Pétrologie métamorphique',
        horaire: '14:00 - 15:30',
      ),
      (
        jour: 3,
        type: 'CM',
        matiere: 'Géophysique générale',
        horaire: '08:30 - 10:00',
      ),
      (
        jour: 3,
        type: 'TP',
        matiere: 'Analyse de cartes géologiques',
        horaire: '14:00 - 16:00',
      ),
      (
        jour: 4,
        type: 'CM',
        matiere: 'Langue et communication',
        horaire: '10:15 - 11:45',
      ),
    ],
  ),
  (
    filiere: 'PC — Chimie',
    semestre: 'S3',
    groupes: ['G1', 'G2'],
    cours: [
      (
        jour: 0,
        type: 'CM',
        matiere: 'Chimie organique générale',
        horaire: '08:30 - 10:00',
      ),
      (
        jour: 0,
        type: 'TD',
        matiere: 'Chimie descriptive',
        horaire: '10:15 - 11:45',
      ),
      (
        jour: 1,
        type: 'CM',
        matiere: 'Chimie des électrolytes',
        horaire: '08:30 - 10:00',
      ),
      (
        jour: 1,
        type: 'TP',
        matiere: 'Travaux pratiques de chimie',
        horaire: '14:00 - 16:00',
      ),
      (
        jour: 2,
        type: 'CM',
        matiere: 'Mathématiques pour la chimie',
        horaire: '10:15 - 11:45',
      ),
      (
        jour: 2,
        type: 'TD',
        matiere: 'Thermodynamique',
        horaire: '14:00 - 15:30',
      ),
      (
        jour: 3,
        type: 'CM',
        matiere: 'Électromagnétisme',
        horaire: '08:30 - 10:00',
      ),
      (
        jour: 3,
        type: 'TP',
        matiere: 'Analyse expérimentale',
        horaire: '14:00 - 16:00',
      ),
      (
        jour: 4,
        type: 'CM',
        matiere: 'Langue et communication',
        horaire: '10:15 - 11:45',
      ),
    ],
  ),
];

Future<void> initialiserPlanningProvisoireSiVide({
  required CatalogueStockage catalogue,
  required StockagePlanning planning,
}) async {
  if ((await catalogue.lireCatalogue()).isNotEmpty) return;

  final filieres = <String, Map<String, List<String>>>{};
  for (final programme in _programmes) {
    filieres.putIfAbsent(programme.filiere, () => {})[programme.semestre] =
        programme.groupes;
    for (final groupe in programme.groupes) {
      final selection = Selection(
        filiere: programme.filiere,
        semestre: programme.semestre,
        groupe: groupe,
      );
      final seances = <int, List<Seance>>{};
      for (final cours in programme.cours) {
        seances
            .putIfAbsent(cours.jour, () => [])
            .add(
              Seance(
                filiere: programme.filiere,
                semestre: programme.semestre,
                groupe: groupe,
                jour: cours.jour,
                type: cours.type,
                matiere: cours.matiere,
                enseignant: 'À confirmer',
                horaire: cours.horaire,
                salle: 'À confirmer',
              ),
            );
      }
      await planning.ecrire(selection, seances);
    }
  }
  await catalogue.ecrireCatalogue(filieres);
}
