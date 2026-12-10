/// Une ligne de l'historique des notifications.
class Alerte {
  const Alerte({
    required this.titre,
    required this.detail,
    required this.date,
    this.lue = false,
  });

  final String titre;
  final String detail;
  final DateTime date;
  final bool lue;

  Alerte copyWith({bool? lue}) =>
      Alerte(titre: titre, detail: detail, date: date, lue: lue ?? this.lue);

  Map<String, Object?> toMap() => {
    'titre': titre,
    'detail': detail,
    'date': date.toIso8601String(),
    'lue': lue,
  };

  factory Alerte.fromMap(Map<String, Object?> map) => Alerte(
    titre: map['titre'] as String,
    detail: map['detail'] as String,
    date: DateTime.parse(map['date'] as String),
    lue: map['lue'] as bool? ?? false,
  );
}
