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
  '08:00 - 09:45',
  '08:00 - 10:00',
  '08:00 - 12:00',
  '08:15 - 09:45',
  '08:15 - 10:15',
  '09:00 - 10:00',
  '09:00 - 12:00',
  '10:00 - 11:00',
  '10:00 - 11:45',
  '10:00 - 12:00',
  '10:00 - 13:00',
  '10:30 - 12:30',
  '12:00 - 13:00',
  '12:00 - 14:00',
  '12:30 - 14:00',
  '14:00 - 15:00',
  '14:00 - 16:00',
  '14:15 - 15:45',
  '15:00 - 17:00',
  '16:00 - 17:00',
  '16:00 - 18:00',
  '16:15 - 18:15',
  '17:00 - 19:00',
  '18:00 - 19:00',
];

/// Formate une heure stockée sous la forme « HH:mm » pour l'affichage.
String formaterHeure(String heure) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(heure.trim());
  if (match == null) return heure;
  final heures = int.parse(match.group(1)!);
  final minutes = int.parse(match.group(2)!);
  if (heures > 23 || minutes > 59) return heure;
  return minutes == 0 ? '${heures}h' : '${heures}h$minutes';
}

/// Formate un créneau stocké sous la forme « HH:mm - HH:mm » pour l'affichage.
String formaterHoraire(String horaire) {
  final match = RegExp(r'^\s*(\d{1,2}:\d{2})\s*-\s*(\d{1,2}:\d{2})\s*$')
      .firstMatch(horaire);
  if (match == null) return horaire;
  return '${formaterHeure(match.group(1)!)} - '
      '${formaterHeure(match.group(2)!)}';
}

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
/// Les journées vides sont conservées : la structure d'origine fait foi.
PlanningParJour copierPlanning(PlanningParJour planning) => {
  for (final entree in planning.entries)
    entree.key: List<Seance>.of(entree.value)
      ..sort((a, b) => a.horaire.compareTo(b.horaire)),
};

