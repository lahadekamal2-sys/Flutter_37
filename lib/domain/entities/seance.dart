import 'type_seance.dart';
import 'jour_semaine.dart';

/// Une séance de l'emploi du temps (cours, TD ou TP).
class Seance {
  const Seance({
    this.id,
    this.filiere = '',
    this.semestre = '',
    this.groupe = '',
    required this.type,
    required this.matiere,
    required this.enseignant,
    required this.horaire,
    required this.salle,
    this.ancienneSalle,
    this.annulee = false,
    this.estimee = false,
    this.jour,
    this.date,
  });

  final int? id;
  final String filiere;
  final String semestre;
  final String groupe;
  final String type;
  final String matiere;
  final String enseignant;
  final String horaire;
  final String salle;
  final String? ancienneSalle;

  /// Séance annulée par l'administration (fiche §4 — détail, tuiles barrées).
  final bool annulee;

  /// Brouillon dont les horaires/salles doivent encore être confirmés.
  final bool estimee;
  final int? jour;
  JourSemaine? get jourSemaine =>
    jour == null ? null : JourSemaine.depuisIndex(jour!);
  final DateTime? date;

  /// Le type de séance, ou `null` si le texte stocké n'est pas reconnu.
  TypeSeance? get typeSeance => TypeSeance.depuis(type);

  Map<String, Object?> toMap() => {
    'id': id,
    'filiere': filiere,
    'semestre': semestre,
    'groupe': groupe,
    'type': type,
    'matiere': matiere,
    'enseignant': enseignant,
    'horaire': horaire,
    'salle': salle,
    'ancienneSalle': ancienneSalle,
    'annulee': annulee ? 1 : 0,
    'estimee': estimee ? 1 : 0,
    'jour': jour,
    'date': date?.toIso8601String(),
  };

  factory Seance.fromMap(Map<String, Object?> map) => Seance(
    id: (map['id'] as num?)?.toInt(),
    filiere: map['filiere'] as String? ?? '',
    semestre: map['semestre'] as String? ?? '',
    groupe: map['groupe'] as String? ?? '',
    type: map['type'] as String,
    matiere: map['matiere'] as String,
    enseignant: map['enseignant'] as String,
    horaire: map['horaire'] as String,
    salle: map['salle'] as String,
    ancienneSalle: map['ancienneSalle'] as String?,
    annulee: map['annulee'] is bool
        ? map['annulee'] as bool
        : (map['annulee'] as num?)?.toInt() == 1,
    estimee: map['estimee'] is bool
        ? map['estimee'] as bool
        : (map['estimee'] as num?)?.toInt() == 1,
    jour: (map['jour'] as num?)?.toInt(),
    date: map['date'] == null ? null : DateTime.parse(map['date'] as String),
  );

  Seance copyWith({
    int? id,
    String? filiere,
    String? semestre,
    String? groupe,
    String? type,
    String? matiere,
    String? enseignant,
    String? horaire,
    String? salle,
    String? ancienneSalle,
    bool? annulee,
    bool? estimee,
    int? jour,
    DateTime? date,
  }) {
    return Seance(
      id: id ?? this.id,
      filiere: filiere ?? this.filiere,
      semestre: semestre ?? this.semestre,
      groupe: groupe ?? this.groupe,
      type: type ?? this.type,
      matiere: matiere ?? this.matiere,
      enseignant: enseignant ?? this.enseignant,
      horaire: horaire ?? this.horaire,
      salle: salle ?? this.salle,
      ancienneSalle: ancienneSalle ?? this.ancienneSalle,
      annulee: annulee ?? this.annulee,
      estimee: estimee ?? this.estimee,
      jour: jour ?? this.jour,
      date: date ?? this.date,
    );
  }
}
