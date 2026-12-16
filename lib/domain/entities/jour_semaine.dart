enum JourSemaine {
  lundi('Lundi'),
  mardi('Mardi'),
  mercredi('Mercredi'),
  jeudi('Jeudi'),
  vendredi('Vendredi'),
  samedi('Samedi');

  const JourSemaine(this.nom);

  final String nom;

  static JourSemaine? depuisIndex(int index) {
    for (final jour in JourSemaine.values) {
      if (jour.index == index) return jour;
    }
    return null;
  }
}