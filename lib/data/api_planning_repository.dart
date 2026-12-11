import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart';
import '../domain/repositories.dart';
import 'schedule_api_client.dart';
import 'stockage_planning.dart';

class ApiPlanningRepository implements PlanningRepository {
  const ApiPlanningRepository({required this.api, required this.stockage});

  final ScheduleApiClient api;
  final StockagePlanning stockage;

  @override
  Future<PlanningParJour> charger(Selection selection) async {
    final local = await stockage.lire(selection);
    try {
      final remote = await api.chargerPlanning(selection);
      await stockage.ecrire(selection, remote.planning);
      await stockage.enregistrerDateSynchronisation(
        selection,
        DateTime.now().toUtc(),
      );
      return copierPlanning(remote.planning);
    } on ScheduleApiConnectionException catch (error, stackTrace) {
      if (local != null) return copierPlanning(local);
      Error.throwWithStackTrace(error, stackTrace);
    } on ScheduleApiException catch (error) {
      if (error.statusCode < 500 || local == null) rethrow;
      return copierPlanning(local);
    }
  }

  @override
  Future<void> enregistrer(
    Selection selection,
    PlanningParJour planning,
  ) async {
    final syncedAt = await api.enregistrerPlanning(selection, planning);
    await stockage.ecrire(selection, planning);
    await stockage.enregistrerDateSynchronisation(selection, syncedAt);
  }

  @override
  Future<void> reinitialiser(Selection selection) =>
      stockage.effacer(selection);

  @override
  Future<DateTime?> derniereSynchronisation(Selection selection) =>
      stockage.lireDateSynchronisation(selection);
}
