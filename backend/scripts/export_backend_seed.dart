import 'dart:convert';
import 'dart:io';

import 'package:emploi_du_temps/data/demo_planning_repository.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';

Future<void> main() async {
  const source = DemoPlanningSource();
  final catalogue = await source.chargerCatalogue();
  final seances = <Map<String, Object?>>[];
  var id = 1;

  for (final filiere in catalogue.entries) {
    for (final semestre in filiere.value.entries) {
      for (final groupe in semestre.value) {
        final selection = Selection(
          filiere: filiere.key,
          semestre: semestre.key,
          groupe: groupe,
        );
        final planning = await source.charger(selection);
        for (final journee in planning.entries) {
          for (final seance in journee.value) {
            final donnees = seance.toMap()
              ..['id'] = id++
              ..['filiere'] = selection.filiere
              ..['semestre'] = selection.semestre
              ..['groupe'] = selection.groupe
              ..['jour'] = journee.key
              ..removeWhere((_, valeur) => valeur == null);
            seances.add(donnees);
          }
        }
      }
    }
  }

  final destination = File('backend/data/schedules.json');
  await destination.parent.create(recursive: true);
  const encoder = JsonEncoder.withIndent('  ');
  await destination.writeAsString('${encoder.convert(seances)}\n');
  stdout.writeln('Exported ${seances.length} sessions to ${destination.path}');
}
