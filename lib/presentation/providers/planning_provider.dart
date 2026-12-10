import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../../domain/entities/seance.dart';
import '../../domain/entities/selection.dart';
import '../../domain/regles/regles_planning.dart';
import '../../domain/repositories.dart';

class ConflitHoraire implements Exception {
  const ConflitHoraire(this.occupant);

  final Seance occupant;

  @override
  String toString() =>
      'créneau déjà occupé par « ${occupant.matiere} » (${occupant.horaire})';
}

/// État du planning ; les modifications passent par le dépôt persistant.
class PlanningProvider extends ChangeNotifier {
  PlanningProvider(this._depot);

  final PlanningRepository _depot;

  Selection? _selection;
  PlanningParJour _seances = {};
  bool _chargement = false;
  bool _horsLigne = false;
  Object? _erreur;
  DateTime? _derniereSynchronisation;
  int _demande = 0;

  Selection? get selection => _selection;
  PlanningParJour get seances => _seances;
  bool get chargement => _chargement;
  Object? get erreur => _erreur;
  DateTime? get derniereSynchronisation => _derniereSynchronisation;
  bool get horsLigne => _horsLigne;
  bool get actualisationAutomatiqueDisponible =>
      _depot.actualisationAutomatiqueDisponible;

  int get totalSeances =>
      _seances.values.fold(0, (total, liste) => total + liste.length);

  int get totalSallesModifiees =>
      _seances.values.expand((liste) => liste).where(salleModifiee).length;

  List<Seance> seancesPourDate(DateTime date) =>
      _seances[date.weekday - DateTime.monday] ?? const [];

  int? jourDe(Seance seance) {
    for (final journee in _seances.entries) {
      if (journee.value.any((s) => identical(s, seance))) return journee.key;
    }
    return null;
  }

  Future<void> charger(Selection selection) async {
    // Seule la réponse de la dernière demande est prise en compte.
    final demande = ++_demande;
    final memeSelection = _selection == selection;
    _selection = selection;
    if (!memeSelection) {
      _seances = {};
      _horsLigne = false;
      _derniereSynchronisation = null;
    }
    _chargement = true;
    _erreur = null;
    notifyListeners();
    try {
      final planning = await _depot.charger(selection);
      if (demande != _demande) return;
      _seances = planning;
      _horsLigne = _depot.derniereLectureHorsLigne;
    } catch (error) {
      if (demande != _demande) return;
      _erreur = error;
      _horsLigne = _depot.derniereLectureHorsLigne;
    }
    if (demande != _demande) return;
    try {
      final date = await _depot.derniereSynchronisation(selection);
      if (demande != _demande) return;
      _derniereSynchronisation = date;
    } catch (error, stackTrace) {
      if (demande != _demande) return;
      _derniereSynchronisation = null;
      developer.log(
        'Impossible de lire la date de synchronisation du planning.',
        name: 'PlanningProvider',
        error: error,
        stackTrace: stackTrace,
        level: 900,
      );
    }
    if (demande != _demande) return;
    _chargement = false;
    notifyListeners();
  }

  Future<void> ajouter(int jour, Seance seance) => _appliquer((planning) {
    _inserer(planning, jour, seance);
  });

  Future<void> modifier({
    required int ancienJour,
    required Seance ancienne,
    required int nouveauJour,
    required Seance nouvelle,
  }) => _appliquer((planning) {
    _retirer(planning, ancienJour, ancienne);
    // Les données importées contiennent des chevauchements : changer la salle
    // sans déplacer la séance doit rester possible.
    final deplacee =
        ancienJour != nouveauJour || ancienne.horaire != nouvelle.horaire;
    _inserer(planning, nouveauJour, nouvelle, verifier: deplacee);
  });

  Future<void> supprimer(int jour, Seance seance) => _appliquer((planning) {
    _retirer(planning, jour, seance);
  });

  Future<void> reinitialiser() async {
    final selection = _selection;
    if (selection == null) return;
    await _depot.reinitialiser(selection);
    await charger(selection);
  }

  void _inserer(
    PlanningParJour planning,
    int jour,
    Seance seance, {
    bool verifier = true,
  }) {
    final journee = planning.putIfAbsent(jour, () => []);
    final occupant = verifier ? seanceEnConflit(journee, seance.horaire) : null;
    if (occupant != null) throw ConflitHoraire(occupant);
    journee.add(seance);
  }

  void _retirer(PlanningParJour planning, int jour, Seance seance) {
    final journee = planning[jour];
    final index = journee?.indexWhere((s) => identical(s, seance)) ?? -1;
    if (index < 0) throw StateError('Cette séance n’existe plus.');
    journee!.removeAt(index);
  }

  Future<void> _appliquer(void Function(PlanningParJour) changement) async {
    final selection = _selection;
    if (selection == null || _chargement) {
      throw StateError('Le planning n’est pas encore chargé.');
    }
    final brouillon = copierPlanning(_seances);
    changement(brouillon);
    final resultat = copierPlanning(brouillon);
    // On enregistre d'abord : en cas d'échec, l'écran ne change pas.
    try {
      await _depot.enregistrer(selection, resultat);
    } on PlanningVersionConflict {
      if (selection == _selection) await charger(selection);
      rethrow;
    }
    if (selection != _selection) return;
    _seances = resultat;
    notifyListeners();
    if (_depot.actualisationAutomatiqueDisponible) {
      await charger(selection);
    }
  }
}
