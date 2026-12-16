bool horaireValide(String horaire) {
  return heureFinApresDebut(horaire);
}

/// Vérifie que l'heure de fin est strictement après le début.
bool heureFinApresDebut(String horaire) {
  final match = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*-\s*(\d{1,2}):(\d{2})\s*$')
      .firstMatch(horaire);

  if (match == null) return false;

  final debutHeure = int.parse(match.group(1)!);
  final debutMinute = int.parse(match.group(2)!);
  final finHeure = int.parse(match.group(3)!);
  final finMinute = int.parse(match.group(4)!);

  if (debutHeure > 23 || finHeure > 23 || debutMinute > 59 || finMinute > 59) {
    return false;
  }

  final debut = debutHeure * 60 + debutMinute;
  final fin = finHeure * 60 + finMinute;

  return fin > debut;
}

bool champObligatoireValide(String? valeur) {
  return valeur != null && valeur.trim().isNotEmpty;
}
