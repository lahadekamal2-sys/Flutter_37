import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../../domain/entities/alerte.dart';
import '../../domain/entities/seance.dart';
import '../../domain/entities/selection.dart';
import '../../domain/regles/regles_planning.dart';
import '../../domain/regles/regles_rappels.dart';
import '../../domain/repositories.dart';

/// Rappels programmés, alertes et historique.
class RappelsProvider extends ChangeNotifier {
  RappelsProvider({
    required this._preferences,
    required ServiceNotifications notifications,
    DateTime Function()? horloge,
  }) : _service = notifications,
       _horloge = horloge ?? DateTime.now;

  static const idTest = 999999999;
  static const _tailleHistorique = 50;

  final PreferencesRepository _preferences;
  final ServiceNotifications _service;
  final DateTime Function() _horloge;

  Set<String> _rappels = {};
  List<Alerte> _alertes = [];
  bool _actives = false;
  int _rappelMinutes = 15;
  Future<void>? _lecture;
  Object? _erreur;

  bool get disponible => _service.disponible;
  bool get actives => _actives;
  Object? get erreur => _erreur;
  int get rappelMinutes => _rappelMinutes;
  int get nombreRappels => _rappels.length;
  int get nombreAlertesNonLues =>
      _alertes.where((alerte) => !alerte.lue).length;

  /// Les plus récentes en premier.
  List<Alerte> get alertes => List.unmodifiable(_alertes);

