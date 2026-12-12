import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/local.dart';
import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/repositories.dart';
import 'admin_repository.dart' show StockageAdministration;
import 'catalogue_stockage.dart';
import 'stockage_planning.dart';

/// Chemin du jeu de départ embarqué dans l'application.
const cheminJeuDeDepart = 'assets/data/seed.json';

/// Version du jeu de départ appliqué sur l'appareil.
const _cleVersion = 'jeu_de_depart_version';

/// Jeu de départ lu depuis `assets/data/seed.json`.
class JeuDeDepart {
  const JeuDeDepart({
    required this.version,
    required this.catalogue,
    required this.locaux,
    required this.plannings,
  });

  final int version;
  final PlanningCatalogue catalogue;
  final List<LocalSalle> locaux;

  /// Séances rangées par [Selection.cle], puis par jour, triées par heure.
  final Map<String, PlanningParJour> plannings;

  factory JeuDeDepart.depuisJson(String texte) {
    final racine = jsonDecode(texte);
    if (racine is! Map<String, dynamic> ||
        racine['version'] is! int ||
        racine['catalogue'] is! Map<String, dynamic> ||
        racine['locaux'] is! List ||
        racine['seances'] is! List) {
      throw const FormatException('Le jeu de départ est invalide.');
    }
    final PlanningCatalogue catalogue = {
      for (final filiere
          in (racine['catalogue'] as Map<String, dynamic>).entries)
        filiere.key: {
          for (final semestre
              in (filiere.value as Map<String, dynamic>).entries)
            semestre.key: List<String>.from(semestre.value as List),
        },
    };
    final locaux = [
      for (final local in racine['locaux'] as List)
        LocalSalle.fromMap(local as Map<String, Object?>),
    ];
    final plannings = <String, PlanningParJour>{};
    for (final brute in racine['seances'] as List) {
      final seance = Seance.fromMap(brute as Map<String, Object?>);
      final jour = seance.jour;
      if (jour == null) {
        throw const FormatException('Une séance du jeu de départ n’a pas de jour.');
      }
      final cle = Selection(
        filiere: seance.filiere,
        semestre: seance.semestre,
        groupe: seance.groupe,
      ).cle;
      plannings.putIfAbsent(cle, () => {}).putIfAbsent(jour, () => []).add(seance);
    }
    for (final planning in plannings.values) {
      for (final journee in planning.values) {
        journee.sort((a, b) => a.horaire.compareTo(b.horaire));
      }
    }
    return JeuDeDepart(
      version: racine['version'] as int,
      catalogue: catalogue,
      locaux: locaux,
      plannings: plannings,
    );
  }
}

/// Installe le jeu de départ sur l'appareil au premier lancement, ou quand
/// une nouvelle version est embarquée. Aucun réseau n'est nécessaire.
///
/// Retourne `true` si les données ont été (ré)écrites.
Future<bool> initialiserJeuDeDepartSiNecessaire({
  required CatalogueStockage catalogue,
  required StockagePlanning planning,
  required StockageAdministration administration,
  Future<String> Function()? lecteur,
  Future<int> Function()? lireVersion,
  Future<void> Function(int version)? ecrireVersion,
}) async {
  final lire = lireVersion ?? _lireVersionPreferences;
  final ecrire = ecrireVersion ?? _ecrireVersionPreferences;
  final jeu = JeuDeDepart.depuisJson(
    await (lecteur ?? () => rootBundle.loadString(cheminJeuDeDepart))(),
  );

  final catalogueVide = (await catalogue.lireCatalogue()).isEmpty;
  if (!catalogueVide && await lire() >= jeu.version) return false;

  for (final entree in jeu.plannings.entries) {
    await planning.ecrire(Selection.depuisCle(entree.key), entree.value);
  }
  await catalogue.ecrireCatalogue(jeu.catalogue);
  await administration.ecrireLocaux(jeu.locaux);
  await ecrire(jeu.version);
  return true;
}

Future<int> _lireVersionPreferences() async =>
    (await SharedPreferences.getInstance()).getInt(_cleVersion) ?? 0;

Future<void> _ecrireVersionPreferences(int version) async =>
    (await SharedPreferences.getInstance()).setInt(_cleVersion, version);
