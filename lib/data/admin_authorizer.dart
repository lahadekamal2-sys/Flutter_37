import '../domain/repositories.dart';

/// Accès de démonstration : le code vient du fichier `.env`, non suivi par Git.
/// Il reste intégré à l'application compilée : ce n'est pas une vraie sécurité.
class LocalAdminAuthorizer implements AdminAuthorizer {
  const LocalAdminAuthorizer({String? codeAttendu})
    : _codeAttendu = codeAttendu ?? const String.fromEnvironment('ADMIN_CODE');

  final String _codeAttendu;

  @override
  String? get motifIndisponibilite => _codeAttendu.isEmpty
      ? 'Aucun code admin configuré. Lancez l’application avec '
            '--dart-define-from-file=.env'
      : null;

  @override
  Future<bool> verifierCode(String code) async =>
      _codeAttendu.isNotEmpty && code.trim() == _codeAttendu;
}
