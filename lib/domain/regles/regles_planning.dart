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

/// Horaires proposés dans le formulaire de l'administrateur : les six créneaux
/// de 1 h 30 du jeu de départ, plus les créneaux de 1 h 45 et de 2 h déjà
/// utilisés. Cette liste ne sert qu'à proposer des choix : [lireHoraire] accepte
/// tout horaire bien formé, pour ne jamais rejeter des données existantes.
const creneauxProposes = [
  '08:15 - 09:45',
  '10:00 - 11:45',
  '14:15 - 15:45',
  '16:00 - 17:45',
  '08:00 - 09:45',
  '10:00 - 11:30',
  '11:45 - 13:15',
  '16:00 - 17:30',
  '16:00 - 18:00',
  '17:45 - 19:15',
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

/// Indice du jour de planning d'une date (0 = lundi) ; `null` le dimanche,
/// car le planning ne contient que du lundi au samedi.
int? indiceJourPlanning(DateTime date) {
  final indice = date.weekday - DateTime.monday;
  return indice < joursSemaine.length ? indice : null;
}

/// Jour affiché par défaut : aujourd'hui, ou le premier jour qui a des
/// séances quand on est dimanche (jour sans cours).
int jourParDefaut(PlanningParJour planning, DateTime maintenant) {
  final aujourdhui = indiceJourPlanning(maintenant);
  if (aujourdhui != null) return aujourdhui;
  for (var jour = 0; jour < joursSemaine.length; jour++) {
    if (planning[jour]?.isNotEmpty ?? false) return jour;
  }
  return 0;
}

/// Tri chronologique : compare l'heure de début, pas le texte de l'horaire
/// (« 9:00 - 10:00 » doit venir avant « 10:00 - 11:30 »).
int comparerHoraires(String a, String b) {
  final heuresA = lireHoraire(a);
  final heuresB = lireHoraire(b);
  if (heuresA == null || heuresB == null) return a.compareTo(b);
  return heuresA.debut.compareTo(heuresB.debut);
}

/// La séance en cours ou la prochaine à venir.
class ProchaineSeance {
  const ProchaineSeance({
    required this.jour,
    required this.seance,
    required this.minutesAvant,
    required this.enCours,
  });

  /// Numéro de jour du planning (0 = lundi).
  final int jour;
  final Seance seance;

  /// Minutes avant le début (0 si la séance est en cours).
  final int minutesAvant;
  final bool enCours;
}

/// Cherche, à partir de [maintenant], la séance en cours puis la prochaine
/// non annulée, jusqu'à une semaine plus tard. Les dates réelles sont
/// parcourues : le dimanche (sans cours) est sauté sans fausser le décompte.
ProchaineSeance? prochaineSeance(
  PlanningParJour planning,
  DateTime maintenant, {
  bool Function(Seance seance)? filtre,
}) {
  final minutesActuelles = maintenant.hour * 60 + maintenant.minute;
  for (var decalage = 0; decalage <= 7; decalage++) {
    final date = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day + decalage,
    );
    final jour = indiceJourPlanning(date);
    if (jour == null) continue;
    final seances = [
      for (final seance in planning[jour] ?? const <Seance>[])
        if (!seance.annulee && (filtre?.call(seance) ?? true)) seance,
    ]..sort((a, b) => comparerHoraires(a.horaire, b.horaire));
    for (final seance in seances) {
      final horaire = lireHoraire(seance.horaire);
      if (horaire == null) continue;
      if (decalage == 0 &&
          horaire.debut <= minutesActuelles &&
          minutesActuelles < horaire.fin) {
        return ProchaineSeance(
          jour: jour,
          seance: seance,
          minutesAvant: 0,
          enCours: true,
        );
      }
      final minutesAvant =
          decalage * 24 * 60 + horaire.debut - minutesActuelles;
      if (minutesAvant >= 0) {
        return ProchaineSeance(
          jour: jour,
          seance: seance,
          minutesAvant: minutesAvant,
          enCours: false,
        );
      }
    }
  }
  return null;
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

  void comparerSeances(
    String cleA,
    Seance seanceA,
    String cleB,
    Seance seanceB,
  ) {
    if (identical(seanceA, seanceB)) return;

    if (cleA != cleB && _seanceIdentiqueDansGroupes(seanceA, seanceB)) {
      return;
    }

    // Une séance annulée libère le groupe, la salle et l'enseignant.
    if (seanceA.annulee || seanceB.annulee) return;

    if (!horairesSeChevauchent(seanceA.horaire, seanceB.horaire)) return;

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
      return;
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

  for (var a = 0; a < cles.length; a++) {
    final cleA = cles[a];
    final planningA = planningsParCle[cleA]!;

    // Comparer les séances d'un même groupe une seule fois (i < j).
    for (final journee in planningA.entries) {
      final seances = journee.value;
      for (var i = 0; i < seances.length; i++) {
        for (var j = i + 1; j < seances.length; j++) {
          comparerSeances(cleA, seances[i], cleA, seances[j]);
        }
      }
    }

    // Comparer chaque paire de groupes une seule fois (a < b).
    for (var b = a + 1; b < cles.length; b++) {
      final cleB = cles[b];
      final planningB = planningsParCle[cleB]!;
      final joursCommuns = planningA.keys.toSet().intersection(
            planningB.keys.toSet(),
          );

      for (final jour in joursCommuns) {
        for (final seanceA in planningA[jour]!) {
          for (final seanceB in planningB[jour]!) {
            comparerSeances(cleA, seanceA, cleB, seanceB);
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

/// Séances maintenues qui se déroulent à l'instant [maintenant], tous groupes
/// confondus. [plannings] contient un planning par filière/semestre/groupe.
Iterable<Seance> seancesEnCours(
  Iterable<Map<int, List<Seance>>> plannings,
  DateTime maintenant,
) sync* {
  final jour = indiceJourPlanning(maintenant);
  if (jour == null) return;
  final minute = maintenant.hour * 60 + maintenant.minute;
  for (final planning in plannings) {
    for (final seance in planning[jour] ?? const <Seance>[]) {
      if (seance.annulee) continue;
      final horaire = lireHoraire(seance.horaire);
      if (horaire == null) continue;
      if (horaire.debut <= minute && minute < horaire.fin) yield seance;
    }
  }
}

/// Locaux libres à l'instant [maintenant] : aucun planning ne les occupe.
/// Retourne une liste vide s'il n'y a aucun cours en ce moment (le résultat
/// « tout est libre » n'aurait pas de sens hors des horaires de cours).
List<String> sallesLibres({
  required Iterable<String> locaux,
  required Iterable<Map<int, List<Seance>>> plannings,
  required DateTime maintenant,
}) {
  final enCours = seancesEnCours(plannings, maintenant).toList();
  if (enCours.isEmpty) return const [];
  final occupees = {
    for (final seance in enCours) normaliser(texte: seance.salle),
  };
  return [
    for (final nom in locaux)
      if (!occupees.contains(normaliser(texte: nom))) nom,
  ];
}

/// Horaire tel que les étudiants le voient (grille, détails, rappels) : le
/// créneau officiel du soir se termine à 17h45, mais comme certains
/// enseignants dépassent, on affiche « 18h ». L'administration, elle, garde
/// l'heure réelle via [formaterHoraire].
String horaireAffiche(String horaire) {
  final affiche = formaterHoraire(horaire);
  return affiche.endsWith(' - 17h45')
      ? '${affiche.substring(0, affiche.length - '17h45'.length)}18h'
      : affiche;
}

/// Tri « naturel » : D2 avant D12 (les nombres sont comparés comme des nombres).
int comparerNaturel(String a, String b) {
  final decouper = RegExp(r'(\d+|\D+)');
  final x = decouper.allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
  final y = decouper.allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
  for (var i = 0; i < x.length && i < y.length; i++) {
    final nx = int.tryParse(x[i]);
    final ny = int.tryParse(y[i]);
    final c = nx != null && ny != null
        ? nx.compareTo(ny)
        : x[i].compareTo(y[i]);
    if (c != 0) return c;
  }
  return x.length.compareTo(y.length);
}

/// Un bâtiment et ses salles ; `nom` est le nom complet du local, `libelle`
/// la version courte à afficher sous le titre du bâtiment (« D12 »).
typedef SalleAffichee = ({String nom, String libelle});
typedef GroupeSalles = ({String bloc, List<SalleAffichee> salles});

/// Regroupe des locaux par bâtiment pour l'affichage : « Bloc D · Salle D12 »
/// devient le bloc « Bloc D » avec la salle « D12 », triée naturellement.
List<GroupeSalles> grouperSallesParBloc(Iterable<String> noms) {
  final groupes = <String, List<SalleAffichee>>{};
  for (final nom in noms) {
    String bloc;
    String libelle;
    final separateur = nom.indexOf(' · ');
    if (separateur > 0) {
      bloc = nom.substring(0, separateur);
      libelle = nom.substring(separateur + 3).replaceFirst(
        RegExp(r'^Salle\s+'),
        '',
      );
    } else if (nom.startsWith('Amphi')) {
      bloc = 'Amphithéâtres';
      libelle = nom.replaceFirst(RegExp(r'^Amphi\s*'), '');
    } else if (nom.startsWith('Labo')) {
      bloc = 'Laboratoires';
      libelle = nom.replaceFirst(RegExp(r'^Labo\s*'), '');
    } else if (nom.startsWith('Salle Info')) {
      bloc = 'Informatique';
      libelle = nom.replaceFirst(RegExp(r'^Salle Info\s*'), 'Info ');
    } else {
      bloc = 'Autres';
      libelle = nom;
    }
    (groupes[bloc] ??= []).add((nom: nom, libelle: libelle));
  }
  const ordre = ['Amphithéâtres'];
  final blocs = groupes.keys.toList()
    ..sort((a, b) {
      final ia = ordre.indexOf(a);
      final ib = ordre.indexOf(b);
      if (ia != -1 || ib != -1) {
        return (ia == -1 ? 99 : ia).compareTo(ib == -1 ? 99 : ib);
      }
      if (a == 'Autres') return 1;
      if (b == 'Autres') return -1;
      return comparerNaturel(a, b);
    });
  return [
    for (final bloc in blocs)
      (
        bloc: bloc,
        salles: groupes[bloc]!
          ..sort((a, b) => comparerNaturel(a.libelle, b.libelle)),
      ),
  ];
}
