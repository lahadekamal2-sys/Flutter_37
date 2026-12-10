import 'dart:developer' as developer;

import '../domain/repositories.dart';
import 'catalogue_stockage.dart';

/// Keeps the last valid server catalog in the device database.
class CatalogueLocalRepository implements CatalogueRepository {
  const CatalogueLocalRepository({required this.stockage, this.sourceDistante});

  final CatalogueStockage stockage;
  final CatalogueRepository? sourceDistante;

  @override
  Future<PlanningCatalogue> chargerCatalogue() async {
    final distante = sourceDistante;
    if (distante == null) return stockage.lireCatalogue();

    try {
      final catalogue = await distante.chargerCatalogue();
      await stockage.ecrireCatalogue(catalogue);
      return _copier(catalogue);
    } on SourceIndisponibleException catch (error, stackTrace) {
      final local = await stockage.lireCatalogue();
      if (local.isNotEmpty) {
        developer.log(
          'Serving the locally cached catalog because the server is unavailable.',
          name: 'CatalogueLocalRepository',
          error: error,
          stackTrace: stackTrace,
          level: 900,
        );
        return local;
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  PlanningCatalogue _copier(PlanningCatalogue catalogue) => {
    for (final filiere in catalogue.entries)
      filiere.key: {
        for (final semestre in filiere.value.entries)
          semestre.key: List<String>.of(semestre.value),
      },
  };
}
