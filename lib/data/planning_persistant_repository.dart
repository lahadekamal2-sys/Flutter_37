import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart';
import '../domain/repositories.dart';
import 'stockage_planning.dart';

/// Ajoute la sauvegarde locale à une source de données.
///
/// * Démonstration (`sourcePrioritaire: false`) : la copie enregistrée, qui
///   contient les modifications de l'admin, passe avant les données d'origine.
/// * API (`sourcePrioritaire: true`) : le serveur passe en premier ; la copie
///   locale sert de cache de lecture hors ligne.
class PlanningPersistantRepository implements PlanningRepository {
  const PlanningPersistantRepository({
    required this.source,
    required this.stockage,
    this.sourcePrioritaire = false,
  });

  final SourcePlanning source;
  final StockagePlanning stockage;
  final bool sourcePrioritaire;

  @override
  Future<PlanningParJour> charger(Selection selection) async {
    if (!sourcePrioritaire) {
      final enregistre = await stockage.lire(selection);
      return copierPlanning(enregistre ?? await source.charger(selection));
    }

    final PlanningParJour distant;
    try {
      distant = await source.charger(selection);
    } catch (_) {
      final enregistre = await stockage.lire(selection);
      if (enregistre == null) rethrow;
      return copierPlanning(enregistre);
    }
    try {
      await stockage.ecrire(selection, distant);
    } catch (_) {
      // La copie hors ligne n'a pas pu être mise à jour : on affiche quand
      // même les données reçues.
    }
    return copierPlanning(distant);
  }

  @override
  Future<void> enregistrer(
    Selection selection,
    PlanningParJour planning,
  ) async {
    final source = this.source;
    if (sourcePrioritaire) {
      if (source is SourcePlanningEcriture) {
        await source.enregistrer(selection, planning);
      }
    }
    await stockage.ecrire(selection, planning);
  }

  @override
  Future<void> reinitialiser(Selection selection) =>
      stockage.effacer(selection);
}
