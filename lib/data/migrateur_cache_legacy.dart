import 'dart:convert';
import 'dart:developer' as developer;

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/alerte.dart';
import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/regles/regles_rappels.dart';
import '../domain/repositories.dart';
import 'catalogue_stockage.dart';
import 'stockage_planning.dart';

class MigrateurCacheLegacy {
  const MigrateurCacheLegacy({
    required this.stockagePlanning,
    required this.stockageCatalogue,
    required this.preferences,
  });

  static const _cleSource = 'fso_oujda_app_v3';
  static const _cleMigration = 'fso_oujda_app_v3_migrated';

  final StockagePlanning stockagePlanning;
  final CatalogueStockage stockageCatalogue;
  final PreferencesRepository preferences;

  Future<void> executer() async {
    final stockage = await SharedPreferences.getInstance();
    if (stockage.getBool(_cleMigration) == true) return;
    final texte = stockage.getString(_cleSource);
    if (texte == null || texte.isEmpty) return;

    final ancien = _objet(jsonDecode(texte), 'cache');
    final seancesBrutes = ancien['localSessions'];
    if (seancesBrutes is! List || seancesBrutes.isEmpty) return;

    final salles = _chargerSalles(ancien['rooms']);
    final catalogue = <String, Map<String, List<String>>>{};
    final plannings = <Selection, PlanningParJour>{};
    final rappels = <String>{};

    for (final valeur in seancesBrutes) {
      final seanceAncienne = _objet(valeur, 'séance');
      if (seanceAncienne['status'] == 'cancelled') continue;
      final selection = Selection(
        filiere: _texte(seanceAncienne, 'filiere'),
        semestre: _texte(seanceAncienne, 'semestre'),
        groupe: _texte(seanceAncienne, 'groupe'),
      );
      final groupe = catalogue
          .putIfAbsent(selection.filiere, () => {})
          .putIfAbsent(selection.semestre, () => <String>[]);
      if (!groupe.contains(selection.groupe)) groupe.add(selection.groupe);

      final jour = _entier(seanceAncienne, 'dayIndex');
      if (jour < 0 || jour > 5) {
        throw const FormatException('Le jour d’une séance est invalide.');
      }
      final seance = _convertirSeance(seanceAncienne, selection, salles);
      plannings
          .putIfAbsent(selection, () => {})
          .putIfAbsent(jour, () => <Seance>[])
          .add(seance);
      if (seanceAncienne['reminderEnabled'] == true) {
        rappels.add(cleRappel(selection, jour, seance));
      }
    }

    if (catalogue.isEmpty) return;
    await stockageCatalogue.ecrireCatalogue(catalogue);
    for (final entree in plannings.entries) {
      await stockagePlanning.ecrire(entree.key, entree.value);
    }
    await _migrerReglages(ancien, catalogue, rappels);
    await _migrerAlertes(ancien);
    if (!await stockage.setBool(_cleMigration, true)) {
      throw StateError('Impossible de terminer la migration du cache.');
    }
    developer.log(
      'Cache historique migré : ${plannings.length} planning(s).',
      name: 'MigrateurCacheLegacy',
    );
  }

  Map<String, String> _chargerSalles(Object? valeur) {
    if (valeur is! List) return const {};
    return {
      for (final entree in valeur)
        if (entree is Map && entree['id'] is String && entree['name'] is String)
          entree['id'] as String: entree['name'] as String,
    };
  }

  Seance _convertirSeance(
    Map<String, dynamic> ancienne,
    Selection selection,
    Map<String, String> salles,
  ) {
    final id = _texte(ancienne, 'id');
    final jour = _entier(ancienne, 'dayIndex');
    final salle = _texte(ancienne, 'roomId');
    final ancienneSalleId = ancienne['previousRoomId'];
    return Seance(
      id: _identifiant(id),
      filiere: selection.filiere,
      semestre: selection.semestre,
      groupe: selection.groupe,
      type: switch (ancienne['type']) {
        'TD' => 'TD',
        'TP' => 'TP',
        _ => 'Cours',
      },
      matiere: _texte(ancienne, 'moduleFr'),
      enseignant: _texte(ancienne, 'teacher', valeurParDefaut: 'À définir'),
      horaire:
          '${_heure(ancienne['startHour'])} - ${_heure(ancienne['endHour'])}',
      salle: salles[salle] ?? salle,
      ancienneSalle: ancienneSalleId is String
          ? salles[ancienneSalleId] ?? ancienneSalleId
          : null,
      jour: jour,
    );
  }

