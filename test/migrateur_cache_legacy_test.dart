import 'dart:convert';

import 'package:emploi_du_temps/data/catalogue_stockage.dart';
import 'package:emploi_du_temps/data/migrateur_cache_legacy.dart';
import 'package:emploi_du_temps/data/shared_preferences_repository.dart';
import 'package:emploi_du_temps/data/stockage_planning.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StockageMemoire implements StockagePlanning, CatalogueStockage {
  PlanningCatalogue catalogue = {};
  final plannings = <String, PlanningParJour>{};

  @override
  Future<PlanningCatalogue> lireCatalogue() async => catalogue;

  @override
  Future<void> ecrireCatalogue(PlanningCatalogue value) async {
    catalogue = value;
  }

  @override
  Future<PlanningParJour?> lire(Selection selection) async =>
      plannings[selection.cle];

  @override
  Future<void> ecrire(Selection selection, PlanningParJour planning) async {
    plannings[selection.cle] = planning;
  }

  @override
  Future<void> effacer(Selection selection) async {
    plannings.remove(selection.cle);
  }

  @override
  Future<DateTime?> lireDateSynchronisation(Selection selection) async => null;

  @override
  Future<void> enregistrerDateSynchronisation(
    Selection selection,
    DateTime date,
  ) async {}
}

void main() {
  const selection = Selection(
    filiere: 'BG-Géologie',
    semestre: 'S3',
    groupe: 'Tous',
  );

  test('migre le planning et les réglages une seule fois', () async {
    SharedPreferences.setMockInitialValues({
      'fso_oujda_app_v3': jsonEncode({
        'lastSyncAt': '06/12/2026 · 18:00',
        'prefs': {
          'filiere': selection.filiere,
          'semestre': selection.semestre,
          'groupe': selection.groupe,
          'rememberProfile': true,
          'reminderMinutes': 30,
          'theme': 'dark',
        },
        'rooms': [
          {'id': 'amphi_c', 'name': 'Amphi C'},
        ],
        'localSessions': [
          {
            'id': 'schedule-1',
            'filiere': selection.filiere,
            'semestre': selection.semestre,
            'groupe': selection.groupe,
            'moduleFr': 'Géologie',
            'type': 'TD',
            'teacher': 'Enseignant',
            'roomId': 'amphi_c',
            'dayIndex': 2,
            'startHour': 8.5,
            'endHour': 10.0,
            'status': 'active',
            'reminderEnabled': true,
          },
          {
            'id': 'schedule-cancelled',
            'filiere': selection.filiere,
            'semestre': selection.semestre,
            'groupe': selection.groupe,
            'moduleFr': 'Cours annulé',
            'type': 'Cours',
            'teacher': 'Enseignant',
            'roomId': 'amphi_c',
            'dayIndex': 3,
            'startHour': 8.0,
            'endHour': 10.0,
            'status': 'cancelled',
          },
        ],
        'alerts': [
          {
            'titleFr': 'Changement de salle',
            'detailFr': 'Amphi A → Amphi C',
            'timestamp': '06/12 · 17:00',
            'read': false,
          },
        ],
      }),
    });
    final stockage = _StockageMemoire();
    const preferences = SharedPreferencesRepository();
    final migration = MigrateurCacheLegacy(
      stockagePlanning: stockage,
      stockageCatalogue: stockage,
      preferences: preferences,
    );

    await migration.executer();
    await migration.executer();

    expect(stockage.catalogue, {
      selection.filiere: {
        selection.semestre: [selection.groupe],
      },
    });
    final planning = stockage.plannings[selection.cle]!;
    expect(planning[2], hasLength(1));
    expect(planning[2]!.single.horaire, '08:30 - 10:00');
    expect(planning[2]!.single.salle, 'Amphi C');
    expect(planning.containsKey(3), isFalse);
    final reglages = await preferences.chargerReglages();
    expect(reglages.selection, selection);
    expect(reglages.profilMemorise, isTrue);
    expect(reglages.themePreference, ThemePreference.sombre);
    expect(reglages.rappelMinutes, 30);
    expect(
      (await preferences.chargerAlertes()).single.titre,
      'Changement de salle',
    );
    expect(await preferences.chargerRappels(), hasLength(1));
  });
}
