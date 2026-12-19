/// Nature d'une séance : cours magistral, travaux dirigés ou travaux pratiques.
///
/// Les plannings stockent un code texte. `CM` est le code courant ; d'anciennes
/// données ou des imports écrivent « Cours ». Les deux valeurs désignent un
/// cours magistral : [estCours] les regroupe pour les filtres et l'affichage.
enum TypeSeance {
  cm('CM'),
  cours('Cours'),
  td('TD'),
  tp('TP');

  const TypeSeance(this.code);

  /// Code stocké dans les plannings.
  final String code;

  /// Vrai pour un cours magistral, quelle que soit son écriture (CM / Cours).
  bool get estCours => this == cm || this == cours;

  /// Correspondance exacte avec un code stocké, `null` si inconnu.
  static TypeSeance? depuisCode(String code) {
    for (final type in TypeSeance.values) {
      if (type.code == code) return type;
    }
    return null;
  }

  /// Version tolérante (espaces et casse ignorés), `null` si inconnu.
  static TypeSeance? depuis(String valeur) =>
      switch (valeur.trim().toUpperCase()) {
        'CM' => TypeSeance.cm,
        'COURS' => TypeSeance.cours,
        'TD' => TypeSeance.td,
        'TP' => TypeSeance.tp,
        _ => null,
      };
}
