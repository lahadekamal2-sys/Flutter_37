/// Un local (salle) du campus connu de l'administration — fiche §4 écran 8,
/// onglet Locaux : nom, bâtiment, étage, capacité, bloc du plan campus.
class LocalSalle {
  const LocalSalle({
    this.id,
    required this.nom,
    required this.batiment,
    required this.etage,
    required this.capacite,
    this.bloc = 1,
  });

  final int? id;
  final String nom;
  final String batiment;
  final String etage;
  final int capacite;
  final int bloc;

  Map<String, Object?> toMap() => {
    'id': id,
    'nom': nom,
    'batiment': batiment,
    'etage': etage,
    'capacite': capacite,
    'bloc': bloc,
  };

  factory LocalSalle.fromMap(Map<String, Object?> map) => LocalSalle(
    id: (map['id'] as num?)?.toInt(),
    nom: map['nom'] as String,
    batiment: map['batiment'] as String,
    etage: map['etage'] as String,
    capacite: (map['capacite'] as num?)?.toInt() ?? 0,
    bloc: (map['bloc'] as num?)?.toInt() ?? 1,
  );

  LocalSalle copyWith({int? capacite, String? etage, String? batiment}) =>
      LocalSalle(
        id: id,
        nom: nom,
        batiment: batiment ?? this.batiment,
        etage: etage ?? this.etage,
        capacite: capacite ?? this.capacite,
        bloc: bloc,
      );
}

/// Une entrée du journal d'audit (onglet Aperçu, activité récente).
class EntreeJournal {
  const EntreeJournal({
    this.id,
    required this.action,
    required this.cible,
    required this.date,
  });

  final int? id;
  final String action;
  final String cible;
  final DateTime date;

  Map<String, Object?> toMap() => {
    'id': id,
    'action': action,
    'cible': cible,
    'date': date.toIso8601String(),
  };

  factory EntreeJournal.fromMap(Map<String, Object?> map) => EntreeJournal(
    id: (map['id'] as num?)?.toInt(),
    action: map['action'] as String,
    cible: map['cible'] as String,
    date: DateTime.parse(map['date'] as String),
  );
}
