import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/local.dart';
import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/repositories.dart';
import 'catalogue_stockage.dart';
import 'stockage_planning.dart';

/// Rangement des données d'administration : locaux et journal d'audit.
abstract interface class StockageAdministration {
  Future<List<LocalSalle>> lireLocaux();
  Future<void> ecrireLocaux(List<LocalSalle> locaux);
  Future<List<EntreeJournal>> lireJournal();
  Future<void> ecrireJournal(List<EntreeJournal> journal);
}

/// Console d'administration — implémentation du contrat [GestionAcademique]
/// (fiche §4 écran 8) : catalogue, clonage, locaux, journal d'audit et
/// sauvegarde JSON complète, 100 % locaux.
class AdminRepository implements GestionAcademique {
  AdminRepository({
    required CatalogueStockage catalogue,
    required StockagePlanning stockagePlanning,
    required StockageAdministration administration,
    required Future<List<Selection>> Function() listerPlannings,
  }) : _catalogue = catalogue,
       _stockagePlanning = stockagePlanning,
       _administration = administration,
       _listerPlannings = listerPlannings;

  final CatalogueStockage _catalogue;
  final StockagePlanning _stockagePlanning;
  final StockageAdministration _administration;
  final Future<List<Selection>> Function() _listerPlannings;

  // ─── Catalogue ────────────────────────────────────────────────────────

  @override
  Future<PlanningCatalogue> lireCatalogue() => _catalogue.lireCatalogue();

  @override
  Future<void> enregistrerCatalogue(PlanningCatalogue catalogue) =>
      _catalogue.ecrireCatalogue(catalogue);

  @override
  Future<void> ajouterSemestre(String filiere, String semestre) async {
    final catalogue = await _catalogue.lireCatalogue();
    final semestres = catalogue.putIfAbsent(filiere, () => {});
    if (!semestres.containsKey(semestre)) semestres[semestre] = ['G1'];
    await _catalogue.ecrireCatalogue(catalogue);
    await journaliser('Ajout semestre', '$filiere · $semestre');
  }

  @override
  Future<void> supprimerSemestre(String filiere, String semestre) async {
    final catalogue = await _catalogue.lireCatalogue();
    catalogue[filiere]?.remove(semestre);
    await _catalogue.ecrireCatalogue(catalogue);
    await journaliser('Suppression semestre', '$filiere · $semestre');
  }

  @override
  Future<void> ajouterGroupe(
    String filiere,
    String semestre,
    String groupe,
  ) async {
    final catalogue = await _catalogue.lireCatalogue();
    final groupes = catalogue[filiere]?[semestre];
    if (groupes == null) {
      throw StateError('Ce semestre n’existe pas pour cette filière.');
    }
    if (!groupes.contains(groupe)) groupes.add(groupe);
    groupes.sort();
    await _catalogue.ecrireCatalogue(catalogue);
    await journaliser('Ajout groupe', '$filiere · $semestre · $groupe');
  }

  @override
  Future<void> supprimerGroupe(
    String filiere,
    String semestre,
    String groupe,
  ) async {
    final catalogue = await _catalogue.lireCatalogue();
    catalogue[filiere]?[semestre]?.remove(groupe);
    await _catalogue.ecrireCatalogue(catalogue);
    await journaliser('Suppression groupe', '$filiere · $semestre · $groupe');
  }

  // ─── Clonage ──────────────────────────────────────────────────────────

  @override
  Future<void> clonerEmploiDuTemps(Selection source, Selection cible) async {
    final planning = await _stockagePlanning.lire(source);
    if (planning == null) {
      throw StateError('Le planning source est vide : rien à cloner.');
    }
    final copie = {
      for (final journee in planning.entries)
        journee.key: [
          for (final seance in journee.value)
            seance.copyWith(
              id: null,
              filiere: cible.filiere,
              semestre: cible.semestre,
              groupe: cible.groupe,
            ),
        ],
    };
    await _stockagePlanning.ecrire(cible, copie);
    await journaliser(
      'Clonage',
      '${source.cle} → ${cible.cle}',
    );
  }

  // ─── Plannings ────────────────────────────────────────────────────────

  @override
  Future<List<Selection>> listerPlannings() => _listerPlannings();

  @override
  Future<PlanningParJour> lirePlanning(Selection selection) async =>
      await _stockagePlanning.lire(selection) ?? {};

  @override
  Future<void> enregistrerPlanning(
    Selection selection,
    PlanningParJour planning,
  ) => _stockagePlanning.ecrire(selection, planning);

  // ─── Locaux ───────────────────────────────────────────────────────────

  @override
  Future<List<LocalSalle>> listerLocaux() => _administration.lireLocaux();

  @override
  Future<void> ajouterLocal(LocalSalle local) async {
    final locaux = await _administration.lireLocaux();
    locaux.add(LocalSalle(
      nom: local.nom,
      batiment: local.batiment,
      etage: local.etage,
      capacite: local.capacite,
      bloc: local.bloc,
    ));
    await _administration.ecrireLocaux(locaux);
    await journaliser('Ajout local', '${local.nom} (${local.batiment})');
  }

