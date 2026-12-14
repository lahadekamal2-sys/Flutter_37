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
