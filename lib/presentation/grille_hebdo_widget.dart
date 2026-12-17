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

  static const double _hauteurSeance = 92;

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
        const largeurColonneHeure = 100.0;
        const largeurMinJour = 124.0;
        final disponible = constraints.maxWidth - 32 - largeurColonneHeure;
        final largeurColonneJour = disponible / joursSemaine.length >
                largeurMinJour
            ? disponible / joursSemaine.length
            : largeurMinJour;

        // Colonne des heures fixe à gauche ; seuls les jours défilent en
        // horizontal, donc l'heure d'une ligne reste toujours visible.
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  _celluleEntete('Horaire', largeurColonneHeure, colors),
                  for (final creneau in creneaux)
                    Container(
                      width: largeurColonneHeure,
                      height: _hauteurLigne(creneau),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer,
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formaterHoraire(creneau),
                          maxLines: 1,
                          softWrap: false,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          for (final jour in joursSemaine)
                            _celluleEntete(jour, largeurColonneJour, colors),
                        ],
                      ),
                      for (final creneau in creneaux)
                        Row(
                          children: [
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
            ],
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
      padding: const EdgeInsets.all(4),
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
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final alerte = seance.annulee || modifiee;
    // Bloc neutre fondu dans le fond ; seule l'étiquette CM/TD/TP est colorée
    // (rouge + léger fond rouge si la séance est modifiée ou annulée).
    final accent = alerte
        ? FsoPalette.redAccent
        : FsoPalette.couleurType(seance.type, sombre: sombre);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: alerte
            ? FsoPalette.redAccent.withValues(alpha: 0.10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onSeanceTap(seance),
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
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
                        color: accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 10.5,
                      ),
                    ),
                    if (modifiee || seance.annulee)
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 14,
                        color: FsoPalette.redAccent,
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
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      color: colors.onSurface,
                      decoration: seance.annulee
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                ),
                Text(
                  seance.salle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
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
