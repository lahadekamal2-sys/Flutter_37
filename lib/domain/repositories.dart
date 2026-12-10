/// Contrats du domaine. `data/` les implémente, `presentation/` les utilise.
library;

import 'entities/alerte.dart';
import 'entities/local.dart';
import 'entities/seance.dart';
import 'entities/selection.dart';

/// Filière → semestre → groupes.
typedef PlanningCatalogue = Map<String, Map<String, List<String>>>;

/// Jour (0 = lundi … 5 = samedi) → séances de ce jour.
typedef PlanningParJour = Map<int, List<Seance>>;

enum ThemePreference { clair, sombre, automatique }

abstract interface class CatalogueRepository {
  Future<PlanningCatalogue> chargerCatalogue();
}

/// Une origine de données en lecture seule : données embarquées dans l'app.
abstract interface class SourcePlanning {
  Future<PlanningParJour> charger(Selection selection);
}

/// Le planning utilisé par l'application, avec sauvegarde sur l'appareil.
abstract interface class PlanningRepository implements SourcePlanning {
  Future<void> enregistrer(Selection selection, PlanningParJour planning);

  Future<DateTime?> derniereSynchronisation(Selection selection);

  /// Oublie la copie locale et revient aux données de la source.
  Future<void> reinitialiser(Selection selection);
}

class Reglages {
  const Reglages({
    this.selection,
    this.themeSombre,
    this.themePreference,
    this.notificationsActives,
    this.rappelMinutes = 15,
    this.profilMemorise = false,
    this.langue,
  });

  final Selection? selection;
  final bool? themeSombre;
  final ThemePreference? themePreference;
  final bool? notificationsActives;
  final int rappelMinutes;
  final bool profilMemorise;
  final String? langue;
}

abstract interface class PreferencesRepository {
  Future<Reglages> chargerReglages();
  Future<void> sauvegarderSelection(Selection selection);
  Future<void> sauvegarderProfilMemorise(bool memorise);
  Future<void> sauvegarderTheme({required bool sombre});
  Future<void> sauvegarderPreferenceTheme(ThemePreference preference);
  Future<void> sauvegarderLangue(String code);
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

/// Édition complète de l'établissement par la console d'administration
/// (fiche §4 écran 8) : catalogue, clonage, locaux, journal, sauvegarde.
abstract interface class GestionAcademique {
  Future<PlanningCatalogue> lireCatalogue();

  Future<void> enregistrerCatalogue(PlanningCatalogue catalogue);

  Future<void> ajouterSemestre(String filiere, String semestre);

  Future<void> supprimerSemestre(String filiere, String semestre);

  Future<void> ajouterGroupe(String filiere, String semestre, String groupe);

  Future<void> supprimerGroupe(String filiere, String semestre, String groupe);

  /// Copie le planning d'un scope (filière·semestre·groupe) vers un autre.
  Future<void> clonerEmploiDuTemps(Selection source, Selection cible);

  /// Tous les plannings enregistrés sur l'appareil.
  Future<List<Selection>> listerPlannings();

  Future<PlanningParJour> lirePlanning(Selection selection);

  Future<void> enregistrerPlanning(
    Selection selection,
    PlanningParJour planning,
  );

  Future<List<LocalSalle>> listerLocaux();

  Future<void> ajouterLocal(LocalSalle local);

  Future<void> supprimerLocal(LocalSalle local);

  Future<void> journaliser(String action, String cible);

  /// Les 6 dernières entrées suffisent à l'aperçu (fiche §4 écran 8).
  Future<List<EntreeJournal>> chargerJournal();

  /// Sauvegarde JSON complète : catalogue + plannings + locaux + journal.
  Future<String> exporterJson();

  Future<void> importerJson(String sauvegarde);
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
