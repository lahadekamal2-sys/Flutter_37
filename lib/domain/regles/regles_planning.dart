/// Règles métier du planning. Dart pur : aucune dépendance à Flutter.
library;

import '../entities/seance.dart';
import '../repositories.dart';

class ChangementSalle {
  const ChangementSalle({
    required this.ancienJour,
    required this.ancienne,
    required this.nouveauJour,
    required this.nouvelle,
  });

  final int ancienJour;
  final Seance ancienne;
  final int nouveauJour;
  final Seance nouvelle;
}

List<ChangementSalle> detecterChangementsSalle(
  PlanningParJour ancien,
  PlanningParJour nouveau,
) {
  final anciennes = <String, (int, Seance)>{};
  for (final journee in ancien.entries) {
    for (final seance in journee.value) {
      anciennes[_cleIdentiteSeance(journee.key, seance)] = (
        journee.key,
        seance,
      );
    }
  }

  final changements = <ChangementSalle>[];
  for (final journee in nouveau.entries) {
    for (final seance in journee.value) {
      final precedente = anciennes[_cleIdentiteSeance(journee.key, seance)];
      if (precedente != null && precedente.$2.salle != seance.salle) {
        changements.add(
          ChangementSalle(
            ancienJour: precedente.$1,
            ancienne: precedente.$2,
            nouveauJour: journee.key,
            nouvelle: seance,
          ),
        );
      }
    }
  }
  return changements;
}

String _cleIdentiteSeance(int jour, Seance seance) => seance.id == null
    ? '$jour|${seance.type}|${seance.matiere}|${seance.enseignant}|${seance.horaire}'
    : 'id:${seance.id}';

/// L'indice dans cette liste est le numéro de jour du planning (0 = lundi).
const joursSemaine = [
  'Lundi',
  'Mardi',
  'Mercredi',
  'Jeudi',
  'Vendredi',
  'Samedi',
];

/// Horaires proposés dans le formulaire de l'administrateur.
const creneauxProposes = [
  '08:00 - 09:00',
  '08:00 - 10:00',
  '08:00 - 12:00',
  '09:00 - 10:00',
  '09:00 - 12:00',
  '10:00 - 11:00',
  '10:00 - 12:00',
  '10:00 - 13:00',
  '12:00 - 13:00',
  '12:00 - 14:00',
  '14:00 - 15:00',
  '14:00 - 16:00',
  '15:00 - 17:00',
  '16:00 - 17:00',
  '16:00 - 18:00',
  '17:00 - 19:00',
  '18:00 - 19:00',
];

/// Début et fin d'un horaire « HH:MM - HH:MM », en minutes depuis minuit.
({int debut, int fin})? lireHoraire(String horaire) {
  final m = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*-\s*(\d{1,2}):(\d{2})\s*$')
      .firstMatch(horaire);
  if (m == null) return null;
  final valeurs = [for (var i = 1; i <= 4; i++) int.parse(m.group(i)!)];
  if (valeurs[0] > 23 || valeurs[2] > 23) return null;
  if (valeurs[1] > 59 || valeurs[3] > 59) return null;
  final debut = valeurs[0] * 60 + valeurs[1];
  final fin = valeurs[2] * 60 + valeurs[3];
  return fin > debut ? (debut: debut, fin: fin) : null;
}

bool horairesSeChevauchent(String a, String b) {
  final x = lireHoraire(a);
  final y = lireHoraire(b);
  if (x == null || y == null) return a == b;
  return x.debut < y.fin && y.debut < x.fin;
}

/// Première séance du jour qui occupe déjà tout ou partie de [horaire].
Seance? seanceEnConflit(
  Iterable<Seance> seancesDuJour,
  String horaire, {
  Seance? ignorer,
}) {
  for (final seance in seancesDuJour) {
    if (identical(seance, ignorer)) continue;
    if (horairesSeChevauchent(seance.horaire, horaire)) return seance;
  }
  return null;
}

/// Salle à afficher comme « ancienne » après une modification.
/// Revenir à la salle d'origine efface l'alerte.
String? ancienneSalleApresModification(Seance? avant, String nouvelleSalle) {
  if (avant == null) return null;
  final origine = avant.ancienneSalle;
  if (origine != null && origine.isNotEmpty) {
    return origine == nouvelleSalle ? null : origine;
  }
  return avant.salle == nouvelleSalle ? null : avant.salle;
}

bool salleModifiee(Seance seance) => seance.ancienneSalle?.isNotEmpty ?? false;

/// Les créneaux réellement présents dans le planning, dans l'ordre horaire.
List<String> creneauxAAfficher(PlanningParJour planning) {
  final creneaux = {
    for (final seances in planning.values)
      for (final seance in seances) seance.horaire,
  }.toList()..sort();
  return creneaux;
}

/// Copie modifiable dont chaque journée est triée par horaire.
PlanningParJour copierPlanning(PlanningParJour planning) => {
  for (final entree in planning.entries)
    if (entree.value.isNotEmpty)
      entree.key: List<Seance>.of(entree.value)
        ..sort((a, b) => a.horaire.compareTo(b.horaire)),
};
