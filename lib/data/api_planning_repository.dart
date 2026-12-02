import 'dart:convert';
import 'dart:developer' as developer;

import 'package:http/http.dart' as http;

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/repositories.dart';

class ApiPlanningRepository
    implements
        SourcePlanning,
        SourcePlanningEcriture,
        CatalogueRepository,
        AdminAuthorizer {
  ApiPlanningRepository({required String baseUrl, this.client})
    : _baseUri = Uri.tryParse(baseUrl.trim());

  final Uri? _baseUri;
  final http.Client? client;
  String? _adminToken;

  @override
  String? get motifIndisponibilite {
    final baseUri = _baseUri;
    if (baseUri == null || !baseUri.hasScheme || baseUri.host.isEmpty) {
      return 'Configurez SCHEDULE_API_URL pour activer le backend.';
    }
    return null;
  }

  @override
  Future<bool> verifierCode(String code) async {
    _adminToken = null;
    final response = await _sendJson('POST', '/api/v1/admin/session', {
      'code': code.trim(),
    });
    if (response.statusCode == 401) return false;
    _checkSuccess(response);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> ||
        decoded['token'] is! String ||
        (decoded['token'] as String).isEmpty) {
      throw const FormatException('Admin API response has an invalid shape');
    }
    _adminToken = decoded['token'] as String;
    return true;
  }

  @override
  Future<PlanningCatalogue> chargerCatalogue() async {
    final response = await _get('/api/v1/catalog');
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> ||
        decoded['catalog'] is! Map<String, dynamic>) {
      throw const FormatException('Catalog API response has an invalid shape');
    }

    final rawCatalog = decoded['catalog'] as Map<String, dynamic>;
    final catalog = <String, Map<String, List<String>>>{};
    for (final filiere in rawCatalog.entries) {
      if (filiere.value is! Map<String, dynamic>) {
        throw const FormatException('Catalog API returned invalid semesters');
      }
      final rawSemesters = filiere.value as Map<String, dynamic>;
      final semesters = <String, List<String>>{};
      for (final semestre in rawSemesters.entries) {
        final rawGroups = semestre.value;
        if (rawGroups is! List || rawGroups.any((group) => group is! String)) {
          throw const FormatException('Catalog API returned invalid groups');
        }
        semesters[semestre.key] = rawGroups.cast<String>();
      }
      catalog[filiere.key] = semesters;
    }
    return catalog;
  }

  @override
  Future<PlanningParJour> charger(Selection selection) async {
    final response = await _get(
      '/api/v1/schedules',
      queryParameters: {
        'filiere': selection.filiere,
        'semestre': selection.semestre,
        'groupe': selection.groupe,
      },
    );
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> ||
        decoded['seancesParJour'] is! Map<String, dynamic>) {
      throw const FormatException('Schedule API response has an invalid shape');
    }
    final rawSchedule = decoded['seancesParJour'] as Map<String, dynamic>;
    final schedule = <int, List<Seance>>{};
    for (final entry in rawSchedule.entries) {
      final day = int.tryParse(entry.key);
      final sessions = entry.value;
      if (day == null || day < 0 || day > 5 || sessions is! List) {
        throw const FormatException('Schedule API returned an invalid weekday');
      }
      schedule[day] = sessions
          .map((session) {
            if (session is! Map<String, dynamic>) {
              throw const FormatException(
                'Schedule API returned an invalid session',
              );
            }
            return Seance.fromMap(session);
          })
          .toList(growable: false);
    }
    return schedule;
  }

  @override
  Future<void> enregistrer(
    Selection selection,
    PlanningParJour planning,
  ) async {
    final token = _adminToken;
    if (token == null) {
      throw StateError(
        'Connectez-vous comme administrateur avant de modifier le planning',
      );
    }
    final sessions = <Map<String, Object?>>[];
    for (final journee in planning.entries) {
      for (final seance in journee.value) {
        final donnees = seance.toMap()
          ..['jour'] = journee.key
          ..removeWhere((_, valeur) => valeur == null);
        sessions.add(donnees);
      }
    }
    final response = await _sendJson('PUT', '/api/v1/schedules', {
      'filiere': selection.filiere,
      'semestre': selection.semestre,
      'groupe': selection.groupe,
      'seances': sessions,
    }, bearerToken: token);
    _checkSuccess(response);
  }

  Future<http.Response> _get(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    final uri = _uri(path, queryParameters: queryParameters);
    final response = await (client?.get(uri) ?? http.get(uri)).timeout(
      const Duration(seconds: 15),
    );
    _checkSuccess(response);
    if (response.headers['x-schedule-data-stale'] == 'true') {
      developer.log(
        'The API is serving a stale cached schedule.',
        name: 'ApiPlanningRepository',
        level: 900,
      );
    }
    return response;
  }

  Future<http.Response> _sendJson(
    String method,
    String path,
    Map<String, Object?> body, {
    String? bearerToken,
  }) async {
    final uri = _uri(path);
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (bearerToken != null) headers['Authorization'] = 'Bearer $bearerToken';
    final encoded = jsonEncode(body);
    final request = switch (method) {
      'POST' =>
        client?.post(uri, headers: headers, body: encoded) ??
            http.post(uri, headers: headers, body: encoded),
      'PUT' =>
        client?.put(uri, headers: headers, body: encoded) ??
            http.put(uri, headers: headers, body: encoded),
      _ => throw ArgumentError.value(method, 'method'),
    };
    return request.timeout(const Duration(seconds: 15));
  }

  Uri _uri(String path, {Map<String, String>? queryParameters}) {
    final baseUri = _baseUri;
    if (baseUri == null || !baseUri.hasScheme || baseUri.host.isEmpty) {
      throw StateError('Set SCHEDULE_API_URL to the schedule API base URL');
    }
    return baseUri.replace(path: path, queryParameters: queryParameters);
  }

  void _checkSuccess(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Schedule API returned HTTP ${response.statusCode}: ${response.body}',
      );
    }
  }
}
