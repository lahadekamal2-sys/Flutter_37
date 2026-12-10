import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart' show lireHoraire;
import '../domain/repositories.dart' show PlanningParJour;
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
    cours: [],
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

const _filiereIa = 'IA — Intelligence artificielle';
const _semestreIa = 'S5';
const _versionPlanningIaS5 = 2;
const _ancienneVersionIaS5 = <_CoursProvisoire>[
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
  (jour: 2, type: 'CM', matiere: 'Génie logiciel', horaire: '10:15 - 11:45'),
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
];

Future<void> initialiserPlanningProvisoireSiVide({
  required CatalogueStockage catalogue,
  required StockagePlanning planning,
}) async {
  final catalogueActuel = await catalogue.lireCatalogue();
  if (catalogueActuel.isNotEmpty) {
    await _mettreAJourAncienPlanningIa(
      catalogue: catalogueActuel,
      planning: planning,
    );
    return;
  }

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
  await _ecrirePlanningIaS5(planning);
  await catalogue.ecrireCatalogue(filieres);
}

Future<void> _mettreAJourAncienPlanningIa({
  required Map<String, Map<String, List<String>>> catalogue,
  required StockagePlanning planning,
}) async {
  final groupes = catalogue[_filiereIa]?[_semestreIa];
  if (groupes == null || !['G1', 'G2', 'G3', 'G4'].every(groupes.contains)) {
    return;
  }

  final planningsExistants = <String, PlanningParJour>{};
  var correspondAuSeedHistorique = true;
  for (final groupe in const ['G1', 'G2', 'G3', 'G4']) {
    final selection = Selection(
      filiere: _filiereIa,
      semestre: _semestreIa,
      groupe: groupe,
    );
    final existant = await planning.lire(selection);
    if (existant == null) return;
    planningsExistants[groupe] = existant;
    correspondAuSeedHistorique &= _correspondAuPlanningIaHistorique(existant);
  }

  final planningIa = await _chargerPlanningIaS5();
  final correspondAuBrouillonPrecedent = planningsExistants.entries.every(
    (entree) => _correspondAuBrouillonIaS5Precedent(
      entree.value,
      planningIa[entree.key]!,
    ),
  );
  if (!correspondAuSeedHistorique && !correspondAuBrouillonPrecedent) return;

  await _ecrirePlanningIaS5(planning, plannings: planningIa);
}

bool _correspondAuPlanningIaHistorique(PlanningParJour planning) {
  final actuel = [
    for (final journee in planning.entries)
      for (final seance in journee.value)
        _signatureSeance(journee.key, seance, estimee: seance.estimee),
  ]..sort();
  final attendu = [
    for (final cours in _ancienneVersionIaS5)
      '${cours.jour}|${cours.type}|${cours.matiere}|${cours.horaire}|'
          'À confirmer|À confirmer|null|false|false|null',
  ]..sort();
  return actuel.length == attendu.length &&
      List.generate(
        actuel.length,
        (index) => actuel[index] == attendu[index],
      ).every((correspond) => correspond);
}

bool _correspondAuBrouillonIaS5Precedent(
  PlanningParJour existant,
  PlanningParJour attendu,
) {
  final actuel = [
    for (final journee in existant.entries)
      for (final seance in journee.value)
        _signatureSeance(journee.key, seance, estimee: seance.estimee),
  ]..sort();
  final brouillonPrecedent = [
    for (final journee in attendu.entries)
      for (final seance in journee.value)
        _signatureSeance(journee.key, seance, estimee: true),
  ]..sort();
  return actuel.length == brouillonPrecedent.length &&
      List.generate(
        actuel.length,
        (index) => actuel[index] == brouillonPrecedent[index],
      ).every((correspond) => correspond);
}

String _signatureSeance(int jour, Seance seance, {required bool estimee}) =>
    '$jour|${seance.type}|${seance.matiere}|${seance.horaire}|'
    '${seance.enseignant}|${seance.salle}|${seance.ancienneSalle}|'
    '${seance.annulee}|$estimee|${seance.date}';

Future<Map<String, PlanningParJour>> _chargerPlanningIaS5() async {
  final json = jsonDecode(
    await rootBundle.loadString('assets/data/planning_ia_s5.json'),
  );
  if (json is! Map<String, dynamic> ||
      json['version'] != _versionPlanningIaS5 ||
      json['filiere'] != _filiereIa ||
      json['semestre'] != _semestreIa ||
      json['groupes'] is! List ||
      json['seances'] is! List) {
    throw const FormatException('Le fichier de planning IA S5 est invalide.');
  }

  final groupes = (json['groupes'] as List).cast<String>();
  final seancesParGroupe = <String, PlanningParJour>{
    for (final groupe in groupes) groupe: <int, List<Seance>>{},
  };
  for (final valeur in (json['seances'] as List)) {
    if (valeur is! Map<String, dynamic>) {
      throw const FormatException('Une séance du planning IA S5 est invalide.');
    }
    final jour = valeur['jour'];
    final groupe = valeur['groupe'];
    final type = valeur['type'];
    final matiere = valeur['matiere'];
    final horaire = valeur['horaire'];
    final enseignant = valeur['enseignant'];
    final salle = valeur['salle'];
    final estimee = valeur['estimee'];
    if (jour is! int ||
        jour < 0 ||
        jour > 5 ||
        groupe is! String ||
        type is! String ||
        matiere is! String ||
        horaire is! String ||
        lireHoraire(horaire) == null ||
        enseignant is! String ||
        salle is! String ||
        estimee is! bool) {
      throw const FormatException('Une séance du planning IA S5 est invalide.');
    }

    final groupesCibles = groupe == 'Tous' ? groupes : [groupe];
    if (groupesCibles.any((cible) => !seancesParGroupe.containsKey(cible))) {
      throw FormatException('Groupe inconnu dans le planning IA S5 : $groupe.');
    }
    for (final cible in groupesCibles) {
      seancesParGroupe[cible]!
          .putIfAbsent(jour, () => [])
          .add(
            Seance(
              filiere: _filiereIa,
              semestre: _semestreIa,
              groupe: cible,
              jour: jour,
              type: type,
              matiere: matiere,
              enseignant: enseignant,
              horaire: horaire,
              salle: salle,
              estimee: estimee,
            ),
          );
    }
  }

  return seancesParGroupe;
}

Future<void> _ecrirePlanningIaS5(
  StockagePlanning planning, {
  Map<String, PlanningParJour>? plannings,
}) async {
  final seancesParGroupe = plannings ?? await _chargerPlanningIaS5();
  for (final entree in seancesParGroupe.entries) {
    final selection = Selection(
      filiere: _filiereIa,
      semestre: _semestreIa,
      groupe: entree.key,
    );
    await planning.ecrire(selection, entree.value);
  }
}
