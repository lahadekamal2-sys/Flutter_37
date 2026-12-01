import 'package:flutter/foundation.dart';

import '../../domain/entities/selection.dart';
import '../../domain/repositories.dart';

/// Catalogue, sélection de l'étudiant et thème.
class ReglagesProvider extends ChangeNotifier {
  ReglagesProvider({
    required this._preferences,
    required CatalogueRepository catalogue,
  }) : _depotCatalogue = catalogue;

  final PreferencesRepository _preferences;
  final CatalogueRepository _depotCatalogue;

  PlanningCatalogue _catalogue = {};
  Selection? _selection;
  bool _themeSombre = true;
  bool _pret = false;
  Object? _erreur;

  bool get pret => _pret;
  Object? get erreur => _erreur;
  bool get themeSombre => _themeSombre;

  /// Non nulle dès que [pret] est vrai et que [erreur] est nulle.
  Selection? get selection => _selection;

  List<String> get filieres => _catalogue.keys.toList();
  List<String> get semestres =>
      _catalogue[_selection?.filiere]?.keys.toList() ?? const [];
  List<String> get groupes =>
      _catalogue[_selection?.filiere]?[_selection?.semestre] ?? const [];

  Future<void> charger() async {
    _pret = false;
    _erreur = null;
    notifyListeners();
    try {
      final catalogue = await _depotCatalogue.chargerCatalogue();
      if (catalogue.isEmpty ||
          catalogue.values.any(
            (semestres) =>
                semestres.isEmpty ||
                semestres.values.any((groupes) => groupes.isEmpty),
          )) {
        throw StateError('Le catalogue ne contient aucun groupe disponible.');
      }
      var reglages = const Reglages();
      try {
        reglages = await _preferences.chargerReglages();
      } catch (error) {
        // Des préférences illisibles ne doivent pas bloquer l'application.
        debugPrint('Préférences illisibles : $error');
      }
      _catalogue = catalogue;
      _themeSombre = reglages.themeSombre ?? true;
      _selection = _normaliser(reglages.selection);
    } catch (error) {
      _erreur = error;
    }
    _pret = true;
    notifyListeners();
  }

  /// Remplace tout choix absent du catalogue par le premier disponible.
  Selection _normaliser(Selection? voulue) {
    final filiere = _catalogue.containsKey(voulue?.filiere)
        ? voulue!.filiere
        : _catalogue.keys.first;
    final semestres = _catalogue[filiere]!;
    final semestre = semestres.containsKey(voulue?.semestre)
        ? voulue!.semestre
        : semestres.keys.first;
    final groupes = semestres[semestre]!;
    final groupe = groupes.contains(voulue?.groupe)
        ? voulue!.groupe
        : groupes.first;
    return Selection(filiere: filiere, semestre: semestre, groupe: groupe);
  }

  void choisir({String? filiere, String? semestre, String? groupe}) {
    final actuelle = _selection;
    if (actuelle == null) return;
    // Changer de niveau réinitialise les choix qui en dépendent.
    _selection = _normaliser(
      Selection(
        filiere: filiere ?? actuelle.filiere,
        semestre: semestre ?? (filiere == null ? actuelle.semestre : ''),
        groupe:
            groupe ??
            (filiere == null && semestre == null ? actuelle.groupe : ''),
      ),
    );
    notifyListeners();
  }

  Future<void> validerSelection() =>
      _preferences.sauvegarderSelection(_selection!);

  Future<void> changerTheme({required bool sombre}) async {
    _themeSombre = sombre;
    notifyListeners();
    await _preferences.sauvegarderTheme(sombre: sombre);
  }
}
