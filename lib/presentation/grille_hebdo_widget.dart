import 'package:flutter/material.dart';

import '../models/seance.dart';

class GrilleHebdoWidget extends StatelessWidget {
  const GrilleHebdoWidget({
    super.key,
    required this.seancesParJour,
    required this.onSeanceTap,
  });

  final Map<int, List<Seance>> seancesParJour;
  final ValueChanged<Seance> onSeanceTap;

  static const List<String> _jours = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ];

  Seance? _seancePour(int jourIndex, String creneau) {
    for (final seance in seancesParJour[jourIndex] ?? const <Seance>[]) {
      if (seance.horaire == creneau) return seance;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (!seancesParJour.values.any((seances) => seances.isNotEmpty)) {
      return Center(
        child: Text(
          'Aucune séance cette semaine',
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
      );
    }
    final creneaux = seancesParJour.values
        .expand((seances) => seances)
        .map((seance) => seance.horaire)
        .toSet()
        .toList()
      ..sort((a, b) => a.compareTo(b));

    return LayoutBuilder(
      builder: (context, constraints) {
        final largeurTotale = constraints.maxWidth > 820
            ? constraints.maxWidth
            : 820.0;
        const largeurColonneHeure = 120.0;
        final largeurColonneJour =
            (largeurTotale - largeurColonneHeure) / _jours.length;

        return SingleChildScrollView(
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
                      for (final jour in _jours)
                        _celluleEntete(jour, largeurColonneJour, colors),
                    ],
                  ),
                  for (final creneau in creneaux)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: largeurColonneHeure,
                          height: 115,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.surface,
                            border: Border.all(color: colors.outlineVariant),
                          ),
                          child: Text(
                            creneau,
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
                          jourIndex < _jours.length;
                          jourIndex++
                        )
                          _celluleSeance(
                            context,
                            _seancePour(jourIndex, creneau),
                            largeurColonneJour,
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
        color: colors.surface,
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

  Widget _celluleSeance(BuildContext context, Seance? seance, double largeur) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: largeur,
      height: 115,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: seance == null
          ? Center(
              child: Text(
                '—',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            )
          : Material(
              color: colors.surfaceContainerHighest,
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
                              color: colors.onSurface,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                          if (seance.ancienneSalle?.isNotEmpty ?? false)
                            const Icon(Icons.warning_amber_rounded, size: 14),
                        ],
                      ),
                      Text(
                        seance.matiere,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: colors.onSurface,
                        ),
                      ),
                      Text(
                        '${seance.salle} · ${seance.enseignant}',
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
