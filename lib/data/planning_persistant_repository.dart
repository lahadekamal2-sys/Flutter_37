import 'dart:developer' as developer;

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
  PlanningPersistantRepository({
    required this.source,
    required this.stockage,
    this.sourcePrioritaire = false,
  });

  final SourcePlanning source;
  final StockagePlanning stockage;
  final bool sourcePrioritaire;
  bool _derniereLectureHorsLigne = false;

  @override
  bool get derniereLectureHorsLigne => _derniereLectureHorsLigne;

  @override
  bool get actualisationAutomatiqueDisponible =>
      sourcePrioritaire && source is SourcePlanningEcriture;

  @override
  Future<PlanningParJour> charger(Selection selection) async {
    if (!sourcePrioritaire) {
      final enregistre = await stockage.lire(selection);
      _derniereLectureHorsLigne = false;
      return copierPlanning(enregistre ?? await source.charger(selection));
    }

    final PlanningParJour distant;
    try {
      distant = await source.charger(selection);
    } on SourceIndisponibleException catch (error, stackTrace) {
      _derniereLectureHorsLigne = true;
      developer.log(
        'Impossible de charger le planning distant ; tentative de lecture du cache local.',
        name: 'PlanningPersistantRepository',
        error: error,
        stackTrace: stackTrace,
        level: 900,
      );
      final enregistre = await stockage.lire(selection);
      if (enregistre == null) rethrow;
      return copierPlanning(enregistre);
    }
    _derniereLectureHorsLigne = false;
    try {
      await stockage.ecrire(selection, distant);
      await stockage.enregistrerDateSynchronisation(
        selection,
        DateTime.now().toUtc(),
      );
    } catch (error, stackTrace) {
      developer.log(
        'Impossible de mettre à jour le cache local du planning.',
        name: 'PlanningPersistantRepository',
        error: error,
        stackTrace: stackTrace,
        level: 900,
      );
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
      if (source is! SourcePlanningEcriture) {
        throw StateError(
          'La source distante ne permet pas l’enregistrement du planning.',
        );
      }
      await source.enregistrer(selection, planning);
    }
    await stockage.ecrire(selection, planning);
  }

  @override
  Future<void> reinitialiser(Selection selection) =>
      stockage.effacer(selection);

  @override
  Future<DateTime?> derniereSynchronisation(Selection selection) =>
      stockage.lireDateSynchronisation(selection);
}
