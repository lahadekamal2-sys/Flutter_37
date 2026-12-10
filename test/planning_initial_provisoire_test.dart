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
}
