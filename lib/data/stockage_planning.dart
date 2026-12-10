import '../domain/entities/selection.dart';
import '../domain/repositories.dart';

/// Rangement brut d'un planning sur l'appareil.
abstract interface class StockagePlanning {
  /// `null` si rien n'a encore été enregistré. Un planning vide est différent :
  /// toutes les séances ont été supprimées.
  Future<PlanningParJour?> lire(Selection selection);

  Future<void> ecrire(Selection selection, PlanningParJour planning);
  Future<void> effacer(Selection selection);
  Future<DateTime?> lireDateSynchronisation(Selection selection);
  Future<void> enregistrerDateSynchronisation(
    Selection selection,
    DateTime date,
  );
}

/// Énumération de tous les plannings enregistrés — requis par la console
/// d'administration (aperçu, collisions, clonage, sauvegarde).
abstract interface class StockagePlanningGlobal {
  Future<List<Selection>> listerPlannings();
}
