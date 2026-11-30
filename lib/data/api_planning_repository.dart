import 'dart:convert';
import 'dart:developer' as developer;

import 'package:http/http.dart' as http;

import '../models/seance.dart';
import '../presentation/integration_contracts.dart';

class ApiPlanningRepository
    implements PlanningRepository, CatalogueRepository {
  ApiPlanningRepository({
    required String baseUrl,
    http.Client? client,
  }) : _baseUri = Uri.tryParse(baseUrl.trim()),
       _client = client;

  final Uri? _baseUri;
  final http.Client? _client;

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
  Future<Map<int, List<Seance>>> charger({
    required String filiere,
    required String semestre,
    required String groupe,
  }) async {
    final response = await _get(
      '/api/v1/schedules',
      queryParameters: {
        'filiere': filiere,
        'semestre': semestre,
        'groupe': groupe,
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
      if (day == null || day < 0 || day > 4 || sessions is! List) {
        throw const FormatException('Schedule API returned an invalid weekday');
      }
      schedule[day] = sessions.map((session) {
        if (session is! Map<String, dynamic>) {
          throw const FormatException('Schedule API returned an invalid session');
        }
        return Seance.fromMap(session);
      }).toList(growable: false);
    }
    return schedule;
  }

  Future<http.Response> _get(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    final baseUri = _baseUri;
    if (baseUri == null || !baseUri.hasScheme || baseUri.host.isEmpty) {
      throw StateError('Set SCHEDULE_API_URL to the schedule API base URL');
    }
    final uri = baseUri.replace(path: path, queryParameters: queryParameters);
    final response = await (_client?.get(uri) ?? http.get(uri))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Schedule API returned HTTP ${response.statusCode}: ${response.body}',
      );
    }
    if (response.headers['x-schedule-data-stale'] == 'true') {
      developer.log(
        'The API is serving a cached schedule because Google Sheets is unavailable.',
        name: 'ApiPlanningRepository',
        level: 900,
      );
    }
    return response;
  }
}
