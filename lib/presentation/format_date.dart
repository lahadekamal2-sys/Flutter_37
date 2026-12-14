import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'langues.dart';

/// Date lisible dans la langue courante (« dimanche 13 décembre »).
///
/// Si les données de la langue ne sont pas chargées (tests isolés), retombe
/// sur un format numérique plutôt que de lever une exception.
String libelleDate(BuildContext context, DateTime date) {
  final locale = switch (LangueCourante.de(context)) {
    Langue.francais => 'fr_FR',
    Langue.anglais => 'en_US',
    Langue.arabe => 'ar',
  };
  try {
    final texte = DateFormat.MMMMEEEEd(locale).format(date);
    return texte.isEmpty ? texte : texte[0].toUpperCase() + texte.substring(1);
  } catch (_) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}

/// Durée lisible partout pareil : « 45 min », « 3 h 53 min », « 2 j 2 h ».
String libelleDuree(BuildContext context, int minutes) {
  if (minutes < 60) return '$minutes min';
  if (minutes >= 24 * 60) {
    final jours = minutes ~/ (24 * 60);
    final heuresReste = (minutes % (24 * 60)) ~/ 60;
    final j = t(context, 'j');
    return heuresReste == 0 ? '$jours $j' : '$jours $j $heuresReste h';
  }
  final heures = minutes ~/ 60;
  final restantes = minutes % 60;
  return restantes == 0 ? '$heures h' : '$heures h $restantes min';
}
