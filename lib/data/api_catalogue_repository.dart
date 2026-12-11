import '../domain/repositories.dart';
import 'catalogue_stockage.dart';
import 'catalogue_local_repository.dart';
import 'schedule_api_client.dart';

class ApiCatalogueRepository implements CatalogueRepository {
  const ApiCatalogueRepository({
    required this.api,
    required this.local,
    required this.stockage,
  });

  final ScheduleApiClient api;
  final CatalogueLocalRepository local;
  final CatalogueStockage stockage;

  @override
  Future<PlanningCatalogue> chargerCatalogue() async {
    try {
      final catalogue = await api.chargerCatalogue();
      await stockage.ecrireCatalogue(catalogue);
      return catalogue;
    } on ScheduleApiConnectionException catch (error, stackTrace) {
      return _useCachedOrRethrow(error, stackTrace);
    } on ScheduleApiException catch (error, stackTrace) {
      if (error.statusCode < 500) rethrow;
      return _useCachedOrRethrow(error, stackTrace);
    }
  }

  Future<PlanningCatalogue> _useCachedOrRethrow(
    Object error,
    StackTrace stackTrace,
  ) async {
    final catalogue = await local.chargerCatalogue();
    if (catalogue.values.any(
      (semestres) => semestres.values.any((groupes) => groupes.isNotEmpty),
    )) {
      return catalogue;
    }
    Error.throwWithStackTrace(error, stackTrace);
  }
}
