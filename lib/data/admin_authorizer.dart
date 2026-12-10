import '../domain/repositories.dart';

/// Autorisation locale : le code est défini à la compilation via
/// `--dart-define=ADMIN_CODE=...` et n'est jamais enregistré sur l'appareil.
class LocalAdminAuthorizer implements AdminAuthorizer {
  const LocalAdminAuthorizer(this._codeAttendu);

  final String _codeAttendu;

  @override
  String? get motifIndisponibilite => _codeAttendu.isEmpty
      ? 'La gestion locale est désactivée : aucun code administrateur n’a été configuré.'
      : null;

  @override
  Future<bool> verifierCode(String code) async =>
      _codeAttendu.isNotEmpty && code.trim() == _codeAttendu;
}
