import 'dart:convert';

import 'package:emploi_du_temps/data/api_planning_repository.dart';
import 'package:emploi_du_temps/data/schedule_api_client.dart';
import 'package:emploi_du_temps/data/stockage_planning.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _TokenStorage implements AdminTokenStorage {
  @override
  Future<String?> read() async => 'session-token';

  @override
  Future<void> write(String token) async {}

  @override
  Future<void> clear() async {}
}

class _PlanningStockage implements StockagePlanning {
  final Map<String, PlanningParJour> plannings = {};
  final Map<String, DateTime> dates = {};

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
    dates.remove(selection.cle);
  }

  @override
  Future<DateTime?> lireDateSynchronisation(Selection selection) async =>
      dates[selection.cle];

  @override
  Future<void> enregistrerDateSynchronisation(
    Selection selection,
    DateTime date,
  ) async {
    dates[selection.cle] = date;
  }
}

Seance _session(String subject) => Seance(
  type: 'CM',
  matiere: subject,
  enseignant: 'Professeur',
  horaire: '08:00 - 10:00',
  salle: 'Amphi A',
);

void main() {
  const selection = Selection(
    filiere: 'Sciences',
    semestre: 'S1',
    groupe: 'G1',
  );

  test(
    'synchronise le distant puis expose la date de synchronisation',
    () async {
      final stockage = _PlanningStockage();
      final api = ScheduleApiClient(
        baseUri: Uri.parse('https://edt.example.test'),
        tokenStorage: _TokenStorage(),
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'filiere': 'Sciences',
              'semestre': 'S1',
              'groupe': 'G1',
              'updatedAt': '2026-12-10T12:00:00Z',
              'seances': [
                {
                  'jour': 0,
                  'type': 'CM',
                  'matiere': 'Analyse',
                  'enseignant': 'Professeur',
                  'horaire': '08:00 - 10:00',
                  'salle': 'Amphi A',
                },
              ],
            }),
            200,
          ),
        ),
      );
      final repository = ApiPlanningRepository(api: api, stockage: stockage);

      final result = await repository.charger(selection);

      expect(result[0]?.single.matiere, 'Analyse');
      expect(stockage.plannings[selection.cle], result);
      expect(await repository.derniereSynchronisation(selection), isNotNull);
    },
  );

  test('utilise le planning local si le serveur est hors ligne', () async {
    final stockage = _PlanningStockage()
      ..plannings[selection.cle] = {
        0: [_session('Cache')],
      };
    final api = ScheduleApiClient(
      baseUri: Uri.parse('https://edt.example.test'),
      tokenStorage: _TokenStorage(),
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    final repository = ApiPlanningRepository(api: api, stockage: stockage);

    expect((await repository.charger(selection))[0]?.single.matiere, 'Cache');
  });

  test('un conflit serveur ne remplace pas le cache local', () async {
    final original = {
      0: [_session('Local')],
    };
    final stockage = _PlanningStockage()..plannings[selection.cle] = original;
    final api = ScheduleApiClient(
      baseUri: Uri.parse('https://edt.example.test'),
      tokenStorage: _TokenStorage(),
      client: MockClient(
        (_) async => http.Response(
          '{"error":{"code":"schedule_conflict","message":"Conflit"}}',
          409,
        ),
      ),
    );
    final repository = ApiPlanningRepository(api: api, stockage: stockage);

    await expectLater(
      repository.enregistrer(selection, {
        0: [_session('Remote')],
      }),
      throwsA(
        isA<ScheduleApiException>()
            .having((error) => error.statusCode, 'statusCode', 409)
            .having((error) => error.code, 'code', 'schedule_conflict'),
      ),
    );
    expect(stockage.plannings[selection.cle], original);
  });
}
