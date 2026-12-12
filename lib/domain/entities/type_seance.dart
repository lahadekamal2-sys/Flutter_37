/// Nature d'une séance : cours magistral, travaux dirigés ou travaux pratiques.
///
/// Les données stockent le code texte (`CM`, `TD`, `TP`) ; d'anciennes données
/// ou des imports écrivent aussi « Cours ». [depuis] accepte les deux.
enum TypeSeance {
  cours('CM'),
  td('TD'),
  tp('TP');

  const TypeSeance(this.code);

  /// Code stocké dans les plannings.
  final String code;

  /// `null` si [valeur] n'est pas un type connu.
  static TypeSeance? depuis(String valeur) =>
      switch (valeur.trim().toUpperCase()) {
        'CM' || 'COURS' => TypeSeance.cours,
        'TD' => TypeSeance.td,
        'TP' => TypeSeance.tp,
        _ => null,
      };
}
