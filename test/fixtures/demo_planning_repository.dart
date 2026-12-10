import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/repositories.dart';

import 'donnees_exemple_planning.dart';

/// Données de démonstration, en attendant la base officielle.
class DemoPlanningSource implements SourcePlanning, CatalogueRepository {
  const DemoPlanningSource();

  @override
  Future<PlanningCatalogue> chargerCatalogue() async => {
    for (final filiere in DonneesExemplePlanning.filieresEtGroupes.entries)
      filiere.key: {
        for (final semestre in filiere.value.entries)
          semestre.key: List<String>.of(semestre.value),
      },
  };

  @override
  Future<PlanningParJour> charger(Selection selection) async =>
      DonneesExemplePlanning.seancesPour(
        filiere: selection.filiere,
        semestre: selection.semestre,
        groupe: selection.groupe,
      );
}
