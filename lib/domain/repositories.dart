/// Contrats du domaine. `data/` les implémente, `presentation/` les utilise.
library;

import 'entities/alerte.dart';
import 'entities/seance.dart';
import 'entities/selection.dart';

/// Filière → semestre → groupes.
typedef PlanningCatalogue = Map<String, Map<String, List<String>>>;

/// Jour (0 = lundi … 5 = samedi) → séances de ce jour.
typedef PlanningParJour = Map<int, List<Seance>>;

enum ThemePreference { clair, sombre, automatique }

class SourceIndisponibleException implements Exception {
  const SourceIndisponibleException();
}

abstract interface class SessionAdministrateurExpiree implements Exception {}

abstract interface class CatalogueRepository {
  Future<PlanningCatalogue> chargerCatalogue();
}

/// Une origine de données en lecture seule : démonstration ou API.
abstract interface class SourcePlanning {
  Future<PlanningParJour> charger(Selection selection);
}

/// Une source qui conserve aussi les changements du planning.
abstract interface class SourcePlanningEcriture implements SourcePlanning {
  Future<void> enregistrer(Selection selection, PlanningParJour planning);
}

/// Le planning utilisé par l'application, avec sauvegarde sur l'appareil.
abstract interface class PlanningRepository implements SourcePlanning {
  Future<void> enregistrer(Selection selection, PlanningParJour planning);

  Future<DateTime?> derniereSynchronisation(Selection selection);
  bool get derniereLectureHorsLigne;
  bool get actualisationAutomatiqueDisponible;

  /// Oublie la copie locale et revient aux données de la source.
  Future<void> reinitialiser(Selection selection);
}

class PlanningVersionConflict implements Exception {
  const PlanningVersionConflict(this.versionServeur);

  final int versionServeur;

  @override
  String toString() =>
      'Le planning a été modifié par un autre administrateur (version $versionServeur).';
}

class Reglages {
  const Reglages({
    this.selection,
    this.themeSombre,
    this.themePreference,
    this.notificationsActives,
    this.rappelMinutes = 15,
    this.profilMemorise = false,
  });

  final Selection? selection;
  final bool? themeSombre;
  final ThemePreference? themePreference;
  final bool? notificationsActives;
  final int rappelMinutes;
  final bool profilMemorise;
}

abstract interface class PreferencesRepository {
  Future<Reglages> chargerReglages();
  Future<void> sauvegarderSelection(Selection selection);
  Future<void> sauvegarderProfilMemorise(bool memorise);
  Future<void> sauvegarderTheme({required bool sombre});
  Future<void> sauvegarderPreferenceTheme(ThemePreference preference);
  Future<void> sauvegarderNotificationsActives(bool actives);
  Future<void> sauvegarderRappelMinutes(int minutes);
  Future<Set<String>> chargerRappels();
  Future<void> sauvegarderRappels(Set<String> rappels);
  Future<List<Alerte>> chargerAlertes();
  Future<void> sauvegarderAlertes(List<Alerte> alertes);
}

abstract interface class AdminAuthorizer {
  /// Explique pourquoi l'accès est fermé ; `null` si un code peut être saisi.
  String? get motifIndisponibilite;

  Future<bool> verifierCode(String code);
}

abstract interface class EtatReseauRepository {
  Stream<bool> get changements;
  Future<bool> get reseauDisponible;
}

abstract interface class ServiceNotifications {
  /// `false` sur les plateformes sans notifications programmées.
  bool get disponible;

  Future<bool> demanderPermission();

  Future<void> afficher({
    required int id,
    required String titre,
    required String texte,
  });

  Future<void> programmer({
    required int id,
    required String titre,
    required String texte,
    required DateTime quand,
  });

  Future<void> annuler(int id);
  Future<void> annulerTout();
}
