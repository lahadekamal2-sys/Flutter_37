import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart' show kReleaseMode;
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
  ApiPlanningRepository({
    required String baseUrl,
    this.client,
    bool? requireHttps,
  }) : _baseUri = Uri.tryParse(baseUrl.trim()),
       _requireHttps = requireHttps ?? kReleaseMode;

  final Uri? _baseUri;
  final http.Client? client;
  final bool _requireHttps;
  String? _adminToken;
  final Map<String, int> _versions = {};
  int _revisionEtatPartage = 0;
  int get revisionEtatPartage => _revisionEtatPartage;

  @override
  String? get motifIndisponibilite {
    final baseUri = _baseUri;
    if (baseUri == null ||
        !baseUri.hasScheme ||
        baseUri.host.isEmpty ||
        !{'http', 'https'}.contains(baseUri.scheme)) {
      return 'Configurez SCHEDULE_API_URL pour activer le backend.';
    }
    if (_requireHttps && baseUri.scheme != 'https') {
      return 'SCHEDULE_API_URL doit utiliser HTTPS en version release.';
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
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Catalog API response has an invalid shape');
    }
    return _decoderCatalogue(decoded['catalog']);
  }

  Future<ApiPlanningSnapshot> chargerDonneesInitiales() async {
    final response = await _get('/api/v1/bootstrap');
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['sessions'] is! List) {
      throw const FormatException(
        'Bootstrap API response has an invalid shape',
      );
    }
    final sessions = (decoded['sessions'] as List)
        .map((session) {
          if (session is! Map<String, dynamic>) {
            throw const FormatException(
              'Bootstrap API returned an invalid session',
            );
          }
          return Seance.fromMap(Map<String, Object?>.from(session));
        })
        .toList(growable: false);
    return ApiPlanningSnapshot(
      catalogue: _decoderCatalogue(decoded['catalog']),
      seances: sessions,
    );
  }

  PlanningCatalogue _decoderCatalogue(Object? rawValue) {
    if (rawValue is! Map<String, dynamic>) {
      throw const FormatException('Catalog API response has an invalid shape');
    }
    final rawCatalog = rawValue;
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
        decoded['seancesParJour'] is! Map<String, dynamic> ||
        decoded['version'] is! int ||
        (decoded['version'] as int) < 1) {
      throw const FormatException('Schedule API response has an invalid shape');
    }
    _versions[selection.cle] = decoded['version'] as int;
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
    final version = _versions[selection.cle];
    if (version == null) {
      throw StateError('Rechargez le planning avant de le modifier.');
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
      'version': version,
      'seances': sessions,
    }, bearerToken: token);
    if (response.statusCode == 401) _adminToken = null;
    if (response.statusCode == 409) {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['version'] is! int) {
        throw const FormatException(
          'Version conflict response has an invalid shape',
        );
      }
      final currentVersion = decoded['version'] as int;
      _versions[selection.cle] = currentVersion;
      throw PlanningVersionConflict(currentVersion);
    }
    _checkSuccess(response);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['version'] is! int) {
      throw const FormatException(
        'Schedule update response has an invalid shape',
      );
    }
    _versions[selection.cle] = decoded['version'] as int;
  }

  Future<Map<String, dynamic>?> chargerEtatPublic() async {
    final response = await _get('/api/v1/app-state');
    _checkSuccess(response);
    _revisionEtatPartage = _lireRevisionEtat(response);
    return _decodeApplicationState(response);
  }

  Future<Map<String, dynamic>?> chargerEtatAdmin() async {
    final token = _requireAdminToken();
    final response = await _get('/api/v1/admin/app-state', bearerToken: token);
    if (response.statusCode == 401) _adminToken = null;
    _checkSuccess(response);
    _revisionEtatPartage = _lireRevisionEtat(response);
    return _decodeApplicationState(response);
  }

  Future<void> enregistrerEtat(
    Map<String, Object?> state, {
    int? revision,
  }) async {
    final token = _requireAdminToken();
    final revisionAttendue = revision ?? _revisionEtatPartage;
    final response = await _sendJson('PUT', '/api/v1/admin/app-state', {
      'state': state,
      'revision': revisionAttendue,
    }, bearerToken: token);
    if (response.statusCode == 401) _adminToken = null;
    if (response.statusCode == 409) {
      _revisionEtatPartage = _lireRevisionEtat(response);
    }
    _checkSuccess(response);
    _revisionEtatPartage = _lireRevisionEtat(response);
  }

  int _lireRevisionEtat(http.Response response) {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['revision'] is! int) {
      throw const FormatException(
        'Application state revision response has an invalid shape',
      );
    }
    return decoded['revision'] as int;
  }

  Future<void> modifierCodeAdmin(String code) async {
    final token = _requireAdminToken();
    final response = await _sendJson('PUT', '/api/v1/admin/access-code', {
      'code': code,
    }, bearerToken: token);
    if (response.statusCode == 401) _adminToken = null;
    _checkSuccess(response);
  }

  void fermerSessionAdmin() {
    _adminToken = null;
  }

  String _requireAdminToken() {
    final token = _adminToken;
    if (token == null) {
      throw StateError(
        'Connectez-vous comme administrateur avant de continuer',
      );
    }
    return token;
  }

  Map<String, dynamic>? _decodeApplicationState(http.Response response) {
    _checkSuccess(response);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> ||
        (decoded['state'] != null &&
            decoded['state'] is! Map<String, dynamic>)) {
      throw const FormatException(
        'Application state API response has an invalid shape',
      );
    }
    final state = decoded['state'];
    return state == null ? null : Map<String, dynamic>.from(state as Map);
  }

  Future<http.Response> _get(
    String path, {
    Map<String, String>? queryParameters,
    String? bearerToken,
  }) async {
    final uri = _uri(path, queryParameters: queryParameters);
    final headers = <String, String>{};
    if (bearerToken != null) headers['Authorization'] = 'Bearer $bearerToken';
    final response = await _requeteAvecDelai(
      client?.get(uri, headers: headers) ?? http.get(uri, headers: headers),
    );
    if (response.statusCode == 401 && bearerToken != null) _adminToken = null;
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
    return _requeteAvecDelai(request);
  }

  Future<T> _requeteAvecDelai<T>(Future<T> request) async {
    try {
      return await request.timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ScheduleNetworkException();
    } on http.ClientException {
      throw const ScheduleNetworkException();
    }
  }

  Uri _uri(String path, {Map<String, String>? queryParameters}) {
    final baseUri = _baseUri;
    final motif = motifIndisponibilite;
    if (baseUri == null || motif != null) {
      throw StateError(motif ?? 'Configurez SCHEDULE_API_URL.');
    }
    return baseUri.replace(path: path, queryParameters: queryParameters);
  }

  void _checkSuccess(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401) {
        throw const ExpiredAdminSessionApiException();
      }
      throw ScheduleApiException(response.statusCode);
    }
  }
}

class ApiPlanningSnapshot {
  const ApiPlanningSnapshot({required this.catalogue, required this.seances});

  final PlanningCatalogue catalogue;
  final List<Seance> seances;
}

class ExpiredAdminSessionApiException extends ScheduleApiException
    implements SessionAdministrateurExpiree {
  const ExpiredAdminSessionApiException() : super(401);
}

class ScheduleApiException implements Exception {
  const ScheduleApiException(this.statusCode);

  final int statusCode;

  @override
  String toString() => switch (statusCode) {
    401 => 'Session administrateur expirée. Reconnectez-vous.',
    409 => 'Conflit détecté par le serveur. Actualisez le planning.',
    429 => 'Trop de tentatives. Réessayez plus tard.',
    _ => 'Erreur du serveur (HTTP $statusCode).',
  };
}

class ScheduleNetworkException extends SourceIndisponibleException {
  const ScheduleNetworkException();

  @override
  String toString() =>
      'Connexion au serveur impossible. Vérifiez le réseau puis réessayez.';
}
