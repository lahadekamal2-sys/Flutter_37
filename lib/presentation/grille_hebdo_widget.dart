import 'package:material_ui/material_ui.dart';

import '../domain/entities/seance.dart';
import '../domain/regles/regles_planning.dart';
import 'app_theme.dart';
import 'langues.dart';

class GrilleHebdoWidget extends StatelessWidget {
  const GrilleHebdoWidget({
    super.key,
    required this.seancesParJour,
    required this.onSeanceTap,
  });

  final Map<int, List<Seance>> seancesParJour;
  final ValueChanged<Seance> onSeanceTap;

  static const double _hauteurSeance = 115;

  List<Seance> _seancesPour(int jourIndex, String creneau) => [
    for (final seance in seancesParJour[jourIndex] ?? const <Seance>[])
      if (seance.horaire == creneau) seance,
  ];

  /// La ligne s'agrandit si un jour a plusieurs séances sur ce créneau.
  double _hauteurLigne(String creneau) {
    var maximum = 1;
    for (var jour = 0; jour < joursSemaine.length; jour++) {
      final nombre = _seancesPour(jour, creneau).length;
      if (nombre > maximum) maximum = nombre;
    }
    return maximum * _hauteurSeance;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (!seancesParJour.values.any((seances) => seances.isNotEmpty)) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.6,
          child: Center(
            child: Text(
              'Aucune séance cette semaine',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ),
        ),
      );
    }
    final creneaux = creneauxAAfficher(seancesParJour);

    return LayoutBuilder(
      builder: (context, constraints) {
        final largeurTotale = constraints.maxWidth > 820
            ? constraints.maxWidth
            : 820.0;
        const largeurColonneHeure = 120.0;
        final largeurColonneJour =
            (largeurTotale - largeurColonneHeure) / joursSemaine.length;

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: largeurTotale,
              child: Column(
                children: [
                  Row(
                    children: [
                      _celluleEntete('Horaire', largeurColonneHeure, colors),
                      for (final jour in joursSemaine)
                        _celluleEntete(jour, largeurColonneJour, colors),
                    ],
                  ),
                  for (final creneau in creneaux)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: largeurColonneHeure,
                          height: _hauteurLigne(creneau),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.surfaceContainer,
                            border: Border.all(color: colors.outlineVariant),
                          ),
                          child: Text(
                            formaterHoraire(creneau),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        for (
                          var jourIndex = 0;
                          jourIndex < joursSemaine.length;
                          jourIndex++
                        )
                          _cellule(
                            context,
                            _seancesPour(jourIndex, creneau),
                            largeurColonneJour,
                            _hauteurLigne(creneau),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _celluleEntete(String texte, double largeur, ColorScheme colors) {
    return Container(
      width: largeur,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Text(
        texte,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _cellule(
    BuildContext context,
    List<Seance> seances,
    double largeur,
    double hauteur,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: largeur,
      height: hauteur,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: seances.isEmpty
          ? null
          : Column(
              children: [
                for (final seance in seances)
                  Expanded(child: _tuile(context, colors, seance)),
              ],
            ),
    );
  }

  Widget _tuile(BuildContext context, ColorScheme colors, Seance seance) {
    final modifiee = salleModifiee(seance);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: modifiee
            ? colors.errorContainer
            : seance.estimee
            ? FsoPalette.amberAccent.withValues(alpha: 0.08)
            : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onSeanceTap(seance),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      seance.type,
                      style: TextStyle(
                        color: modifiee
                            ? colors.onErrorContainer
                            : colors.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                    if (modifiee)
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 14,
                        color: colors.onErrorContainer,
                        semanticLabel: 'Salle modifiée',
                      ),
                    if (seance.estimee)
                      Tooltip(
                        message: t(context, 'Brouillon estimé'),
                        child: Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: FsoPalette.amberAccent,
                          semanticLabel: t(context, 'Brouillon estimé'),
                        ),
                      ),
                  ],
                ),
                Flexible(
                  child: Text(
                    seance.matiere,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: modifiee
                          ? colors.onErrorContainer
                          : colors.onSurface,
                    ),
                  ),
                ),
                Text(
                  '${seance.salle} · ${seance.enseignant}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: modifiee
                        ? colors.onErrorContainer
                        : colors.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
