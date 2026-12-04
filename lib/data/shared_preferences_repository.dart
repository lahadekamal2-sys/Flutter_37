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
    final filiere = stockage.getString('filiere');
    final semestre = stockage.getString('semestre');
    final groupe = stockage.getString('groupe');
    return Reglages(
      selection: filiere == null || semestre == null || groupe == null
          ? null
          : Selection(filiere: filiere, semestre: semestre, groupe: groupe),
      themeSombre: stockage.getBool('themeSombre'),
      notificationsActives: stockage.getBool('notificationsActives'),
      rappelMinutes: stockage.getInt('rappelMinutes') != null &&
              dureesRappelMinutes.contains(stockage.getInt('rappelMinutes'))
          ? stockage.getInt('rappelMinutes')!
          : 15,
    );
  }

  @override
  Future<void> sauvegarderSelection(Selection selection) async {
    final stockage = await _stockage;
    await stockage.setString('filiere', selection.filiere);
    await stockage.setString('semestre', selection.semestre);
    await stockage.setString('groupe', selection.groupe);
  }

  @override
  Future<void> sauvegarderTheme({required bool sombre}) async {
    await (await _stockage).setBool('themeSombre', sombre);
  }

  @override
  Future<void> sauvegarderNotificationsActives(bool actives) async {
    await (await _stockage).setBool('notificationsActives', actives);
  }

  @override
  Future<void> sauvegarderRappelMinutes(int minutes) async {
    avanceRappelPour(minutes);
    await (await _stockage).setInt('rappelMinutes', minutes);
  }

  @override
  Future<Set<String>> chargerRappels() async =>
      (await _stockage).getStringList('rappels')?.toSet() ?? <String>{};

  @override
  Future<void> sauvegarderRappels(Set<String> rappels) async {
    await (await _stockage).setStringList('rappels', rappels.toList());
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
    await (await _stockage).setStringList('alertes', [
      for (final alerte in alertes) jsonEncode(alerte.toMap()),
    ]);
  }
}
