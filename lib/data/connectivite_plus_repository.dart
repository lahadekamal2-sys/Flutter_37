import 'package:connectivity_plus/connectivity_plus.dart';

import '../domain/repositories.dart';

class ConnectivitePlusRepository implements EtatReseauRepository {
  ConnectivitePlusRepository({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Stream<bool> get changements =>
      _connectivity.onConnectivityChanged.map(_estDisponible);

  @override
  Future<bool> get reseauDisponible async =>
      _estDisponible(await _connectivity.checkConnectivity());

  bool _estDisponible(List<ConnectivityResult> resultats) =>
      resultats.any((resultat) => resultat != ConnectivityResult.none);
}
