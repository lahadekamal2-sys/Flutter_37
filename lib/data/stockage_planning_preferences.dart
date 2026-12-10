import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/repositories.dart';
import 'catalogue_stockage.dart';
import 'stockage_planning.dart';

/// Repli pour le web et le bureau, où `sqflite` n'est pas disponible.
class StockagePlanningPreferences
    implements
        StockagePlanning,
        CatalogueStockage,
        StockagePlanningGlobal {
  const StockagePlanningPreferences();

  static const _cleCatalogue = 'catalogue_planning_cache';

  String _cle(Selection selection) => 'planning:${selection.cle}';
  String _cleDate(Selection selection) => 'planning_synced_at:${selection.cle}';

  @override
  Future<PlanningParJour?> lire(Selection selection) async {
    final preferences = await SharedPreferences.getInstance();
    final texte = preferences.getString(_cle(selection));
    if (texte == null) return null;
    final brut = jsonDecode(texte) as Map<String, dynamic>;
    return {
      for (final journee in brut.entries)
        int.parse(journee.key): [
          for (final seance in journee.value as List<dynamic>)
            Seance.fromMap(seance as Map<String, dynamic>),
        ],
    };
  }

  @override
  Future<void> ecrire(Selection selection, PlanningParJour planning) async {
    final preferences = await SharedPreferences.getInstance();
    final ecrit = await preferences.setString(
      _cle(selection),
      jsonEncode({
        for (final journee in planning.entries)
          '${journee.key}': [for (final s in journee.value) s.toMap()],
      }),
    );
    if (!ecrit) throw StateError('Écriture locale refusée');
  }

  @override
  Future<void> effacer(Selection selection) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_cle(selection));
    await preferences.remove(_cleDate(selection));
  }

  @override
  Future<DateTime?> lireDateSynchronisation(Selection selection) async {
    final preferences = await SharedPreferences.getInstance();
    final valeur = preferences.getString(_cleDate(selection));
    return valeur == null ? null : DateTime.tryParse(valeur)?.toUtc();
  }

  @override
  Future<void> enregistrerDateSynchronisation(
    Selection selection,
    DateTime date,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final enregistre = await preferences.setString(
      _cleDate(selection),
      date.toUtc().toIso8601String(),
    );
    if (!enregistre) {
      throw StateError('Écriture de la date de synchronisation refusée');
    }
  }

  @override
  Future<PlanningCatalogue> lireCatalogue() async {
    final preferences = await SharedPreferences.getInstance();
    final valeur = preferences.getString(_cleCatalogue);
    if (valeur == null) return {};
    final decode = jsonDecode(valeur);
    if (decode is! Map<String, dynamic>) {
      throw const FormatException('Le catalogue local est invalide.');
    }
    final catalogue = <String, Map<String, List<String>>>{};
    for (final filiere in decode.entries) {
      if (filiere.value is! Map<String, dynamic>) {
        throw const FormatException('Les semestres locaux sont invalides.');
      }
      final semestres = filiere.value as Map<String, dynamic>;
      catalogue[filiere.key] = {};
      for (final semestre in semestres.entries) {
        final groupes = semestre.value;
        if (groupes is! List || groupes.any((groupe) => groupe is! String)) {
          throw const FormatException('Les groupes locaux sont invalides.');
        }
        catalogue[filiere.key]![semestre.key] = groupes.cast<String>();
      }
    }
    return catalogue;
  }

  @override
  Future<void> ecrireCatalogue(PlanningCatalogue catalogue) async {
    final preferences = await SharedPreferences.getInstance();
    final valeur = jsonEncode(catalogue);
    if (!await preferences.setString(_cleCatalogue, valeur)) {
      throw StateError('Écriture du catalogue local refusée.');
    }
  }

  @override
  Future<List<Selection>> listerPlannings() async {
    final preferences = await SharedPreferences.getInstance();
    final cles = preferences
        .getKeys()
        .where((cle) => cle.startsWith('planning:'))
        .toList()
      ..sort();
    final selections = <Selection>[];
    for (final cle in cles) {
      try {
        selections.add(Selection.depuisCle(cle.substring('planning:'.length)));
      } on FormatException {
        // Clé illisible : ignorée.
      }
    }
    return selections;
  }
}
