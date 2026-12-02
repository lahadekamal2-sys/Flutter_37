/// Une ligne de l'historique des notifications.
class Alerte {
  const Alerte({required this.titre, required this.detail, required this.date});

  final String titre;
  final String detail;
  final DateTime date;

  Map<String, Object?> toMap() => {
    'titre': titre,
    'detail': detail,
    'date': date.toIso8601String(),
  };

  factory Alerte.fromMap(Map<String, Object?> map) => Alerte(
    titre: map['titre'] as String,
    detail: map['detail'] as String,
    date: DateTime.parse(map['date'] as String),
  );
}
