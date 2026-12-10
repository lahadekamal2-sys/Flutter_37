import '../domain/repositories.dart';
import 'catalogue_stockage.dart';

/// Lit le catalogue des filières, semestres et groupes depuis l'appareil.
class CatalogueLocalRepository implements CatalogueRepository {
  const CatalogueLocalRepository({required this.stockage});

  final CatalogueStockage stockage;

  @override
  Future<PlanningCatalogue> chargerCatalogue() => stockage.lireCatalogue();
}
