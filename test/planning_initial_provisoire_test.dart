import 'package:flutter_test/flutter_test.dart';
import 'package:emploi_du_temps/data/planning_initial_provisoire.dart';
import 'package:emploi_du_temps/data/catalogue_stockage.dart';
import 'package:emploi_du_temps/data/stockage_planning.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/regles/regles_planning.dart';
import 'package:emploi_du_temps/domain/repositories.dart';

class _StockageLocal implements CatalogueStockage, StockagePlanning {
  PlanningCatalogue catalogue = {};
  final plannings = <String, PlanningParJour>{};

  @override
  Future<PlanningCatalogue> lireCatalogue() async => catalogue;

  @override
  Future<void> ecrireCatalogue(PlanningCatalogue valeur) async {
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
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('le statut estimé se sérialise depuis JSON et SQLite', () {
    final seance = Seance(
      type: 'CM',
      matiere: 'Cours',
      enseignant: 'Enseignant',
      horaire: '08:00 - 09:00',
      salle: 'Salle 1',
      estimee: true,
    );

    expect(Seance.fromMap(seance.toMap()).estimee, isTrue);
    expect(
      Seance.fromMap({...seance.toMap(), 'estimee': true}).estimee,
      isTrue,
    );
    expect(seance.copyWith(estimee: false).estimee, isFalse);
  });

  test(
    'initialise le catalogue et les plannings provisoires une seule fois',
    () async {
      final stockage = _StockageLocal();

      await initialiserPlanningProvisoireSiVide(
        catalogue: stockage,
        planning: stockage,
      );

      expect(stockage.catalogue.keys, contains('BG-Géologie'));
      expect(stockage.catalogue['IA — Intelligence artificielle']?['S5'], [
        'G1',
        'G2',
        'G3',
        'G4',
      ]);
      final geo = stockage.plannings.values.firstWhere(
        (planning) => planning.values
            .expand((seances) => seances)
            .any((seance) => seance.filiere == 'BG-Géologie'),
      );
      final seancesGeo = geo.values.expand((seances) => seances).toList();
      expect(seancesGeo, hasLength(9));
      expect(
        seancesGeo.every((seance) => seance.salle == 'À confirmer'),
        isTrue,
      );
      expect(
        stockage.plannings.values.every(
          (planning) => planning.values.expand((seances) => seances).isNotEmpty,
        ),
        isTrue,
      );
      final planningsIa = stockage.plannings.entries
          .where((entree) => entree.key.contains('Intelligence artificielle'))
          .map((entree) => entree.value)
          .toList();
      expect(
        planningsIa
            .expand((planning) => planning.values)
            .expand((seances) => seances),
        hasLength(50),
      );
      final seancesIa = planningsIa
          .expand((planning) => planning.values)
          .expand((seances) => seances)
          .toList();
      expect(seancesIa.where((seance) => seance.estimee), hasLength(46));
      final horairesConfirmes = seancesIa
          .where((seance) => !seance.estimee)
          .map(
            (seance) =>
                '${seance.jour}|${seance.groupe}|${seance.matiere}|'
                '${seance.horaire}',
          )
          .toSet();
      expect(horairesConfirmes, {
        '2|G4|Dev_mobile|16:00 - 18:00',
        '4|G1|Dev_mobile|08:00 - 12:00',
        '4|G3|Déc_mobile|14:00 - 16:00',
        '4|G2|Déc_mobile|16:00 - 18:00',
      });
      for (final planning in planningsIa) {
        for (final seances in planning.values) {
          for (var index = 0; index < seances.length; index++) {
            expect(
              seanceEnConflit(seances.take(index), seances[index].horaire),
              isNull,
              reason:
                  'Chevauchement pour ${seances[index].groupe} '
                  '${seances[index].matiere}',
            );
          }
        }
      }
      final blocD = planningsIa
          .expand((planning) => planning.values)
          .expand((seances) => seances)
          .firstWhere((seance) => seance.matiere == 'BLoC D');
      expect(blocD.horaire, '12:30 - 14:00');

      final edition = Seance(
        type: 'CM',
        matiere: 'Séance remplacée',
        enseignant: 'Enseignant',
        horaire: '08:00 - 09:00',
        salle: 'Salle réelle',
      );
      final cle = stockage.plannings.keys.first;
      stockage.plannings[cle] = {
        0: [edition],
      };

      await initialiserPlanningProvisoireSiVide(
        catalogue: stockage,
        planning: stockage,
      );

      expect(
        stockage.plannings[cle]!.values.single.single.matiere,
        'Séance remplacée',
      );
    },
  );

  test('remplace uniquement l’ancien planning IA encore intact', () async {
    final stockage = _StockageLocal()
      ..catalogue = {
        'IA — Intelligence artificielle': {
          'S5': ['G1', 'G2', 'G3', 'G4'],
        },
      };
    const ancienneVersion = [
      (0, 'CM', 'Apprentissage automatique', '08:30 - 10:00'),
      (0, 'TD', 'Bases de données avancées', '10:15 - 11:45'),
      (1, 'CM', 'Réseaux et protocoles', '08:30 - 10:00'),
      (1, 'TP', 'Programmation Python', '14:00 - 16:00'),
      (2, 'CM', 'Génie logiciel', '10:15 - 11:45'),
      (2, 'TD', 'Probabilités et statistiques', '14:00 - 15:30'),
      (3, 'TP', 'Développement mobile', '08:30 - 10:30'),
      (3, 'CM', 'Systèmes d’exploitation', '14:00 - 15:30'),
      (4, 'CM', 'Communication et anglais', '10:15 - 11:45'),
    ];
    for (final groupe in const ['G1', 'G2', 'G3', 'G4']) {
      final selection = Selection(
        filiere: 'IA — Intelligence artificielle',
        semestre: 'S5',
        groupe: groupe,
      );
      final planningAncien = <int, List<Seance>>{};
      for (final (jour, type, matiere, horaire) in ancienneVersion) {
        planningAncien
            .putIfAbsent(jour, () => [])
            .add(
              Seance(
                filiere: selection.filiere,
                semestre: selection.semestre,
                groupe: groupe,
                type: type,
                matiere: matiere,
                enseignant: 'À confirmer',
                horaire: horaire,
                salle: 'À confirmer',
              ),
            );
      }
      await stockage.ecrire(selection, planningAncien);
    }

    await initialiserPlanningProvisoireSiVide(
      catalogue: stockage,
      planning: stockage,
    );

    final g1 = await stockage.lire(
      const Selection(
        filiere: 'IA — Intelligence artificielle',
        semestre: 'S5',
        groupe: 'G1',
      ),
    );
    expect(
      g1!.values
          .expand((seances) => seances)
          .any((seance) => seance.matiere == 'Apprentissage automatique'),
      isFalse,
    );
    expect(
      g1.values.expand((seances) => seances).any((seance) => seance.estimee),
      isTrue,
    );
  });

  test('confirme les quatre horaires exacts du brouillon précédent', () async {
    final stockage = _StockageLocal();
    await initialiserPlanningProvisoireSiVide(
      catalogue: stockage,
      planning: stockage,
    );

    for (final groupe in const ['G1', 'G2', 'G3', 'G4']) {
      final selection = Selection(
        filiere: 'IA — Intelligence artificielle',
        semestre: 'S5',
        groupe: groupe,
      );
      final existant = await stockage.lire(selection);
      await stockage.ecrire(selection, {
        for (final journee in existant!.entries)
          journee.key: [
            for (final seance in journee.value) seance.copyWith(estimee: true),
          ],
      });
    }

    await initialiserPlanningProvisoireSiVide(
      catalogue: stockage,
      planning: stockage,
    );

    final seancesIa = stockage.plannings.entries
        .where((entree) => entree.key.contains('Intelligence artificielle'))
        .expand((entree) => entree.value.values)
        .expand((seances) => seances);
    expect(seancesIa.where((seance) => !seance.estimee), hasLength(4));
  });

  test('ne remplace pas un planning IA déjà modifié', () async {
    final stockage = _StockageLocal()
      ..catalogue = {
        'IA — Intelligence artificielle': {
          'S5': ['G1', 'G2', 'G3', 'G4'],
        },
      };
    const selection = Selection(
      filiere: 'IA — Intelligence artificielle',
      semestre: 'S5',
      groupe: 'G1',
    );
    final seanceModifiee = Seance(
      type: 'CM',
      matiere: 'Horaire modifié par admin',
      enseignant: 'Enseignant confirmé',
      horaire: '09:00 - 10:00',
      salle: 'Salle réelle',
    );
    for (final groupe in const ['G1', 'G2', 'G3', 'G4']) {
      final scope = Selection(
        filiere: selection.filiere,
        semestre: selection.semestre,
        groupe: groupe,
      );
      await stockage.ecrire(
        scope,
        groupe == 'G1'
            ? {
                0: [seanceModifiee],
              }
            : const {},
      );
    }

    await initialiserPlanningProvisoireSiVide(
      catalogue: stockage,
      planning: stockage,
    );

    expect(
      (await stockage.lire(selection))!.values.single.single.matiere,
      'Horaire modifié par admin',
    );
  });
}
