import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/repositories.dart';
import 'stockage_planning.dart';

/// Repli pour le web et le bureau, où `sqflite` n'est pas disponible.
class StockagePlanningPreferences implements StockagePlanning {
  const StockagePlanningPreferences();

  String _cle(Selection selection) => 'planning:${selection.cle}';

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
  }
}
