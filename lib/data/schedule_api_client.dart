import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/repositories.dart';

const _tokenKey = 'schedule_admin_token';

abstract interface class AdminTokenStorage {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

class SecureAdminTokenStorage implements AdminTokenStorage {
  const SecureAdminTokenStorage({this.storage = const FlutterSecureStorage()});

  final FlutterSecureStorage storage;

  @override
  Future<String?> read() => storage.read(key: _tokenKey);

  @override
  Future<void> write(String token) =>
      storage.write(key: _tokenKey, value: token);

  @override
  Future<void> clear() => storage.delete(key: _tokenKey);
}

class ScheduleApiException implements Exception {
  const ScheduleApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details,
  });

  final int statusCode;
  final String code;
  final String message;
  final Object? details;

  @override
  String toString() => 'ScheduleApiException($statusCode, $code): $message';
}

class ScheduleApiConnectionException implements Exception {
  const ScheduleApiConnectionException(this.cause);

  final Object cause;

  @override
  String toString() => 'Connexion à l’API impossible : $cause';
}

class RemotePlanning {
  const RemotePlanning({required this.planning, required this.updatedAt});

  final PlanningParJour planning;
  final DateTime? updatedAt;
}

class ScheduleApiClient {
  ScheduleApiClient({
    required Uri baseUri,
    required this.tokenStorage,
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
  }) : _baseUri = _validateBaseUri(baseUri),
       _client = client ?? http.Client(),
       _ownsClient = client == null;

  final Uri _baseUri;
  final AdminTokenStorage tokenStorage;
  final http.Client _client;
  final bool _ownsClient;
  final Duration timeout;

  static Uri _validateBaseUri(Uri uri) {
    if (!uri.hasAuthority ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw ArgumentError.value(
        uri,
        'baseUri',
        'Must be an HTTP(S) API origin.',
      );
    }
    return uri;
  }

  Future<PlanningCatalogue> chargerCatalogue() async {
    final response = await _request('GET', _endpoint('catalog'));
    final decoded = _decodeObject(response.body);
    final items = decoded['items'];
    if (items is! List) {
      throw const FormatException('Le catalogue reçu est invalide.');
    }
    final catalogue = <String, Map<String, List<String>>>{};
    for (final item in items) {
      if (item is! Map<String, dynamic> ||
          item['filiere'] is! String ||
          item['semestre'] is! String ||
          item['groupe'] is! String) {
        throw const FormatException(
          'Une entrée du catalogue reçu est invalide.',
        );
      }
      catalogue
          .putIfAbsent(item['filiere'] as String, () => {})
          .putIfAbsent(item['semestre'] as String, () => [])
          .add(item['groupe'] as String);
    }
    return catalogue;
  }

  Future<RemotePlanning> chargerPlanning(Selection selection) async {
    final uri = _endpoint(
      'schedules',
      queryParameters: {
        'filiere': selection.filiere,
        'semestre': selection.semestre,
        'groupe': selection.groupe,
      },
    );
    final response = await _request('GET', uri);
    final decoded = _decodeObject(response.body);
    final updatedAtRaw = decoded['updatedAt'];
    final updatedAt = updatedAtRaw == null
        ? null
        : DateTime.tryParse(updatedAtRaw as String)?.toUtc();
    if (updatedAtRaw != null && updatedAt == null) {
      throw const FormatException('La date du planning reçu est invalide.');
    }
    final rawSessions = decoded['seances'];
    if (rawSessions is! List) {
      throw const FormatException('Les séances reçues sont invalides.');
    }
    final planning = <int, List<Seance>>{};
    for (final rawSession in rawSessions) {
      if (rawSession is! Map<String, dynamic> || rawSession['jour'] is! num) {
        throw const FormatException(
          'Une séance reçue ne contient pas de jour valide.',
        );
      }
      final session = Seance.fromMap(Map<String, Object?>.from(rawSession));
      planning.putIfAbsent(session.jour!, () => []).add(session);
    }
    return RemotePlanning(planning: planning, updatedAt: updatedAt);
  }

