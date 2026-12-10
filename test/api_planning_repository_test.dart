import 'dart:convert';

import 'package:emploi_du_temps/data/api_planning_repository.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;

void main() {
  test(
    'Charge la version puis l’envoie lors de l’écriture authentifiée',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/v1/admin/session') {
          return http.Response('{"token":"session-token"}', 200);
        }
        if (request.method == 'GET') {
          return http.Response('{"seancesParJour":{},"version":7}', 200);
        }
        return http.Response('{"saved":true,"version":8}', 200);
      });
      final repository = ApiPlanningRepository(
        baseUrl: 'https://planning.example',
        client: client,
      );
      const selection = Selection(filiere: 'IA', semestre: 'S5', groupe: 'G1');

      await repository.charger(selection);
      expect(await repository.verifierCode('admin-code'), isTrue);
      await repository.enregistrer(selection, {
        2: [
          const Seance(
            type: 'TP',
            matiere: 'Réseaux',
            enseignant: 'Professeur',
            horaire: '08:15 - 09:45',
            salle: 'Salle 2',
          ),
        ],
      });

      expect(requests.map((request) => request.method), ['GET', 'POST', 'PUT']);
      expect(requests.last.headers['authorization'], 'Bearer session-token');
      final payload = jsonDecode(requests.last.body) as Map<String, dynamic>;
      expect(payload['filiere'], 'IA');
      expect(payload['semestre'], 'S5');
      expect(payload['groupe'], 'G1');
      expect(payload['version'], 7);
      final sessions = payload['seances'] as List<dynamic>;
      final session = sessions.single as Map<String, dynamic>;
      expect(session['jour'], 2);
      expect(session.containsKey('id'), isFalse);
      expect(session.containsKey('date'), isFalse);
    },
  );

  test(
    'Télécharge en une requête le catalogue et les séances SQLite',
    () async {
      final requests = <http.Request>[];
      final repository = ApiPlanningRepository(
        baseUrl: 'https://planning.example',
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(
            jsonEncode({
              'catalog': {
                'IA': {
                  'S5': ['G1'],
                },
              },
              'sessions': [
                {
                  'id': 12,
                  'filiere': 'IA',
                  'semestre': 'S5',
                  'groupe': 'G1',
                  'type': 'CM',
                  'matiere': 'Mathématiques',
                  'enseignant': 'Professeur',
                  'horaire': '08:00 - 09:30',
                  'salle': 'Amphi A',
                  'jour': 0,
                },
              ],
            }),
            200,
          );
        }),
      );

      final snapshot = await repository.chargerDonneesInitiales();

      expect(requests, hasLength(1));
      expect(requests.single.url.path, '/api/v1/bootstrap');
      expect(snapshot.catalogue['IA']?['S5'], ['G1']);
      expect(snapshot.seances.single.id, 12);
      expect(snapshot.seances.single.matiere, 'Mathématiques');
    },
  );

  test('Un conflit 409 remonte la version courante du serveur', () async {
    final requests = <http.Request>[];
    final repository = ApiPlanningRepository(
      baseUrl: 'https://planning.example',
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/v1/admin/session') {
          return http.Response('{"token":"session-token"}', 200);
        }
        if (request.method == 'GET') {
          return http.Response('{"seancesParJour":{},"version":3}', 200);
        }
        return http.Response('{"code":"version_conflict","version":4}', 409);
      }),
    );
    const selection = Selection(filiere: 'IA', semestre: 'S5', groupe: 'G1');
    await repository.charger(selection);
    await repository.verifierCode('admin-code');

    await expectLater(
      repository.enregistrer(selection, const {}),
      throwsA(
        isA<PlanningVersionConflict>().having(
          (conflict) => conflict.versionServeur,
          'versionServeur',
          4,
        ),
      ),
    );
    expect(
      jsonDecode(requests.last.body)['version'],
      3,
      reason: 'The stale revision must be the one rejected by the server',
    );
  });

  test('Refuse une écriture avant authentification admin', () async {
    final client = MockClient((_) async => http.Response('{}', 401));
    final repository = ApiPlanningRepository(
      baseUrl: 'https://planning.example',
      client: client,
    );

    expect(await repository.verifierCode('incorrect'), isFalse);
    expect(
      () => repository.enregistrer(
        const Selection(filiere: 'IA', semestre: 'S5', groupe: 'G1'),
        const {},
      ),
      throwsStateError,
    );
  });

  test('Exige HTTPS lorsque la configuration de release est activée', () async {
    final repository = ApiPlanningRepository(
      baseUrl: 'http://planning.example',
      requireHttps: true,
    );

    expect(repository.motifIndisponibilite, contains('HTTPS'));
    await expectLater(
      repository.chargerCatalogue(),
      throwsA(isA<StateError>()),
    );
  });

  test(
    'Ne révèle pas le corps de réponse et expire la session sur 401',
    () async {
      var nombreEcritures = 0;
      final repository = ApiPlanningRepository(
        baseUrl: 'https://planning.example',
        client: MockClient((request) async {
          if (request.url.path == '/api/v1/admin/session') {
            return http.Response('{"token":"session-token"}', 200);
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/schedules') {
            return http.Response('{"seancesParJour":{},"version":1}', 200);
          }
          nombreEcritures++;
          return http.Response('private server detail', 401);
        }),
      );
      const selection = Selection(filiere: 'IA', semestre: 'S5', groupe: 'G1');
      await repository.charger(selection);
      await repository.verifierCode('valid-code');

      await expectLater(
        repository.enregistrer(selection, const {}),
        throwsA(
          isA<ScheduleApiException>()
              .having(
                (error) => error,
                'domain session-expired marker',
                isA<SessionAdministrateurExpiree>(),
              )
              .having((error) => error.statusCode, 'statusCode', 401)
              .having(
                (error) => error.toString(),
                'message',
                isNot(contains('private server detail')),
              ),
        ),
      );
      await expectLater(
        repository.enregistrer(selection, const {}),
        throwsA(isA<StateError>()),
      );
      expect(nombreEcritures, 1);
    },
  );

  test('Présente explicitement un conflit HTTP 409', () async {
    final repository = ApiPlanningRepository(
      baseUrl: 'https://planning.example',
      client: MockClient(
        (_) async => http.Response('server conflict details', 409),
      ),
    );

    await expectLater(
      repository.chargerCatalogue(),
      throwsA(
        isA<ScheduleApiException>()
            .having((error) => error.statusCode, 'statusCode', 409)
            .having(
              (error) => error.toString(),
              'message',
              contains('Conflit détecté'),
            ),
      ),
    );
  });

  test('Recharge la révision partagée avant une nouvelle sauvegarde', () async {
    final payloads = <Map<String, dynamic>>[];
    var nombreEcritures = 0;
    final repository = ApiPlanningRepository(
      baseUrl: 'https://planning.example',
      client: MockClient((request) async {
        if (request.url.path == '/api/v1/admin/session') {
          return http.Response('{"token":"session-token"}', 200);
        }
        if (request.method == 'GET' &&
            request.url.path == '/api/v1/admin/app-state') {
          final revision = nombreEcritures == 0 ? 5 : 6;
          return http.Response('{"state":null,"revision":$revision}', 200);
        }
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        payloads.add(payload);
        nombreEcritures++;
        if (nombreEcritures == 1) {
          return http.Response(
            '{"code":"revision_conflict","revision":6}',
            409,
          );
        }
        return http.Response('{"saved":true,"revision":7}', 200);
      }),
    );
    await repository.verifierCode('valid-admin-code');
    await repository.chargerEtatAdmin();

    await expectLater(
      repository.enregistrerEtat({'version': 3}),
      throwsA(
        isA<ScheduleApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          409,
        ),
      ),
    );
    await repository.chargerEtatAdmin();
    await repository.enregistrerEtat({'version': 3});

    expect(payloads.map((payload) => payload['revision']), [5, 6]);
  });

  test(
    'Synchronise l’état complet et protège les routes admin par jeton',
    () async {
      final requests = <http.Request>[];
      final repository = ApiPlanningRepository(
        baseUrl: 'https://planning.example',
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path == '/api/v1/admin/session') {
            return http.Response('{"token":"session-token"}', 200);
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/app-state') {
            return http.Response('{"state":{"version":3},"revision":5}', 200);
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/admin/app-state') {
            return http.Response('{"state":null,"revision":5}', 200);
          }
          return http.Response('{"saved":true,"revision":6}', 200);
        }),
      );

      expect(await repository.chargerEtatPublic(), {'version': 3});
      expect(await repository.verifierCode('valid-admin-code'), isTrue);
      expect(await repository.chargerEtatAdmin(), isNull);
      await repository.enregistrerEtat({'version': 3});
      await repository.modifierCodeAdmin('new-admin-code-1234');

      expect(
        requests.map((request) => '${request.method} ${request.url.path}'),
        [
          'GET /api/v1/app-state',
          'POST /api/v1/admin/session',
          'GET /api/v1/admin/app-state',
          'PUT /api/v1/admin/app-state',
          'PUT /api/v1/admin/access-code',
        ],
      );
      for (final request in requests.skip(2)) {
        expect(request.headers['authorization'], 'Bearer session-token');
      }
      expect(jsonDecode(requests[3].body), {
        'revision': 5,
        'state': {'version': 3},
      });
      expect(jsonDecode(requests[4].body), {'code': 'new-admin-code-1234'});
    },
  );

  test('Efface le jeton admin lorsqu’une lecture d’état reçoit 401', () async {
    final repository = ApiPlanningRepository(
      baseUrl: 'https://planning.example',
      client: MockClient((request) async {
        if (request.url.path == '/api/v1/admin/session') {
          return http.Response('{"token":"session-token"}', 200);
        }
        return http.Response('{"error":"unauthorized"}', 401);
      }),
    );
    await repository.verifierCode('valid-admin-code');

    await expectLater(
      repository.chargerEtatAdmin(),
      throwsA(isA<ScheduleApiException>()),
    );
    await expectLater(
      repository.chargerEtatAdmin(),
      throwsA(isA<StateError>()),
    );
  });

  test(
    'Refuse une écriture hors ligne avec un message sans détail technique',
    () async {
      final repository = ApiPlanningRepository(
        baseUrl: 'https://planning.example',
        client: MockClient((request) async {
          if (request.url.path == '/api/v1/admin/session') {
            return http.Response('{"token":"session-token"}', 200);
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/v1/schedules') {
            return http.Response('{"seancesParJour":{},"version":1}', 200);
          }
          throw http.ClientException('private socket detail', request.url);
        }),
      );
      const selection = Selection(filiere: 'IA', semestre: 'S5', groupe: 'G1');
      await repository.charger(selection);
      await repository.verifierCode('valid-code');

      await expectLater(
        repository.enregistrer(selection, const {}),
        throwsA(
          isA<ScheduleNetworkException>()
              .having(
                (error) => error.toString(),
                'message',
                contains('Connexion au serveur impossible'),
              )
              .having(
                (error) => error.toString(),
                'message',
                isNot(contains('private socket detail')),
              ),
        ),
      );
    },
  );
}
