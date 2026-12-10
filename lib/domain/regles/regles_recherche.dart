/// Recherche métier dans les séances. Dart pur : aucune dépendance Flutter.
library;

import '../entities/seance.dart';
import '../repositories.dart';

/// Normalise les accents, la casse et les espaces pour une recherche tolérante.
String normaliserTexteRecherche(String texte) {
  var resultat = texte.toLowerCase().trim();
  const remplacements = <String, String>{
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ä': 'a',
    'ã': 'a',
    'ç': 'c',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ñ': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'ö': 'o',
    'õ': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ý': 'y',
    'ÿ': 'y',
    'œ': 'oe',
    'æ': 'ae',
  };
  for (final entree in remplacements.entries) {
    resultat = resultat.replaceAll(entree.key, entree.value);
  }
  return resultat.replaceAll(RegExp(r'\s+'), ' ');
}

/// Retourne les séances dont la matière, l'enseignant ou la salle contient
/// [requete] (fiche §4 — écran 3 : « Matière, enseignant ou salle... »).
/// Une requête vide retourne toutes les séances du planning.
List<Seance> rechercherSeances(PlanningParJour planning, String requete) {
  final terme = normaliserTexteRecherche(requete);
  final seances = planning.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return [
    for (final journee in seances)
      for (final seance in journee.value)
        if (terme.isEmpty ||
            normaliserTexteRecherche(seance.matiere).contains(terme) ||
            normaliserTexteRecherche(seance.enseignant).contains(terme) ||
            normaliserTexteRecherche(seance.salle).contains(terme))
          seance,
  ];
}
