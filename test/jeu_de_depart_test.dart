import 'dart:io';

import 'package:emploi_du_temps/data/admin_repository.dart'
    show StockageAdministration;
import 'package:emploi_du_temps/data/catalogue_stockage.dart';
import 'package:emploi_du_temps/data/jeu_de_depart.dart';
import 'package:emploi_du_temps/data/stockage_planning.dart';
import 'package:emploi_du_temps/domain/entities/local.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/regles/regles_planning.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:flutter_test/flutter_test.dart';

class _Stockage
    implements CatalogueStockage, StockagePlanning, StockageAdministration {
  PlanningCatalogue catalogue = {};
  final plannings = <String, PlanningParJour>{};
  List<LocalSalle> locaux = [];
  int ecritures = 0;

  @override
  Future<PlanningCatalogue> lireCatalogue() async => catalogue;

  @override
  Future<void> ecrireCatalogue(PlanningCatalogue valeur) async {
    ecritures++;
    catalogue = valeur;
  }

  @override
  Future<PlanningParJour?> lire(Selection selection) async =>
      plannings[selection.cle];

  @override
  Future<void> ecrire(Selection selection, PlanningParJour planning) async {
    plannings[selection.cle] = copierPlanning(planning);
  }

  @override
  Future<void> effacer(Selection selection) async {
    plannings.remove(selection.cle);
  }

  @override
  Future<DateTime?> lireDateSynchronisation(Selection selection) async => null;

  @override
  Future<void> enregistrerDateSynchronisation(
    Selection selection,
    DateTime date,
  ) async {}

  @override
  Future<List<LocalSalle>> lireLocaux() async => locaux;

  @override
  Future<void> ecrireLocaux(List<LocalSalle> valeur) async {
    locaux = valeur;
  }

  @override
  Future<List<EntreeJournal>> lireJournal() async => [];

  @override
  Future<void> ecrireJournal(List<EntreeJournal> journal) async {}
}

Future<String> _lireSeed() => File(cheminJeuDeDepart).readAsString();

void main() {
  late JeuDeDepart jeu;

  setUpAll(() async {
    jeu = JeuDeDepart.depuisJson(await _lireSeed());
  });

  test('le jeu de départ couvre six filières et tous leurs groupes', () {
    expect(jeu.catalogue.length, 6);
    final groupes = [
      for (final f in jeu.catalogue.values)
        for (final g in f.values) ...g,
    ];
    expect(groupes.length, 30);
    expect(jeu.plannings.length, 30);
    for (final filiere in jeu.catalogue.entries) {
      for (final semestre in filiere.value.entries) {
        for (final groupe in semestre.value) {
          final cle = Selection(
            filiere: filiere.key,
            semestre: semestre.key,
            groupe: groupe,
          ).cle;
          expect(jeu.plannings[cle], isNotEmpty, reason: cle);
        }
      }
    }
  });

  test('chaque horaire est valide et dans la plage 08:15 – 19:15', () {
    for (final planning in jeu.plannings.values) {
      for (final journee in planning.entries) {
        expect(journee.key, inInclusiveRange(0, 5));
        for (final seance in journee.value) {
          final horaire = lireHoraire(seance.horaire);
          expect(horaire, isNotNull, reason: seance.horaire);
          expect(horaire!.debut, greaterThanOrEqualTo(8 * 60 + 15));
          expect(horaire.fin, lessThanOrEqualTo(19 * 60 + 15));
          expect(['CM', 'TD', 'TP'], contains(seance.type));
        }
      }
    }
  });

  test('aucun groupe n’a deux séances qui se chevauchent', () {
    for (final entree in jeu.plannings.entries) {
      for (final journee in entree.value.entries) {
        final seances = journee.value;
        for (var i = 0; i < seances.length; i++) {
          for (var j = i + 1; j < seances.length; j++) {
            expect(
              horairesSeChevauchent(seances[i].horaire, seances[j].horaire),
              isFalse,
              reason: '${entree.key} jour ${journee.key}',
            );
          }
        }
      }
    }
  });

  test('aucune salle ni aucun enseignant n’est utilisé deux fois en même temps',
      () {
    final vues = <String, List<String>>{};
    for (final planning in jeu.plannings.values) {
      for (final journee in planning.entries) {
        for (final seance in journee.value) {
          if (seance.annulee) continue;
          for (final ressource in [
            'salle|${seance.salle}',
            'prof|${seance.enseignant}',
          ]) {
            final cle = '${journee.key}|$ressource';
            final autres = vues.putIfAbsent(cle, () => []);
            // Un cours magistral commun à tous les groupes d'un semestre
            // apparaît une fois par groupe avec le même horaire : c'est la
            // même séance, pas un conflit.
            for (final horaire in autres) {
              final deuxSeancesDistinctes =
                  horairesSeChevauchent(horaire.split('#').first,
                      seance.horaire) &&
                  horaire.split('#').last != '${seance.matiere}|${seance.type}';
              expect(deuxSeancesDistinctes, isFalse, reason: cle);
            }
            autres.add('${seance.horaire}#${seance.matiere}|${seance.type}');
          }
        }
      }
    }
  });

  test('toutes les salles utilisées existent dans la liste des locaux', () {
    final noms = {for (final local in jeu.locaux) local.nom};
    for (final planning in jeu.plannings.values) {
      for (final journee in planning.values) {
        for (final seance in journee) {
          expect(noms, contains(seance.salle));
          if (seance.ancienneSalle != null) {
            expect(noms, contains(seance.ancienneSalle));
          }
        }
      }
    }
    for (final local in jeu.locaux) {
      expect(local.bloc, inInclusiveRange(0, 3));
      expect(local.capacite, greaterThan(0));
    }
  });

  test('un changement de salle et une annulation sont présents', () {
    final seances = [
      for (final p in jeu.plannings.values)
        for (final j in p.values) ...j,
    ];
    expect(seances.where((s) => s.ancienneSalle != null), hasLength(1));
    expect(seances.where((s) => s.annulee), hasLength(1));
    expect(seances.where((s) => s.estimee), isEmpty);
  });

  test('installe le jeu au premier lancement puis ne réécrit rien', () async {
    final stockage = _Stockage();
    var version = 0;

    Future<bool> lancer() => initialiserJeuDeDepartSiNecessaire(
      catalogue: stockage,
      planning: stockage,
      administration: stockage,
      lecteur: _lireSeed,
      lireVersion: () async => version,
      ecrireVersion: (v) async => version = v,
    );

    expect(await lancer(), isTrue);
    expect(stockage.catalogue.length, 6);
    expect(stockage.plannings.length, 30);
    expect(stockage.locaux, isNotEmpty);
    expect(version, jeu.version);

    final ecritures = stockage.ecritures;
    expect(await lancer(), isFalse);
    expect(stockage.ecritures, ecritures);
  });

  test('remplace d’anciennes données provisoires quand la version est plus '
      'ancienne', () async {
    final stockage = _Stockage()
      ..catalogue = {
        'Ancienne filière': {
          'S1': ['G1'],
        },
      };
    var version = 0;

    final installe = await initialiserJeuDeDepartSiNecessaire(
      catalogue: stockage,
      planning: stockage,
      administration: stockage,
      lecteur: _lireSeed,
      lireVersion: () async => version,
      ecrireVersion: (v) async => version = v,
    );

    expect(installe, isTrue);
    expect(stockage.catalogue.containsKey('Ancienne filière'), isFalse);
  });

  test('refuse un fichier de départ invalide', () {
    expect(
      () => JeuDeDepart.depuisJson('{"version": 1}'),
      throwsFormatException,
    );
  });
}
