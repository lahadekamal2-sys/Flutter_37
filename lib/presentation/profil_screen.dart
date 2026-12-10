import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/entities/selection.dart';
import '../domain/entities/seance.dart';
import '../domain/regles/regles_planning.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';

class ProfilScreen extends StatelessWidget {
  const ProfilScreen({
    super.key,
    required this.selection,
    required this.onOpenSettings,
    required this.onChangeSelection,
  });

  final Selection selection;
  final VoidCallback onOpenSettings;
  final VoidCallback onChangeSelection;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final planning = context.watch<PlanningProvider>();
    final rappels = context.watch<RappelsProvider>();
    final seances = [
      for (final jour in planning.seances.entries)
        for (final seance in jour.value) MapEntry(jour.key, seance),
    ];
    final modules = <String, List<MapEntry<int, Seance>>>{};
    var minutesCours = 0;
    var nombreRappels = 0;
    for (final entree in seances) {
      modules.putIfAbsent(entree.value.matiere, () => []).add(entree);
      final horaire = lireHoraire(entree.value.horaire);
      if (horaire != null) minutesCours += horaire.fin - horaire.debut;
      if (rappels.estActif(selection, entree.key, entree.value)) {
        nombreRappels++;
      }
    }
    final heuresText = (minutesCours / 60)
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'\.0$'), '');

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 28),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mon profil étudiant',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Votre parcours et votre emploi du temps',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: onChangeSelection,
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Modifier'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.outlineVariant),
            borderRadius: BorderRadius.circular(18),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/splash/logo-fso.jpg',
                          fit: BoxFit.cover,
                          semanticLabel:
                              'Logo de la Faculté des Sciences d’Oujda',
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selection.filiere,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Faculté des Sciences d’Oujda',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: colors.outlineVariant),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    _informationAcademique(
                      context,
                      'FILIÈRE',
                      selection.filiere.split(' — ').first,
                    ),
                    _informationAcademique(
                      context,
                      'SEMESTRE',
                      selection.semestre,
                    ),
                    _informationAcademique(context, 'GROUPE', selection.groupe),
                  ],
                ),
              ),
              Container(
                color: colors.surfaceContainerLow,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    _statistique(context, '$heuresText h', 'Cours / semaine'),
                    _statistique(context, '${modules.length}', 'Modules'),
                    _statistique(context, '$nombreRappels', 'Rappels actifs'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                'Mes modules',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            Text(
              '${modules.length}',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (modules.isEmpty)
          _surface(
            context,
            Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                'Les modules apparaîtront dès que le planning sera chargé.',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ),
          )
        else
          _surface(
            context,
            Column(
              children: [
                for (final entree in modules.entries.indexed) ...[
                  if (entree.$1 > 0)
                    Divider(height: 1, color: colors.outlineVariant),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entree.$2.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colors.onSurface,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                entree.$2.value.first.value.enseignant,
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
                        const SizedBox(width: 12),
                        Text(
                          entree.$2.value
                              .map((s) => s.value.type)
                              .toSet()
                              .join(' · '),
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 24),
        Text(
          'Compte et préférences',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        ),
        const SizedBox(height: 10),
        _surface(
          context,
          Column(
            children: [
              ListTile(
                leading: Icon(Icons.tune_rounded, color: colors.primary),
                title: const Text('Paramètres'),
                subtitle: const Text('Thème, notifications et aide'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onOpenSettings,
              ),
              Divider(height: 1, color: colors.outlineVariant),
              ListTile(
                leading: Icon(Icons.swap_horiz_rounded, color: colors.primary),
                title: const Text('Changer de groupe'),
                subtitle: const Text('Filière, semestre ou groupe'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onChangeSelection,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _informationAcademique(
    BuildContext context,
    String label,
    String value,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statistique(BuildContext context, String value, String label) {
    final colors = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _surface(BuildContext context, Widget child) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(color: colors.surface, child: child),
    );
  }
}