  Future<DateTime> enregistrerPlanning(
    Selection selection,
    PlanningParJour planning,
  ) async {
    // Le serveur refuse tout champ inconnu : on n'envoie que le contrat de
    // l'API (la filière, le semestre et le groupe sont au niveau supérieur).
    final sessions = [
      for (final day in planning.entries)
        for (final session in day.value)
          {
            if (session.id != null) 'id': session.id,
            'jour': day.key,
            'type': session.type,
            'matiere': session.matiere,
            'enseignant': session.enseignant,
            'horaire': session.horaire,
            'salle': session.salle,
            if (session.ancienneSalle != null &&
                session.ancienneSalle!.isNotEmpty)
              'ancienneSalle': session.ancienneSalle,
            'annulee': session.annulee,
            'estimee': session.estimee,
            if (session.date != null)
              'date': session.date!.toUtc().toIso8601String(),
          },
    ];
    final response = await _request(
      'PUT',
      _endpoint('schedules'),
      authenticated: true,
      body: {
        'filiere': selection.filiere,
        'semestre': selection.semestre,
        'groupe': selection.groupe,
        'seances': sessions,
      },
    );
    final updatedAt = _decodeObject(response.body)['updatedAt'];
    if (updatedAt is! String) {
      throw const FormatException('La date de mise à jour est absente.');
    }
    final parsed = DateTime.tryParse(updatedAt)?.toUtc();
    if (parsed == null) {
      throw const FormatException('La date de mise à jour est invalide.');
    }
    return parsed;
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    final response = await _request(
      'POST',
      _endpoint('admin/login'),
      body: {'username': username, 'password': password},
    );
    final decoded = _decodeObject(response.body);
    final token = decoded['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('Le jeton de session est absent.');
    }
    await tokenStorage.write(token);
  }

  Future<void> loginLegacy(String code) async {
    final response = await _request(
      'POST',
      _endpoint('admin/session'),
      body: {'code': code},
    );
    final decoded = _decodeObject(response.body);
    final token = decoded['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('Le jeton de session est absent.');
    }
    await tokenStorage.write(token);
  }

  Future<void> logout() async {
    try {
      await _request('POST', _endpoint('admin/logout'), authenticated: true);
    } on ScheduleApiException catch (error) {
      if (error.statusCode == 401) await tokenStorage.clear();
      rethrow;
    }
    await tokenStorage.clear();
  }

  Uri _endpoint(String path, {Map<String, String>? queryParameters}) {
    final basePath = _baseUri.path.replaceFirst(RegExp(r'/+$'), '');
    return _baseUri.replace(
      path: '$basePath/api/v1/$path',
      queryParameters: queryParameters,
    );
  }

  Future<http.Response> _request(
    String method,
    Uri uri, {
    bool authenticated = false,
    Object? body,
  }) async {
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    if (authenticated) {
      final token = await tokenStorage.read();
      if (token == null || token.isEmpty) {
        throw const ScheduleApiException(
          statusCode: 401,
          code: 'unauthorized',
          message: 'Aucune session administrateur active.',
        );
      }
      request.headers['Authorization'] = 'Bearer $token';
    }

    late final http.Response response;
    try {
      final streamed = await _client.send(request).timeout(timeout);
      response = await http.Response.fromStream(streamed).timeout(timeout);
    } on http.ClientException catch (error) {
      throw ScheduleApiConnectionException(error);
    } on TimeoutException catch (error) {
      throw ScheduleApiConnectionException(error);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _apiException(response);
    }
    return response;
  }

  ScheduleApiException _apiException(http.Response response) {
    try {
      final payload = _decodeObject(response.body);
      final error = payload['error'];
      if (error is Map<String, dynamic>) {
        return ScheduleApiException(
          statusCode: response.statusCode,
          code: error['code'] is String
              ? error['code'] as String
              : 'http_error',
          message: error['message'] is String
              ? error['message'] as String
              : 'La requête a échoué.',
          details: error['details'],
        );
      }
    } on FormatException {
      // The response can be a non-JSON proxy error.
    }
    return ScheduleApiException(
      statusCode: response.statusCode,
      code: 'http_error',
      message: 'La requête a échoué (HTTP ${response.statusCode}).',
    );
  }

  Map<String, dynamic> _decodeObject(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'La réponse de l’API doit être un objet JSON.',
      );
    }
    return decoded;
  }

  void close() {
    if (_ownsClient) _client.close();
  }
}