  Future<void> _migrerReglages(
    Map<String, dynamic> ancien,
    PlanningCatalogue catalogue,
    Set<String> rappels,
  ) async {
    final prefs = ancien['prefs'];
    if (prefs is! Map<String, dynamic>) return;
    final selection = Selection(
      filiere: _texte(prefs, 'filiere', valeurParDefaut: ''),
      semestre: _texte(prefs, 'semestre', valeurParDefaut: ''),
      groupe: _texte(prefs, 'groupe', valeurParDefaut: ''),
    );
    if (catalogue[selection.filiere]?[selection.semestre]?.contains(
          selection.groupe,
        ) ??
        false) {
      await preferences.sauvegarderSelection(selection);
      await preferences.sauvegarderProfilMemorise(
        prefs['rememberProfile'] == true,
      );
    }
    final theme = switch (prefs['theme']) {
      'light' => ThemePreference.clair,
      'dark' => ThemePreference.sombre,
      'auto' => ThemePreference.automatique,
      _ => null,
    };
    if (theme != null) {
      await preferences.sauvegarderPreferenceTheme(theme);
    }
    final minutes = prefs['reminderMinutes'];
    if (minutes is num && dureesRappelMinutes.contains(minutes.toInt())) {
      await preferences.sauvegarderRappelMinutes(minutes.toInt());
    }
    await preferences.sauvegarderRappels(rappels);
  }

  Future<void> _migrerAlertes(Map<String, dynamic> ancien) async {
    final anciennes = ancien['alerts'];
    if (anciennes is! List) return;
    final annee = _annee(ancien['lastSyncAt']);
    final alertes = <Alerte>[];
    for (final valeur in anciennes) {
      final alerte = _objet(valeur, 'alerte');
      final date = _dateAlerte(alerte['timestamp'], annee);
      if (date == null) continue;
      alertes.add(
        Alerte(
          titre: _texte(alerte, 'titleFr', valeurParDefaut: 'Information'),
          detail: _texte(alerte, 'detailFr', valeurParDefaut: ''),
          date: date,
          lue: alerte['read'] == true,
        ),
      );
    }
    await preferences.sauvegarderAlertes(alertes);
  }

  int _annee(Object? valeur) {
    if (valeur is String) {
      final match = RegExp(r'^\d{2}/\d{2}/(\d{4})').firstMatch(valeur);
      final annee = int.tryParse(match?.group(1) ?? '');
      if (annee != null) return annee;
    }
    return DateTime.now().year;
  }

  DateTime? _dateAlerte(Object? valeur, int annee) {
    if (valeur is! String) return null;
    final iso = DateTime.tryParse(valeur);
    if (iso != null) return iso;
    final match = RegExp(r'^(\d{2})/(\d{2}) · (\d{2}):(\d{2})$')
        .firstMatch(valeur);
    if (match == null) return null;
    return DateTime(
      annee,
      int.parse(match.group(2)!),
      int.parse(match.group(1)!),
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
    );
  }

  String _heure(Object? valeur) {
    if (valeur is! num || !valeur.toDouble().isFinite) {
      throw const FormatException('Un horaire du cache est invalide.');
    }
    final minutes = (valeur.toDouble() * 60).round();
    if (minutes < 0 || minutes > 24 * 60) {
      throw const FormatException('Un horaire du cache est hors limites.');
    }
    return '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
        '${(minutes % 60).toString().padLeft(2, '0')}';
  }

  int _identifiant(String valeur) {
    var hash = 0x811c9dc5;
    for (final unite in valeur.codeUnits) {
      hash = ((hash ^ unite) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  int _entier(Map<String, dynamic> objet, String cle) {
    final valeur = objet[cle];
    if (valeur is! num) {
      throw FormatException('Le champ $cle du cache est invalide.');
    }
    return valeur.toInt();
  }

  String _texte(
    Map<String, dynamic> objet,
    String cle, {
    String? valeurParDefaut,
  }) {
    final valeur = objet[cle];
    if (valeur is String && valeur.isNotEmpty) return valeur;
    if (valeurParDefaut != null) return valeurParDefaut;
    throw FormatException('Le champ $cle du cache est invalide.');
  }

  Map<String, dynamic> _objet(Object? valeur, String nom) {
    if (valeur is Map<String, dynamic>) return valeur;
    throw FormatException('L’objet $nom du cache est invalide.');
  }
}
