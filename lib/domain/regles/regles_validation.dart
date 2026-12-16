import 'regles_planning.dart';

/// Vérifie que l'heure de fin est après l'heure de début.
bool horaireValide(String horaire) {
  return lireHoraire(horaire) != null;
}

/// Vérifie que l'heure de fin est strictement après l'heure de début.
bool heureFinApresDebut(String horaire) {
  final heures = lireHoraire(horaire);
  if (heures == null) return false;

  return heures.fin > heures.debut;
}