  @override
  Future<void> supprimerLocal(LocalSalle local) async {
    final locaux = await _administration.lireLocaux()
      ..removeWhere((present) => present.nom == local.nom);
    await _administration.ecrireLocaux(locaux);
    await journaliser('Suppression local', local.nom);
  }

  // ─── Journal d'audit ──────────────────────────────────────────────────

  @override
  Future<void> journaliser(String action, String cible) async {
    final journal = await _administration.lireJournal()
      ..insert(0, EntreeJournal(action: action, cible: cible, date: DateTime.now()));
    await _administration.ecrireJournal(journal.take(100).toList());
  }

  @override
  Future<List<EntreeJournal>> chargerJournal() =>
      _administration.lireJournal();

  // ─── Sauvegarde JSON complète ─────────────────────────────────────────

  @override
  Future<String> exporterJson() async {
    final plannings = <String, Object?>{};
    for (final selection in await _listerPlannings()) {
      final planning = await _stockagePlanning.lire(selection);
      plannings[selection.cle] = {
        for (final journee in planning?.entries ?? {}.entries)
          '${journee.key}': [
            for (final seance in journee.value) seance.toMap(),
          ],
      };
    }
    return jsonEncode({
      'version': 1,
      'date': DateTime.now().toIso8601String(),
      'catalogue': await _catalogue.lireCatalogue(),
      'plannings': plannings,
      'locaux': [
        for (final local in await _administration.lireLocaux()) local.toMap(),
      ],
      'journal': [
        for (final entree in await _administration.lireJournal()) entree.toMap(),
      ],
    });
  }

  @override
  Future<void> importerJson(String sauvegarde) async {
    final decode = jsonDecode(sauvegarde) as Map<String, dynamic>;
    final catalogueDecode = decode['catalogue'];
    if (catalogueDecode is Map<String, dynamic>) {
      final catalogue = <String, Map<String, List<String>>>{};
      for (final filiere in catalogueDecode.entries) {
        final semestres = <String, List<String>>{};
        for (final semestre in (filiere.value as Map<String, dynamic>).entries) {
          semestres[semestre.key] = [
            for (final groupe in semestre.value as List<dynamic>)
              groupe as String,
          ];
        }
        catalogue[filiere.key] = semestres;
      }
      await _catalogue.ecrireCatalogue(catalogue);
    }

    final planningsDecode = decode['plannings'];
    if (planningsDecode is Map<String, dynamic>) {
      for (final cle in planningsDecode.entries) {
        final selection = Selection.depuisCle(cle.key);
        final jours = <int, List<Seance>>{};
        for (final journee in (cle.value as Map<String, dynamic>).entries) {
          jours[int.parse(journee.key)] = [
            for (final seance in journee.value as List<dynamic>)
              Seance.fromMap(seance as Map<String, dynamic>),
          ];
        }
        await _stockagePlanning.ecrire(selection, jours);
      }
    }

    final locauxDecode = decode['locaux'];
    if (locauxDecode is List<dynamic>) {
      await _administration.ecrireLocaux([
        for (final local in locauxDecode)
          LocalSalle.fromMap(local as Map<String, dynamic>),
      ]);
    }

    final journalDecode = decode['journal'];
    if (journalDecode is List<dynamic>) {
      await _administration.ecrireJournal([
        for (final entree in journalDecode)
          EntreeJournal.fromMap(entree as Map<String, dynamic>),
      ]);
    }
    await journaliser('Import sauvegarde', 'JSON');
  }
}

/// Locaux et journal en SharedPreferences : repli bureau/web et tests.
class AdministrationPreferences implements StockageAdministration {
  const AdministrationPreferences();

  Future<SharedPreferences> get _stockage => SharedPreferences.getInstance();

  @override
  Future<List<LocalSalle>> lireLocaux() async {
    final texte = (await _stockage).getString('adminLocaux');
    if (texte == null) return const [];
    return [
      for (final local in jsonDecode(texte) as List<dynamic>)
        LocalSalle.fromMap(local as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> ecrireLocaux(List<LocalSalle> locaux) async {
    if (!await (await _stockage).setString(
      'adminLocaux',
      jsonEncode([for (final local in locaux) local.toMap()]),
    )) {
      throw StateError('Écriture des locaux refusée.');
    }
  }

  @override
  Future<List<EntreeJournal>> lireJournal() async {
    final texte = (await _stockage).getString('adminJournal');
    if (texte == null) return const [];
    return [
      for (final entree in jsonDecode(texte) as List<dynamic>)
        EntreeJournal.fromMap(entree as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> ecrireJournal(List<EntreeJournal> journal) async {
    if (!await (await _stockage).setString(
      'adminJournal',
      jsonEncode([for (final entree in journal) entree.toMap()]),
    )) {
      throw StateError('Écriture du journal refusée.');
    }
  }
}
