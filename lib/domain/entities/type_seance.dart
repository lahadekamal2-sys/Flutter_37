enum TypeSeance {
  cm('CM'),
  cours('Cours'),
  td('TD'),
  tp('TP');

  const TypeSeance(this.code);

  final String code;

  static TypeSeance? depuisCode(String code) {
    for (final type in TypeSeance.values) {
      if (type.code == code) return type;
    }
    return null;
  }
}