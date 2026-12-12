import 'dart:convert';

import 'package:emploi_du_temps/data/api_catalogue_repository.dart';
import 'package:emploi_du_temps/data/catalogue_local_repository.dart';
import 'package:emploi_du_temps/data/catalogue_stockage.dart';
import 'package:emploi_du_temps/data/schedule_api_client.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _TokenStorage implements AdminTokenStorage {
  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async => token = value;

  @override
  Future<void> clear() async => token = null;
}

class _CatalogueStockage implements CatalogueStockage {
  PlanningCatalogue catalogue = {};

  @override
  Future<PlanningCatalogue> lireCatalogue() async => catalogue;

  @override
  Future<void> ecrireCatalogue(PlanningCatalogue value) async {
    catalogue = value;
  }
}

void main() {
  const selection = Selection(
    filiere: 'Sciences',
    semestre: 'S1',
    groupe: 'G2',
  );

  test('le catalogue distant utilise et remplit le cache local', () async {
    final stockage = _CatalogueStockage();
    final client = ScheduleApiClient(
      baseUri: Uri.parse('https://edt.example.test'),
      tokenStorage: _TokenStorage(),
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/catalog');
        return http.Response(
          jsonEncode({
            'items': [
              {'filiere': 'Sciences', 'semestre': 'S1', 'groupe': 'G2'},
            ],
          }),
          200,
        );
      }),
    );
    final repository = ApiCatalogueRepository(
      api: client,
      local: CatalogueLocalRepository(stockage: stockage),
      stockage: stockage,
    );

    final result = await repository.chargerCatalogue();

    expect(result, {
      'Sciences': {
        'S1': ['G2'],
      },
    });
    expect(await stockage.lireCatalogue(), result);
  });

  test('le planning distant est décodé avec sa date de mise à jour', () async {
    final client = ScheduleApiClient(
      baseUri: Uri.parse('https://edt.example.test'),
      tokenStorage: _TokenStorage(),
      client: MockClient((request) async {
        expect(request.url.queryParameters, {
          'filiere': selection.filiere,
          'semestre': selection.semestre,
          'groupe': selection.groupe,
        });
        return http.Response(
          jsonEncode({
            'filiere': selection.filiere,
            'semestre': selection.semestre,
            'groupe': selection.groupe,
            'updatedAt': '2026-12-10T12:00:00Z',
            'seances': [
              {
                'id': 42,
                'jour': 1,
                'type': 'TD',
                'matiere': 'Algèbre',
                'enseignant': 'Professeur',
                'horaire': '08:00 - 10:00',
                'salle': 'A2',
                'annulee': false,
                'estimee': true,
              },
            ],
          }),
          200,
        );
      }),
    );

    final result = await client.chargerPlanning(selection);

    expect(result.updatedAt, DateTime.utc(2026, 12, 10, 12));
    expect(result.planning[1]?.single.matiere, 'Algèbre');
    expect(result.planning[1]?.single.estimee, isTrue);
  });

  test(
    'le login conserve uniquement le jeton et le logout le supprime',
    () async {
      final storage = _TokenStorage();
      final requests = <http.Request>[];
      final client = ScheduleApiClient(
        baseUri: Uri.parse('https://edt.example.test'),
        tokenStorage: storage,
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path.endsWith('/login')) {
            expect(request.body, contains('secret-password'));
            return http.Response(
              '{"token":"session-token","expiresAt":"2026-12-10T20:00:00Z"}',
              200,
            );
          }
          expect(request.headers['authorization'], 'Bearer session-token');
          return http.Response('', 204);
        }),
      );

      await client.login(username: 'admin', password: 'secret-password');
      expect(storage.token, 'session-token');
      await client.logout();

      expect(storage.token, isNull);
      expect(requests, hasLength(2));
    },
  );

  test(
    'les erreurs 409 et 401 conservent leurs codes pour l’interface',
    () async {
      final storage = _TokenStorage()..token = 'session-token';
      final client = ScheduleApiClient(
        baseUri: Uri.parse('https://edt.example.test'),
        tokenStorage: storage,
        client: MockClient((request) async {
          if (request.method == 'POST') {
            return http.Response(
              '{"error":{"code":"unauthorized","message":"Session expirée"}}',
              401,
            );
          }
          return http.Response(
            '{"error":{"code":"schedule_conflict","message":"Conflit","details":[{"jour":1}]}}',
            409,
          );
        }),
      );
      final planning = {
        1: [
          Seance(
            type: 'CM',
            matiere: 'Algèbre',
            enseignant: 'Professeur',
            horaire: '08:00 - 10:00',
            salle: 'A2',
          ),
        ],
      };

      await expectLater(
        client.enregistrerPlanning(selection, planning),
        throwsA(
          isA<ScheduleApiException>()
              .having((error) => error.statusCode, 'statusCode', 409)
              .having((error) => error.code, 'code', 'schedule_conflict')
              .having(
                (error) => error.details,
                'details',
                isA<List<dynamic>>(),
              ),
        ),
      );
      await expectLater(
        client.logout(),
        throwsA(
          isA<ScheduleApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            401,
          ),
        ),
      );
      expect(storage.token, isNull);
    },
  );

  test('le catalogue en cache reste disponible hors ligne', () async {
    final stockage = _CatalogueStockage()
      ..catalogue = {
        'Sciences': {
          'S1': ['G1'],
        },
      };
    final client = ScheduleApiClient(
      baseUri: Uri.parse('https://edt.example.test'),
      tokenStorage: _TokenStorage(),
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    final repository = ApiCatalogueRepository(
      api: client,
      local: CatalogueLocalRepository(stockage: stockage),
      stockage: stockage,
    );

    expect(await repository.chargerCatalogue(), stockage.catalogue);
  });

  test('une erreur de connexion sans cache est propagée', () async {
    final stockage = _CatalogueStockage();
    final client = ScheduleApiClient(
      baseUri: Uri.parse('https://edt.example.test'),
      tokenStorage: _TokenStorage(),
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    final repository = ApiCatalogueRepository(
      api: client,
      local: CatalogueLocalRepository(stockage: stockage),
      stockage: stockage,
    );

    await expectLater(
      repository.chargerCatalogue(),
      throwsA(isA<ScheduleApiConnectionException>()),
    );
  });

  test('une erreur 401 ne se transforme pas en succès hors ligne', () async {
    final stockage = _CatalogueStockage()
      ..catalogue = {
        'Sciences': {
          'S1': ['G1'],
        },
      };
    final client = ScheduleApiClient(
      baseUri: Uri.parse('https://edt.example.test'),
      tokenStorage: _TokenStorage(),
      client: MockClient(
        (_) async => http.Response(
          '{"error":{"code":"unauthorized","message":"Unauthorized"}}',
          401,
        ),
      ),
    );
    final repository = ApiCatalogueRepository(
      api: client,
      local: CatalogueLocalRepository(stockage: stockage),
      stockage: stockage,
    );

    await expectLater(
      repository.chargerCatalogue(),
      throwsA(
        isA<ScheduleApiException>().having(
          (error) => error.statusCode,
          'statusCode',
          401,
        ),
      ),
    );
  });
  test('l’envoi d’un planning respecte le contrat strict du serveur', () async {
    late Map<String, dynamic> corps;
    final client = ScheduleApiClient(
      baseUri: Uri.parse('https://edt.example.test'),
      tokenStorage: _TokenStorage()..token = 'session-token',
      client: MockClient((request) async {
        corps = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('{"updatedAt":"2026-12-12T10:00:00Z"}', 200);
      }),
    );

    await client.enregistrerPlanning(selection, {
      1: [
        Seance(
          filiere: selection.filiere,
          semestre: selection.semestre,
          groupe: selection.groupe,
          type: 'TD',
          matiere: 'Algèbre',
          enseignant: 'Professeur',
          horaire: '08:15 - 09:45',
          salle: 'Bloc C · Salle C3',
          ancienneSalle: 'Bloc C · Salle C2',
          annulee: true,
        ),
      ],
    });

    // Champs acceptés par le serveur Go (DisallowUnknownFields).
    const champsAcceptes = {
      'id',
      'jour',
      'type',
      'matiere',
      'enseignant',
      'horaire',
      'salle',
      'ancienneSalle',
      'annulee',
      'estimee',
      'date',
      'status',
    };
    final seance = (corps['seances'] as List).single as Map<String, dynamic>;
    expect(champsAcceptes.containsAll(seance.keys), isTrue, reason: '${seance.keys}');
    expect(seance['jour'], 1);
    expect(seance['ancienneSalle'], 'Bloc C · Salle C2');
    expect(seance['annulee'], isTrue);
    expect(seance.containsKey('filiere'), isFalse);
    expect(corps['filiere'], selection.filiere);
  });
}
