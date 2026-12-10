import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/alerte.dart';
import '../domain/entities/selection.dart';
import '../domain/repositories.dart';
import '../domain/regles/regles_rappels.dart';

/// Réglages, rappels et historique conservés sur l'appareil.
class SharedPreferencesRepository implements PreferencesRepository {
  const SharedPreferencesRepository();

  Future<SharedPreferences> get _stockage => SharedPreferences.getInstance();

  @override
  Future<Reglages> chargerReglages() async {
    final stockage = await _stockage;
    final selectionEnregistree = stockage.getString('selection');
    final Selection? selection;
    if (selectionEnregistree != null) {
      final decode = jsonDecode(selectionEnregistree);
      if (decode is! Map<String, dynamic> ||
          decode['filiere'] is! String ||
          decode['semestre'] is! String ||
          decode['groupe'] is! String) {
        throw const FormatException('La sélection enregistrée est invalide.');
      }
      selection = Selection(
        filiere: decode['filiere'] as String,
        semestre: decode['semestre'] as String,
        groupe: decode['groupe'] as String,
      );
    } else {
      final filiere = stockage.getString('filiere');
      final semestre = stockage.getString('semestre');
      final groupe = stockage.getString('groupe');
      selection = filiere == null || semestre == null || groupe == null
          ? null
          : Selection(filiere: filiere, semestre: semestre, groupe: groupe);
    }
    final rappelMinutes = stockage.getInt('rappelMinutes');
    final themePreference = switch (stockage.getString('themePreference')) {
      'clair' => ThemePreference.clair,
      'sombre' => ThemePreference.sombre,
      'automatique' => ThemePreference.automatique,
      _ => null,
    };
    return Reglages(
      selection: selection,
      themeSombre: stockage.getBool('themeSombre'),
      themePreference: themePreference,
      notificationsActives: stockage.getBool('notificationsActives'),
      rappelMinutes: dureesRappelMinutes.contains(rappelMinutes)
          ? rappelMinutes!
          : 15,
      profilMemorise: stockage.getBool('profilMemorise') ?? false,
      langue: stockage.getString('langue'),
    );
  }

  @override
  Future<void> sauvegarderSelection(Selection selection) async {
    final stockage = await _stockage;
    await _verifierEcriture(
      stockage.setString(
        'selection',
        jsonEncode({
          'filiere': selection.filiere,
          'semestre': selection.semestre,
          'groupe': selection.groupe,
        }),
      ),
      'la sélection',
    );
  }

  @override
  Future<void> sauvegarderProfilMemorise(bool memorise) async {
    await _verifierEcriture(
      (await _stockage).setBool('profilMemorise', memorise),
      'la préférence de mémorisation du profil',
    );
  }

  @override
  Future<void> sauvegarderTheme({required bool sombre}) async {
    final stockage = await _stockage;
    await _verifierEcriture(
      stockage.setBool('themeSombre', sombre),
      'le thème',
    );
    await sauvegarderPreferenceTheme(
      sombre ? ThemePreference.sombre : ThemePreference.clair,
    );
  }

  @override
  Future<void> sauvegarderPreferenceTheme(ThemePreference preference) async {
    await _verifierEcriture(
      (await _stockage).setString('themePreference', preference.name),
      'le thème',
    );
  }

  @override
  Future<void> sauvegarderLangue(String code) async {
    await _verifierEcriture(
      (await _stockage).setString('langue', code),
      'la langue de l\’interface',
    );
  }

  @override
  Future<void> sauvegarderNotificationsActives(bool actives) async {
    await _verifierEcriture(
      (await _stockage).setBool('notificationsActives', actives),
      'les notifications',
    );
  }

  @override
  Future<void> sauvegarderRappelMinutes(int minutes) async {
    avanceRappelPour(minutes);
    await _verifierEcriture(
      (await _stockage).setInt('rappelMinutes', minutes),
      'le délai des rappels',
    );
  }

  @override
  Future<Set<String>> chargerRappels() async =>
      (await _stockage).getStringList('rappels')?.toSet() ?? <String>{};

  @override
  Future<void> sauvegarderRappels(Set<String> rappels) async {
    await _verifierEcriture(
      (await _stockage).setStringList('rappels', rappels.toList()),
      'les rappels',
    );
  }

  @override
  Future<List<Alerte>> chargerAlertes() async {
    final textes = (await _stockage).getStringList('alertes') ?? const [];
    return [
      for (final texte in textes)
        Alerte.fromMap(jsonDecode(texte) as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> sauvegarderAlertes(List<Alerte> alertes) async {
    await _verifierEcriture(
      (await _stockage).setStringList('alertes', [
        for (final alerte in alertes) jsonEncode(alerte.toMap()),
      ]),
      'l’historique des alertes',
    );
  }

  Future<void> _verifierEcriture(Future<bool> ecriture, String element) async {
    if (!await ecriture) {
      throw StateError('Impossible d’enregistrer $element sur cet appareil.');
    }
  }
}
