import '../domain/repositories.dart';

/// Autorisation locale réservée à la démonstration et au développement.
/// La production doit utiliser [ApiPlanningRepository].
class LocalAdminAuthorizer implements AdminAuthorizer {
  const LocalAdminAuthorizer(this._codeAttendu);

  final String _codeAttendu;

  @override
  String? get motifIndisponibilite => _codeAttendu.isEmpty
      ? 'La gestion locale est désactivée. Connectez-vous au serveur pour administrer les données.'
      : null;

  @override
  Future<bool> verifierCode(String code) async =>
      _codeAttendu.isNotEmpty && code.trim() == _codeAttendu;
}
