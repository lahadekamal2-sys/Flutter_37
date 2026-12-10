import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/repositories.dart';

/// Verrouillage temporaire après échecs répétés.
class AdminBloque implements Exception {
  const AdminBloque(this.secondesRestantes);

  final int secondesRestantes;

  @override
  String toString() =>
      'Console verrouillée : réessayez dans $secondesRestantes s.';
}

enum ResultatVerification { reussi, echec, bloque }

/// Code d'administration — fiche §4 écran 8 : aucun mot de passe codé en
/// dur, configuration locale à la première ouverture (4 caractères minimum),
/// vérification SHA-256 salée, blocage temporaire après échecs répétés.
class AdminCodeSecurise implements AdminAuthorizer {
  AdminCodeSecurise({DateTime Function()? horloge})
    : _horloge = horloge ?? DateTime.now;

  final DateTime Function() _horloge;

  static const _cleEmpreinte = 'adminEmpreinte';
  static const _cleSel = 'adminSel';
  static const _cleEchecs = 'adminEchecs';
  static const _cleBlocage = 'adminBlocageJusqua';
  static const dureesBlocage = [60, 120, 300];
  static const echecsAvantBlocage = 3;

  @override
  String? get motifIndisponibilite => null;

  Future<SharedPreferences> get _stockage => SharedPreferences.getInstance();

  Future<bool> get estConfigure async {
    final stockage = await _stockage;
    return stockage.getString(_cleEmpreinte) != null;
  }

  /// Secondes de blocage restantes, 0 si aucun blocage.
  Future<int> get blocageRestant async {
    final stockage = await _stockage;
    final jusqua = stockage.getInt(_cleBlocage);
    if (jusqua == null) return 0;
    final reste = jusqua - _horloge().millisecondsSinceEpoch ~/ 1000;
    return reste > 0 ? reste : 0;
  }

  /// Configure le premier code (≥ 4 caractères). Ne fait rien si déjà défini.
  Future<void> configurer(String code) async {
    final propre = code.trim();
    if (propre.length < 4) {
      throw ArgumentError('Le code doit contenir au moins 4 caractères.');
    }
    final stockage = await _stockage;
    if (stockage.getString(_cleEmpreinte) != null) return;
    final sel = _selAleatoire();
    await stockage.setString(_cleSel, sel);
    await stockage.setString(_cleEmpreinte, _empreinte(sel, propre));
    await stockage.setInt(_cleEchecs, 0);
  }

  /// Change le code après vérification de l'ancien (onglet Système).
  Future<void> changerCode(String ancien, String nouveau) async {
    final resultat = await verifier(ancien.trim());
    if (resultat != ResultatVerification.reussi) {
      throw StateError('Code actuel incorrect.');
    }
    final propre = nouveau.trim();
    if (propre.length < 4) {
      throw ArgumentError(
        'Le nouveau code doit contenir 4 caractères minimum.',
      );
    }
    final stockage = await _stockage;
    final sel = _selAleatoire();
    await stockage.setString(_cleSel, sel);
    await stockage.setString(_cleEmpreinte, _empreinte(sel, propre));
    await stockage.setInt(_cleEchecs, 0);
  }

  @override
  Future<bool> verifierCode(String code) async =>
      await verifier(code.trim()) == ResultatVerification.reussi;

  /// Vérifie le code en distinguant échec simple et blocage actif.
  Future<ResultatVerification> verifier(String code) async {
    final stockage = await _stockage;
    final empreinte = stockage.getString(_cleEmpreinte);
    if (empreinte == null) return ResultatVerification.reussi;

    final blocage = await blocageRestant;
    if (blocage > 0) return ResultatVerification.bloque;

    final sel = stockage.getString(_cleSel) ?? '';
    if (_empreinte(sel, code) == empreinte) {
      await stockage.setInt(_cleEchecs, 0);
      return ResultatVerification.reussi;
    }

    final echecs = (stockage.getInt(_cleEchecs) ?? 0) + 1;
    await stockage.setInt(_cleEchecs, echecs);
    if (echecs >= echecsAvantBlocage) {
      final palier =
          dureesBlocage[((echecs ~/ echecsAvantBlocage) - 1).clamp(
            0,
            dureesBlocage.length - 1,
          )];
      await stockage.setInt(
        _cleBlocage,
        _horloge().millisecondsSinceEpoch ~/ 1000 + palier,
      );
      await stockage.setInt(_cleEchecs, 0);
      return ResultatVerification.bloque;
    }
    return ResultatVerification.echec;
  }

  /// Verrouille à nouveau la session (bouton cadenas).
  Future<void> reinitialiserEchecs() async {
    final stockage = await _stockage;
    await stockage.setInt(_cleEchecs, 0);
  }

  String _empreinte(String sel, String code) =>
      sha256.convert(utf8.encode('$sel|$code')).toString();

  String _selAleatoire() {
    final instant = DateTime.now().microsecondsSinceEpoch;
    return sha256
        .convert(utf8.encode('$instant|fso-oujda'))
        .toString()
        .substring(0, 16);
  }
}
