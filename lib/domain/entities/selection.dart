/// Le choix d'un étudiant : filière, semestre et groupe.
class Selection {
  const Selection({
    required this.filiere,
    required this.semestre,
    required this.groupe,
  });

  final String filiere;
  final String semestre;
  final String groupe;

  /// Identifiant utilisé pour ranger les données sur l'appareil.
  String get cle => '$filiere|$semestre|$groupe';

  @override
  bool operator ==(Object other) =>
      other is Selection &&
      other.filiere == filiere &&
      other.semestre == semestre &&
      other.groupe == groupe;

  @override
  int get hashCode => Object.hash(filiere, semestre, groupe);
}
