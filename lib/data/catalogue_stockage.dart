import '../domain/repositories.dart';

abstract interface class CatalogueStockage {
  Future<PlanningCatalogue> lireCatalogue();
  Future<void> ecrireCatalogue(PlanningCatalogue catalogue);
}