  Future<void> charger() async {
    try {
      await (_lecture ??= _lire());
    } catch (error, stackTrace) {
      _lecture = null;
      _erreur = error;
      notifyListeners();
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> _lire() async {
    final reglages = await _preferences.chargerReglages();
    _actives = reglages.notificationsActives ?? false;
    _rappelMinutes = dureesRappelMinutes.contains(reglages.rappelMinutes)
        ? reglages.rappelMinutes
        : 15;
    _rappels = await _preferences.chargerRappels();
    _alertes = await _preferences.chargerAlertes();
    _erreur = null;
    notifyListeners();
  }

  bool estActif(Selection selection, int jour, Seance seance) =>
      !seance.estimee && _rappels.contains(cleRappel(selection, jour, seance));

  Future<void> basculer({
    required Selection selection,
    required int jour,
    required Seance seance,
    required bool actif,
  }) async {
    await charger();
    if (actif && seance.estimee) {
      throw const RappelImpossible(
        'Confirmez cette séance avant d’activer un rappel.',
      );
    }
    final cle = cleRappel(selection, jour, seance);
    if (actif) {
      if (_rappels.contains(cle)) return;
      await _verifierEnvoiPossible();
      await _programmer(cle, jour, seance);
      final rappelsMisAJour = Set<String>.of(_rappels)..add(cle);
      try {
        await _preferences.sauvegarderRappels(rappelsMisAJour);
        await _ajouterAlerte(
          'Rappel activé',
          '${seance.matiere} · ${joursSemaine[jour]} '
              '${formaterHoraire(seance.horaire)}',
        );
      } catch (error, stackTrace) {
        await _journaliserEchecCompensation(
          'Impossible de restaurer les rappels après un échec de sauvegarde.',
          () => _preferences.sauvegarderRappels(_rappels),
        );
        await _journaliserEchecCompensation(
          'Impossible d’annuler le rappel après un échec de sauvegarde.',
          () => _annuler(cle),
        );
        Error.throwWithStackTrace(error, stackTrace);
      }
      _rappels = rappelsMisAJour;
    } else {
      if (!_rappels.contains(cle)) return;
      await _annuler(cle);
      final rappelsMisAJour = Set<String>.of(_rappels)..remove(cle);
      try {
        await _preferences.sauvegarderRappels(rappelsMisAJour);
      } catch (error, stackTrace) {
        if (_actives && disponible) {
          await _journaliserEchecCompensation(
            'Impossible de reprogrammer un rappel après un échec de sauvegarde.',
            () => _programmer(cle, jour, seance),
          );
        }
        Error.throwWithStackTrace(error, stackTrace);
      }
      _rappels = rappelsMisAJour;
    }
    notifyListeners();
  }

  /// Reprogramme les rappels d'un planning et oublie ceux des séances
  /// supprimées. À appeler après chaque chargement ou modification.
  Future<void> synchroniser(
    Selection selection,
    Map<int, List<Seance>> planning,
  ) async {
    await charger();
    final presentes = {
      for (final journee in planning.entries)
        for (final seance in journee.value)
          cleRappel(selection, journee.key, seance): (journee.key, seance),
    };
    final concernes = _rappels
        .where((cle) => cle.startsWith('${selection.cle}|'))
        .toList();
    final aReprogrammer = concernes.any((cle) {
      final seance = presentes[cle]?.$2;
      return seance != null && !seance.estimee && !seance.annulee;
    });
    if (_actives && disponible && aReprogrammer) {
      await _verifierPermission();
    }
    for (final cle in concernes) {
      await _annuler(cle);
      final trouvee = presentes[cle];
      if (trouvee == null || trouvee.$2.estimee) {
        _rappels.remove(cle);
      } else if (_actives && !trouvee.$2.annulee) {
        // Une séance annulée ne déclenche plus de rappel.
        await _programmer(cle, trouvee.$1, trouvee.$2);
      } else if (trouvee.$2.annulee) {
        _rappels.remove(cle);
      }
    }
    await _preferences.sauvegarderRappels(_rappels);
    notifyListeners();
  }

  /// Garde le rappel d'une séance modifiée et signale un changement de salle.
  Future<void> suivreModification({
    required Selection selection,
    required int ancienJour,
    required Seance ancienne,
    required int nouveauJour,
    required Seance nouvelle,
  }) async {
    await charger();
    if (ancienne.estimee || nouvelle.estimee) {
      final ancienneCle = cleRappel(selection, ancienJour, ancienne);
      if (_rappels.contains(ancienneCle)) {
        await _annuler(ancienneCle);
        _rappels.remove(ancienneCle);
        await _preferences.sauvegarderRappels(_rappels);
        notifyListeners();
      }
      return;
    }
    final ancienneCle = cleRappel(selection, ancienJour, ancienne);
    if (_rappels.contains(ancienneCle)) {
      await _annuler(ancienneCle);
      final nouvelleCle = cleRappel(selection, nouveauJour, nouvelle);
      _rappels
        ..remove(ancienneCle)
        ..add(nouvelleCle);
      // Les notifications déjà programmées contiennent l'ancienne salle.
      // Les recréer garantit que les prochaines affichent la salle actuelle.
      if (_actives && !nouvelle.annulee) {
        await _programmer(nouvelleCle, nouveauJour, nouvelle);
      }
      await _preferences.sauvegarderRappels(_rappels);
      notifyListeners();
    }
    if (ancienne.salle != nouvelle.salle) {
      final titre = 'Changement de salle';
      final texte =
          '${nouvelle.matiere} (${selection.groupe}), '
          '${joursSemaine[nouveauJour]} '
          '${formaterHoraire(nouvelle.horaire)} : '
          '${ancienne.salle} → ${nouvelle.salle}';
      final derniereAlerteIdentique = _alertes.any(
        (alerte) =>
            alerte.titre == titre &&
            alerte.detail == texte &&
            _horloge().difference(alerte.date).inSeconds.abs() <= 60,
      );
      if (!derniereAlerteIdentique) {
        await _ajouterAlerte(
          titre,
          texte,
          type: TypeAlerte.salle,
          jour: nouveauJour,
          horaire: nouvelle.horaire,
          matiere: nouvelle.matiere,
        );
        notifyListeners();
        if (disponible && await _service.demanderPermission()) {
          await _service.afficher(
            id: idNotification(cleRappel(selection, nouveauJour, nouvelle), 9),
            titre: titre,
            texte: texte,
          );
        }
      }
    }
  }

  /// Compare l'ancien et le nouveau planning puis génère automatiquement les
  /// alertes : changement de salle, annulation, rétablissement (fiche §5).
  Future<void> enregistrerModifications({
    required Selection selection,
    required PlanningParJour ancien,
    required PlanningParJour nouveau,
  }) async {
    await charger();
    for (final modification in detecterModifications(ancien, nouveau)) {
      if (modification.ancienne.estimee || modification.nouvelle.estimee) {
        await suivreModification(
          selection: selection,
          ancienJour: modification.ancienJour,
          ancienne: modification.ancienne,
          nouveauJour: modification.nouveauJour,
          nouvelle: modification.nouvelle,
        );
        continue;
      }
      switch (modification) {
        case SalleChangee():
          await suivreModification(
            selection: selection,
            ancienJour: modification.ancienJour,
            ancienne: modification.ancienne,
            nouveauJour: modification.nouveauJour,
            nouvelle: modification.nouvelle,
          );
        case AnnulationSeance():
          await _signalerEvenement(
            selection,
            modification.nouveauJour,
            modification.nouvelle,
            titre: 'Séance annulée',
            type: TypeAlerte.annulation,
            texte:
                '${modification.nouvelle.matiere} '
                '(${selection.groupe}), '
                '${joursSemaine[modification.nouveauJour]} '
                '${formaterHoraire(modification.nouvelle.horaire)} : '
                'cette séance a été marquée comme annulée.',
            supprimerRappel: true,
          );
        case RetablissementSeance():
          await _signalerEvenement(
            selection,
            modification.nouveauJour,
            modification.nouvelle,
            titre: 'Séance rétablie',
            type: TypeAlerte.retablissement,
            texte:
                '${modification.nouvelle.matiere} '
                '(${selection.groupe}), '
                '${joursSemaine[modification.nouveauJour]} '
                '${formaterHoraire(modification.nouvelle.horaire)} : '
                'la séance est de nouveau programmée.',
            reprogrammerRappel: true,
          );
      }
    }
  }

  /// Publie une alerte typée, l'affiche et met à jour les rappels si besoin.
  Future<void> _signalerEvenement(
    Selection selection,
    int jour,
    Seance seance, {
    required String titre,
    required TypeAlerte type,
    required String texte,
    bool supprimerRappel = false,
    bool reprogrammerRappel = false,
  }) async {
    if (seance.estimee) return;
    if (seance.estimee) {
      if (supprimerRappel) {
        final cle = cleRappel(selection, jour, seance);
        if (_rappels.contains(cle)) {
          await _annuler(cle);
          _rappels.remove(cle);
          await _preferences.sauvegarderRappels(_rappels);
          notifyListeners();
        }
      }
      return;
    }
    final cle = cleRappel(selection, jour, seance);
    if (supprimerRappel && _rappels.contains(cle)) {
      await _annuler(cle);
      _rappels.remove(cle);
      await _preferences.sauvegarderRappels(_rappels);
      notifyListeners();
    }
    if (reprogrammerRappel &&
        _actives &&
        disponible &&
        !_rappels.contains(cle)) {
      try {
        await _programmer(cle, jour, seance);
        _rappels.add(cle);
        await _preferences.sauvegarderRappels(_rappels);
        notifyListeners();
      } catch (_) {
        // Impossible de programmer : pas bloquant pour l'alerte.
      }
    }
    await _ajouterAlerte(
      titre,
      texte,
      type: type,
      jour: jour,
      horaire: seance.horaire,
      matiere: seance.matiere,
    );
    notifyListeners();
    if (_actives && disponible && await _service.demanderPermission()) {
      await _service.afficher(
        id: idNotification('$type|$cle', 9),
        titre: titre,
        texte: texte,
      );
    }
  }

  /// Publie une annonce officielle vers le centre d'alertes (fiche §4 —
  /// écran 8, onglet Système).
  Future<void> publierAnnonce(String titre, String texte) async {
    await charger();
    await _ajouterAlerte(titre, texte, type: TypeAlerte.annonce);
    notifyListeners();
    if (disponible && await _service.demanderPermission()) {
      await _service.afficher(
        id: idNotification('annonce|$titre|${_horloge()}', 9),
        titre: titre,
        texte: texte,
      );
    }
  }

  Future<void> definirActives(bool actives) async {
    await charger();
    if (actives) await _verifierPermission();
    await _preferences.sauvegarderNotificationsActives(actives);
    _actives = actives;
    notifyListeners();
    if (!actives) await _service.annulerTout();
  }

  /// Modifie l'avance des rappels ; la synchronisation suivante les reprogramme.
  Future<void> definirAvanceMinutes(int minutes) async {
    await charger();
    avanceRappelPour(minutes);
    if (_rappelMinutes == minutes) return;
    await _preferences.sauvegarderRappelMinutes(minutes);
    _rappelMinutes = minutes;
    notifyListeners();
  }

  /// Envoie immédiatement une notification pour vérifier l'autorisation.
  Future<void> envoyerTest() async {
    await charger();
    await _verifierEnvoiPossible();
    await _service.afficher(
      id: idTest,
      titre: 'Test des notifications',
      texte: 'Les notifications de l’emploi du temps fonctionnent.',
    );
    await _ajouterAlerte('Test envoyé', 'Notification de test affichée.');
    notifyListeners();
  }

  Future<void> viderHistorique() async {
    await charger();
    await _preferences.sauvegarderAlertes(const []);
    _alertes = [];
    notifyListeners();
  }

  Future<void> marquerToutesLues() async {
    await charger();
    if (nombreAlertesNonLues == 0) return;
    final alertesLues = _alertes
        .map((alerte) => alerte.copyWith(lue: true))
        .toList();
    await _preferences.sauvegarderAlertes(alertesLues);
    _alertes = alertesLues;
    notifyListeners();
  }

  /// Marque une alerte précise comme lue (clic sur une ligne, fiche §4 —
  /// écran 5) et la persiste.
  Future<void> marquerLue(Alerte alerte) async {
    await charger();
    final index = _alertes.indexOf(alerte);
    if (index < 0 || _alertes[index].lue) return;
    final alertes = [
      for (var position = 0; position < _alertes.length; position++)
        position == index
            ? _alertes[position].copyWith(lue: true)
            : _alertes[position],
    ];
    await _preferences.sauvegarderAlertes(alertes);
    _alertes = alertes;
    notifyListeners();
  }

  Future<void> _verifierEnvoiPossible() async {
    if (!_actives) {
      throw const RappelImpossible(
        'Activez d’abord les notifications dans les paramètres.',
      );
    }
    await _verifierPermission();
  }

  Future<void> _verifierPermission() async {
    if (!disponible) {
      throw const RappelImpossible(
        'Les rappels nécessitent un téléphone Android ou iOS.',
      );
    }
    if (!await _service.demanderPermission()) {
      throw const RappelImpossible(
        'Autorisez les notifications dans les réglages du téléphone.',
      );
    }
  }

  Future<void> _programmer(String cle, int jour, Seance seance) async {
    if (seance.estimee) {
      throw const RappelImpossible(
        'Confirmez cette séance avant d’activer un rappel.',
      );
    }
    final dates = prochainsRappels(
      jour: jour,
      horaire: seance.horaire,
      maintenant: _horloge(),
      avanceMinutes: _rappelMinutes,
    );
    if (dates.isEmpty) {
      throw const RappelImpossible(
        'Impossible de programmer un rappel pour cet horaire.',
      );
    }
    try {
      for (var semaine = 0; semaine < dates.length; semaine++) {
        await _service.programmer(
          id: idNotification(cle, semaine),
          titre: 'Dans $_rappelMinutes min : ${seance.matiere}',
          // La salle est celle connue au moment de la programmation ; la liste
          // est renouvelée après chaque modification.
          texte:
              '${seance.type} · ${formaterHoraire(seance.horaire)} · '
              '${seance.salle}',
          quand: dates[semaine],
        );
      }
    } catch (error, stackTrace) {
      for (var semaine = 0; semaine < semainesProgrammees; semaine++) {
        try {
          await _service.annuler(idNotification(cle, semaine));
        } catch (cleanupError, cleanupStackTrace) {
          developer.log(
            'Impossible de nettoyer un rappel partiellement programmé.',
            name: 'RappelsProvider',
            error: cleanupError,
            stackTrace: cleanupStackTrace,
            level: 900,
          );
        }
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> _annuler(String cle) async {
    for (var semaine = 0; semaine < semainesProgrammees; semaine++) {
      await _service.annuler(idNotification(cle, semaine));
    }
  }

  Future<void> _ajouterAlerte(
    String titre,
    String detail, {
    TypeAlerte type = TypeAlerte.rappel,
    int? jour,
    String? horaire,
    String? matiere,
  }) async {
    final alertes = [
      Alerte(
        titre: titre,
        detail: detail,
        date: _horloge(),
        type: type,
        jour: jour,
        horaire: horaire,
        matiere: matiere,
      ),
      ..._alertes,
    ].take(_tailleHistorique).toList();
    await _preferences.sauvegarderAlertes(alertes);
    _alertes = alertes;
  }

  Future<void> _journaliserEchecCompensation(
    String message,
    Future<void> Function() compensation,
  ) async {
    try {
      await compensation();
    } catch (error, stackTrace) {
      developer.log(
        message,
        name: 'RappelsProvider',
        error: error,
        stackTrace: stackTrace,
        level: 900,
      );
    }
  }
}

class RappelImpossible implements Exception {
  const RappelImpossible(this.message);

  final String message;

  @override
  String toString() => message;
}
