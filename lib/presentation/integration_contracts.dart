import '../data/donnees_exemple_planning.dart';
import '../models/seance.dart';

abstract interface class PlanningRepository {
  Future<Map<int, List<Seance>>> charger({
    required String filiere,
    required String semestre,
    required String groupe,
  });
}

class LocalPlanningRepository implements PlanningRepository {
  const LocalPlanningRepository();

  @override
  Future<Map<int, List<Seance>>> charger({
    required String filiere,
    required String semestre,
    required String groupe,
  }) async {
    return DonneesExemplePlanning.seancesPour(
      filiere: filiere,
      semestre: semestre,
      groupe: groupe,
    );
  }
}

abstract interface class PreferencesRepository {
  Future<Map<String, String?>> chargerPreferences();

  Future<void> sauvegarderSelection({
    required String filiere,
    required String semestre,
    required String groupe,
  });

  Future<void> sauvegarderTheme(String mode);
}

class InMemoryPreferencesRepository implements PreferencesRepository {
  final Map<String, String?> _preferences = {};

  @override
  Future<Map<String, String?>> chargerPreferences() async =>
      Map<String, String?>.of(_preferences);

  @override
  Future<void> sauvegarderSelection({
    required String filiere,
    required String semestre,
    required String groupe,
  }) async {
    _preferences
      ..['filiere'] = filiere
      ..['semestre'] = semestre
      ..['groupe'] = groupe;
  }

  @override
  Future<void> sauvegarderTheme(String mode) async {
    _preferences['theme'] = mode;
  }
}

abstract interface class AdminAuthorizer {
  Future<bool> verifierCode(String code);
}

class LocalAdminAuthorizer implements AdminAuthorizer {
  const LocalAdminAuthorizer({String? codeAttendu})
      : _codeAttendu = codeAttendu ??
            const String.fromEnvironment('ADMIN_CODE', defaultValue: '');

  final String _codeAttendu;

  @override
  Future<bool> verifierCode(String code) async =>
      _codeAttendu.isNotEmpty && code.trim() == _codeAttendu;
}

typedef AjouterSeanceCallback = Future<void> Function({
  required int jour,
  required Seance seance,
});

typedef ModifierSeanceCallback = Future<void> Function({
  required int ancienJour,
  required Seance ancienneSeance,
  required int nouveauJour,
  required Seance nouvelleSeance,
});

typedef SupprimerSeanceCallback = Future<void> Function({
  required int jour,
  required Seance seance,
});

typedef RappelChangedCallback = Future<void> Function({
  required Seance seance,
  required bool actif,
});
