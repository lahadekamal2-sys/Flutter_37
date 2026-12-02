import 'dart:convert';

import 'package:emploi_du_temps/data/api_planning_repository.dart';
import 'package:emploi_du_temps/domain/entities/seance.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;

void main() {
  test(
    'Authentifie les écritures et transmet la sélection au backend',
    () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/v1/admin/session') {
          return http.Response('{"token":"session-token"}', 200);
        }
        return http.Response('{"saved":true}', 200);
      });
      final repository = ApiPlanningRepository(
        baseUrl: 'https://planning.example',
        client: client,
      );
      const selection = Selection(filiere: 'IA', semestre: 'S5', groupe: 'G1');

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

      expect(requests.map((request) => request.method), ['POST', 'PUT']);
      expect(requests.last.headers['authorization'], 'Bearer session-token');
      final payload = jsonDecode(requests.last.body) as Map<String, dynamic>;
      expect(payload['filiere'], 'IA');
      expect(payload['semestre'], 'S5');
      expect(payload['groupe'], 'G1');
      final sessions = payload['seances'] as List<dynamic>;
      final session = sessions.single as Map<String, dynamic>;
      expect(session['jour'], 2);
      expect(session.containsKey('id'), isFalse);
      expect(session.containsKey('date'), isFalse);
    },
  );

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
}
