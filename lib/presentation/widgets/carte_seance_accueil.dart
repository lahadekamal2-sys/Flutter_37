import 'package:material_ui/material_ui.dart';

import '../../domain/entities/seance.dart';
import '../../domain/regles/regles_planning.dart';
import '../app_theme.dart';

class CarteSeanceAccueil extends StatelessWidget {
  const CarteSeanceAccueil({
    super.key,
    required this.seance,
    required this.onTap,
  });

  final Seance seance;
  final VoidCallback onTap;

  String _heure(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    final horaire = lireHoraire(seance.horaire);
    final modifiee = salleModifiee(seance);
    final couleur = modifiee
        ? FsoPalette.amberAccent
        : switch (seance.type) {
            'CM' || 'Cours' => FsoPalette.coursAccent,
            'TD' => FsoPalette.tdAccent,
            'TP' => FsoPalette.tpAccent,
            _ => couleurs.primary,
          };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      horaire == null
                          ? seance.horaire.split(' - ').first
                          : _heure(horaire.debut),
                      style: TextStyle(
                        color: couleurs.onSurface,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (horaire != null)
                      Text(
                        _heure(horaire.fin),
                        style: TextStyle(
                          color: couleurs.onSurfaceVariant,
                          fontSize: 10,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 3,
                height: 38,
                decoration: BoxDecoration(
                  color: couleur,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      seance.matiere,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: couleurs.onSurface,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 5,
                      children: [
                        Text(
                          seance.salle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: couleurs.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          '· ${seance.type == 'CM' ? 'Cours' : seance.type}',
                          style: TextStyle(
                            color: couleurs.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                        if (modifiee)
                          const Text(
                            '· Salle modifiée',
                            style: TextStyle(
                              color: FsoPalette.amberText,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (modifiee)
                const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: FsoPalette.amberAccent,
                  ),
                )
              else
                Icon(Icons.chevron_right, color: couleurs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
