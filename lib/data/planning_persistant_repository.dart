import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart';
import '../domain/repositories.dart';
import 'stockage_planning.dart';

/// Dépôt hors ligne : la copie enregistrée sur l'appareil fait foi.
///
/// Les modifications locales (admin) passent avant tout ; les données
/// d'origine ne servent que si aucune copie locale n'existe encore. Chaque
/// écriture met à jour la date de dernière synchronisation.
class PlanningPersistantRepository implements PlanningRepository {
  PlanningPersistantRepository({required this.source, required this.stockage});

  final SourcePlanning source;
  final StockagePlanning stockage;

  @override
  Future<PlanningParJour> charger(Selection selection) async {
    final enregistre = await stockage.lire(selection);
    if (enregistre != null) return copierPlanning(enregistre);

    final planning = await source.charger(selection);
    try {
      // Première lecture : les données d'origine sont copiées sur l'appareil.
      await stockage.ecrire(selection, planning);
      await stockage.enregistrerDateSynchronisation(
        selection,
        DateTime.now().toUtc(),
      );
    } catch (_) {
      // La lecture reste possible même si la copie locale échoue.
    }
    return copierPlanning(planning);
  }

  @override
  Future<void> enregistrer(
    Selection selection,
    PlanningParJour planning,
  ) async {
    await stockage.ecrire(selection, planning);
    await stockage.enregistrerDateSynchronisation(
      selection,
      DateTime.now().toUtc(),
    );
  }

  @override
  Future<void> reinitialiser(Selection selection) =>
      stockage.effacer(selection);

  @override
  Future<DateTime?> derniereSynchronisation(Selection selection) =>
      stockage.lireDateSynchronisation(selection);
}
