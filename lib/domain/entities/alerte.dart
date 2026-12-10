/// Une ligne de l'historique des notifications.
///
/// Le type pilote l'icône et la couleur dans le centre d'alertes
/// (fiche §4 — écran 5) : changement de salle (ambre), annulation (rouge),
/// rétablissement/rappel (vert), annonce (bleue).
enum TypeAlerte { salle, annulation, retablissement, annonce, rappel, test }

TypeAlerte typeAlerteDepuisNom(String? nom) => switch (nom) {
  'salle' => TypeAlerte.salle,
  'annulation' => TypeAlerte.annulation,
  'retablissement' => TypeAlerte.retablissement,
  'annonce' => TypeAlerte.annonce,
  'rappel' => TypeAlerte.rappel,
  'test' => TypeAlerte.test,
  _ => TypeAlerte.rappel,
};

class Alerte {
  const Alerte({
    required this.titre,
    required this.detail,
    required this.date,
    this.lue = false,
    this.type = TypeAlerte.rappel,
    this.jour,
    this.horaire,
    this.matiere,
  });

  final String titre;
  final String detail;
  final DateTime date;
  final bool lue;
  final TypeAlerte type;

  /// Rattachement optionnel à une séance → bouton « Voir la séance ».
  final int? jour;
  final String? horaire;
  final String? matiere;

  bool get rattachee => jour != null && horaire != null && matiere != null;

  Alerte copyWith({bool? lue}) => Alerte(
    titre: titre,
    detail: detail,
    date: date,
    lue: lue ?? this.lue,
    type: type,
    jour: jour,
    horaire: horaire,
    matiere: matiere,
  );

  Map<String, Object?> toMap() => {
    'titre': titre,
    'detail': detail,
    'date': date.toIso8601String(),
    'lue': lue,
    'type': type.name,
    'jour': jour,
    'horaire': horaire,
    'matiere': matiere,
  };

  factory Alerte.fromMap(Map<String, Object?> map) => Alerte(
    titre: map['titre'] as String,
    detail: map['detail'] as String,
    date: DateTime.parse(map['date'] as String),
    lue: map['lue'] as bool? ?? false,
    type: typeAlerteDepuisNom(map['type'] as String?),
    jour: (map['jour'] as num?)?.toInt(),
    horaire: map['horaire'] as String?,
    matiere: map['matiere'] as String?,
  );
}
