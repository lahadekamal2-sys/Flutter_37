/// Calcul des rappels. Dart pur : testable sans téléphone.
library;

import '../entities/seance.dart';
import '../entities/selection.dart';
import 'regles_planning.dart';

const dureesRappelMinutes = [5, 10, 15, 30];
const avanceRappel = Duration(minutes: 15);

/// Convertit une préférence autorisée en durée ; toute autre valeur est refusée.
Duration avanceRappelPour(int minutes) {
  if (!dureesRappelMinutes.contains(minutes)) {
    throw ArgumentError.value(
      minutes,
      'minutes',
      'Valeur attendue : 5, 10, 15 ou 30.',
    );
  }
  return Duration(minutes: minutes);
}

/// Nombre de semaines programmées à l'avance. La liste est renouvelée à
/// chaque ouverture du planning.
const semainesProgrammees = 4;

/// La salle n'en fait pas partie : un changement de salle garde le rappel.
String cleRappel(Selection selection, int jour, Seance seance) =>
    '${selection.cle}|$jour|${seance.horaire}|${seance.type}|${seance.matiere}';

/// Identifiant stable d'une notification (empreinte FNV-1a de la clé).
int idNotification(String cle, int semaine) {
  var empreinte = 0x811c9dc5;
  for (final unite in cle.codeUnits) {
    empreinte = ((empreinte ^ unite) * 0x01000193) & 0xffffffff;
  }
  return (empreinte % 100000000) * 10 + semaine;
}

/// Les prochaines dates de rappel d'une séance hebdomadaire.
/// [jour] : 0 = lundi … 5 = samedi.
List<DateTime> prochainsRappels({
  required int jour,
  required String horaire,
  required DateTime maintenant,
  int nombre = semainesProgrammees,
  int avanceMinutes = 15,
}) {
  final avance = avanceRappelPour(avanceMinutes);
  final heures = lireHoraire(horaire);
  if (heures == null || jour < 0 || jour >= 6) return const [];
  final ecart = (jour + 1 - maintenant.weekday + 7) % 7;
  final rappels = <DateTime>[];
  for (var semaine = 0; rappels.length < nombre; semaine++) {
    // Construire la date par ses champs garde la même heure locale même si
    // le décalage horaire change entre deux semaines.
    final rappel = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day + ecart + 7 * semaine,
      0,
      heures.debut - avance.inMinutes,
    );
    if (rappel.isAfter(maintenant)) rappels.add(rappel);
  }
  return rappels;
}
