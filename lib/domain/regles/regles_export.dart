/// Export iCalendar (RFC 5545) et résumé texte de la semaine — fiche §4
/// (écran 3 : bouton Exporter, tiroir de prévisualisation + copie en 1 tap).
library;

import '../entities/seance.dart';
import '../repositories.dart';
import 'regles_planning.dart';

String _echapper(String texte) => texte
    .replaceAll('\\', '\\\\')
    .replaceAll(';', '\\;')
    .replaceAll(',', '\\,')
    .replaceAll('\n', '\\n');

String _deuxChiffres(int valeur) => valeur.toString().padLeft(2, '0');

String _horodatage(DateTime instant) =>
    '${instant.year.toPrecision(4)}'
    '${_deuxChiffres(instant.month)}${_deuxChiffres(instant.day)}'
    'T${_deuxChiffres(instant.hour)}${_deuxChiffres(instant.minute)}'
    '${_deuxChiffres(instant.second)}';

extension on int {
  // Garantit une année toujours écrite sur 4 chiffres.
  String toPrecision(int largeur) => toString().padLeft(largeur, '0');
}

/// Génère un calendrier iCalendar des séances confirmées et non annulées de la
/// semaine courante (Lundi → Samedi). Horaires flottants locaux, RFC 5545.
String genererIcsSemaine({
  required PlanningParJour planning,
  required DateTime maintenant,
  String nomCalendrier = 'Emploi du temps FSO',
}) {
  final ecartLundi = (maintenant.weekday - DateTime.monday + 7) % 7;
  final lundi = DateTime(
    maintenant.year,
    maintenant.month,
    maintenant.day - ecartLundi,
  );
  final tampon = StringBuffer()
    ..writeln('BEGIN:VCALENDAR')
    ..writeln('VERSION:2.0')
    ..writeln('PRODID:-//FSO Oujda//Emploi du temps//FR')
    ..writeln('CALSCALE:GREGORIAN')
    ..writeln('X-WR-CALNAME:${_echapper(nomCalendrier)}');

  var numero = 0;
  for (var jour = 0; jour < joursSemaine.length; jour++) {
    final seances = List<Seance>.of(planning[jour] ?? const [])
      ..sort((a, b) => a.horaire.compareTo(b.horaire));
    final date = DateTime(lundi.year, lundi.month, lundi.day + jour);
    for (final seance in seances) {
      if (seance.annulee || seance.estimee) continue;
      final heures = lireHoraire(seance.horaire);
      if (heures == null) continue;
      numero++;
      final prefixe =
          '${_deuxChiffres(date.year)}'
          '${_deuxChiffres(date.month)}'
          '${_deuxChiffres(date.day)}T';
      tampon
        ..writeln('BEGIN:VEVENT')
        ..writeln('UID:emploi-fso-${date.toIso8601String()}-$numero@fso-oujda')
        ..writeln('DTSTAMP:${_horodatage(maintenant.toUtc())}Z')
        ..writeln(
          'DTSTART:$prefixe${_deuxChiffres(heures.debut ~/ 60)}'
          '${_deuxChiffres(heures.debut % 60)}00',
        )
        ..writeln(
          'DTEND:$prefixe${_deuxChiffres(heures.fin ~/ 60)}'
          '${_deuxChiffres(heures.fin % 60)}00',
        )
        ..writeln('SUMMARY:${_echapper(seance.matiere)}')
        ..writeln('LOCATION:${_echapper(seance.salle)}')
        ..writeln(
          'DESCRIPTION:${_echapper('${seance.type} · ${seance.enseignant}')}',
        )
        ..writeln('END:VEVENT');
    }
  }
  tampon.writeln('END:VCALENDAR');
  return tampon.toString();
}

/// Résumé texte de la semaine, prêt à copier dans le presse-papiers.
String resumerSemaine(PlanningParJour planning) {
  final lignes = <String>[];
  for (var jour = 0; jour < joursSemaine.length; jour++) {
    final seances = List<Seance>.of(planning[jour] ?? const [])
      ..sort((a, b) => a.horaire.compareTo(b.horaire));
    if (seances.isEmpty) continue;
    lignes.add(joursSemaine[jour]);
    for (final seance in seances) {
      final etat = [
        if (seance.annulee) 'annulée',
        if (seance.estimee) 'brouillon estimé',
      ];
      lignes.add(
        '  ${seance.horaire} · ${seance.type} ${seance.matiere} · '
        '${seance.salle} (${seance.enseignant})'
        '${etat.isEmpty ? '' : ' · ${etat.join(' · ')}'}',
      );
    }
  }
  return lignes.isEmpty ? 'Aucune séance cette semaine.' : lignes.join('\n');
}


/// Grille complète de la semaine, mise en forme pour être lue telle quelle
/// dans une messagerie (aucune image : texte seulement, donc hors ligne).
String grillePartage({required PlanningParJour planning, required String titre}) {
  final blocs = <String>[];
  for (var jour = 0; jour < joursSemaine.length; jour++) {
    final seances = List<Seance>.of(planning[jour] ?? const [])
      ..sort((a, b) => comparerHoraires(a.horaire, b.horaire));
    if (seances.isEmpty) continue;
    final lignes = <String>['📌 ${joursSemaine[jour].toUpperCase()}'];
    for (final seance in seances) {
      final etat = seance.annulee ? ' ❌ annulée' : '';
      lignes.add(
        '🕒 ${formaterHoraire(seance.horaire)} · ${seance.type}\n'
        '   ${seance.matiere} — ${seance.salle}$etat',
      );
    }
    blocs.add(lignes.join('\n'));
  }
  if (blocs.isEmpty) return 'Aucune séance cette semaine.';
  return '📅 Emploi du temps · $titre\n\n${blocs.join('\n\n')}';
}