/// Modifications détectées entre deux versions du planning (fiche §5) :
/// changement de salle, annulation, rétablissement.
sealed class ModificationPlanning {
  const ModificationPlanning({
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

class SalleChangee extends ModificationPlanning {
  const SalleChangee({
    required super.ancienJour,
    required super.ancienne,
    required super.nouveauJour,
    required super.nouvelle,
  });
}

class AnnulationSeance extends ModificationPlanning {
  const AnnulationSeance({
    required super.ancienJour,
    required super.ancienne,
    required super.nouveauJour,
    required super.nouvelle,
  });
}

class RetablissementSeance extends ModificationPlanning {
  const RetablissementSeance({
    required super.ancienJour,
    required super.ancienne,
    required super.nouveauJour,
    required super.nouvelle,
  });
}

/// Compare avant/après et génère les modifications à signaler en alertes.
List<ModificationPlanning> detecterModifications(
  PlanningParJour ancien,
  PlanningParJour nouveau,
) {
  final modifications = <ModificationPlanning>[];
  for (final changement in detecterChangementsSalle(ancien, nouveau)) {
    modifications.add(
      SalleChangee(
        ancienJour: changement.ancienJour,
        ancienne: changement.ancienne,
        nouveauJour: changement.nouveauJour,
        nouvelle: changement.nouvelle,
      ),
    );
  }

  final anciennes = <String, (int, Seance)>{};
  for (final journee in ancien.entries) {
    for (final seance in journee.value) {
      anciennes[_cleIdentiteSeance(journee.key, seance)] = (
        journee.key,
        seance,
      );
    }
  }
  for (final journee in nouveau.entries) {
    for (final seance in journee.value) {
      final precedente = anciennes[_cleIdentiteSeance(journee.key, seance)];
      if (precedente == null) continue;
      final etaitAnnulee = precedente.$2.annulee;
      final estAnnulee = seance.annulee;
      if (!etaitAnnulee && estAnnulee) {
        modifications.add(
          AnnulationSeance(
            ancienJour: precedente.$1,
            ancienne: precedente.$2,
            nouveauJour: journee.key,
            nouvelle: seance,
          ),
        );
      } else if (etaitAnnulee && !estAnnulee) {
        modifications.add(
          RetablissementSeance(
            ancienJour: precedente.$1,
            ancienne: precedente.$2,
            nouveauJour: journee.key,
            nouvelle: seance,
          ),
        );
      }
    }
  }
  return modifications;
}

/// Statut en direct d'une séance par rapport à l'heure courante (fiche §5).
enum StatutSeance { enCours, aVenir, passee }

/// Position d'un horaire par rapport à [maintenant].
StatutSeance statutHoraire(String horaire, DateTime maintenant) {
  final heures = lireHoraire(horaire);
  if (heures == null) return StatutSeance.passee;
  final minutes = maintenant.hour * 60 + maintenant.minute;
  if (minutes < heures.debut) return StatutSeance.aVenir;
  if (minutes >= heures.fin) return StatutSeance.passee;
  return StatutSeance.enCours;
}

/// Valeur non encore définie par l'administration (salle ou enseignant).
bool valeurGenerique(String valeur) {
  final texte = normaliser(texte: valeur);
  return texte.contains('confirmer') ||
      texte.contains('definir') ||
      texte.contains('provisoire') ||
      texte.trim().isEmpty;
}

String normaliser({required String texte}) => texte
    .toLowerCase()
    .replaceAll(RegExp(r'[éèêë]'), 'e')
    .replaceAll(RegExp(r'[àâä]'), 'a')
    .replaceAll(RegExp(r'[ùûü]'), 'u')
    .replaceAll(RegExp(r'[ôö]'), 'o')
    .replaceAll(RegExp(r'[îï]'), 'i')
    .replaceAll(RegExp(r'[ç]'), 'c');

/// Collision détectée par l'administration en temps réel (fiche §4 écran 8) :
/// même groupe, même salle non générique ou même enseignant nommé sur des
/// créneaux qui se chevauchent. Les séances annulées sont ignorées.
class Collision {
  const Collision({
    required this.cleA,
    required this.seanceA,
    required this.cleB,
    required this.seanceB,
    required this.motif,
  });

  final String cleA;
  final Seance seanceA;
  final String cleB;
  final Seance seanceB;
  final String motif;

  @override
  String toString() =>
      '$motif : $cleA (${seanceA.horaire} ${seanceA.matiere}) vs '
      '$cleB (${seanceB.horaire} ${seanceB.matiere})';
}

/// Détection globale des collisions sur tous les plannings enregistrés.
List<Collision> detecterCollisions(
  Map<String, PlanningParJour> planningsParCle,
) {
  final collisions = <Collision>[];
  final cles = planningsParCle.keys.toList()..sort();
  for (var a = 0; a < cles.length; a++) {
    for (var b = a; b < cles.length; b++) {
      final cleA = cles[a];
      final cleB = cles[b];
      final planningA = planningsParCle[cleA]!;
      final planningB = planningsParCle[cleB]!;
      final joursCommuns = planningA.keys.toSet().intersection(
        planningB.keys.toSet(),
      );
      for (final jour in joursCommuns) {
        for (final seanceA in planningA[jour]!) {
          for (final seanceB in planningB[jour]!) {
            if (identical(seanceA, seanceB)) continue;
            if (cleA == cleB && identical(seanceA, seanceB)) continue;
            if (cleA != cleB && _seanceIdentiqueDansGroupes(seanceA, seanceB)) {
              continue;
            }
            // Une séance annulée libère le groupe, la salle et l'enseignant.
            if (seanceA.annulee || seanceB.annulee) continue;
            if (!horairesSeChevauchent(seanceA.horaire, seanceB.horaire)) {
              continue;
            }
            if (cleA == cleB) {
              collisions.add(
                Collision(
                  cleA: cleA,
                  seanceA: seanceA,
                  cleB: cleB,
                  seanceB: seanceB,
                  motif: 'groupe',
                ),
              );
              continue;
            }
            if (!valeurGenerique(seanceA.salle) &&
                !valeurGenerique(seanceB.salle) &&
                seanceA.salle == seanceB.salle) {
              collisions.add(
                Collision(
                  cleA: cleA,
                  seanceA: seanceA,
                  cleB: cleB,
                  seanceB: seanceB,
                  motif: 'salle',
                ),
              );
            }
            if (!valeurGenerique(seanceA.enseignant) &&
                !valeurGenerique(seanceB.enseignant) &&
                seanceA.enseignant == seanceB.enseignant) {
              collisions.add(
                Collision(
                  cleA: cleA,
                  seanceA: seanceA,
                  cleB: cleB,
                  seanceB: seanceB,
                  motif: 'enseignant',
                ),
              );
            }
          }
        }
      }
    }
  }
  return collisions;
}

bool _seanceIdentiqueDansGroupes(Seance a, Seance b) =>
    a.filiere == b.filiere &&
    a.semestre == b.semestre &&
    a.type == b.type &&
    a.matiere == b.matiere &&
    a.enseignant == b.enseignant &&
    a.horaire == b.horaire &&
    a.salle == b.salle &&
    a.ancienneSalle == b.ancienneSalle &&
    a.annulee == b.annulee &&
    a.estimee == b.estimee &&
    a.date == b.date;
