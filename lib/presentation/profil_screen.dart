import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/entities/selection.dart';
import '../domain/entities/seance.dart';
import '../domain/regles/regles_planning.dart';
import 'admin_screen.dart';
import 'app_theme.dart';
import 'langues.dart';
import 'providers/planning_provider.dart';
import 'selection_screen.dart' show libelleFiliere;
import 'widgets/fso_logo_mark.dart';

/// Écran Profil — fiche §4 écran 6 : aucun titre, démarre directement sur la
/// carte identité (logo + filière + Modifier intégré), ligne Semestre |
/// Groupe, bilan Volume/sem · Séances · Modules, puis Mes modules.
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
    final couleurs = Theme.of(context).colorScheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final planning = context.watch<PlanningProvider>();
    final seances = [
      for (final jour in planning.seances.entries)
        for (final seance in jour.value) MapEntry(jour.key, seance),
    ];
    final modules = <String, List<MapEntry<int, Seance>>>{};
    var minutesCours = 0;
    var nombreSeances = 0;
    for (final entree in seances) {
      modules.putIfAbsent(entree.value.matiere, () => []).add(entree);
      final horaire = lireHoraire(entree.value.horaire);
      if (horaire != null) minutesCours += horaire.fin - horaire.debut;
      nombreSeances++;
    }
    final heuresTexte = (minutesCours / 60)
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'\.0$'), '');

    return SafeArea(
      top: true,
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              _carteIdentite(
                context,
                couleurs,
                heuresTexte,
                nombreSeances,
                modules.length,
              ),
              const SizedBox(height: 24),
              Text(
                t(context, 'Mes modules du semestre'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              if (modules.isEmpty)
                _surface(
                  context,
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      t(
                        context,
                        'Les modules apparaîtront dès que le planning sera chargé.',
                      ),
                      style: TextStyle(color: couleurs.onSurfaceVariant),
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
                          Divider(height: 1, color: couleurs.outlineVariant),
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
                                        color: couleurs.onSurface,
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
                                        color: couleurs.onSurfaceVariant,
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
                                  color: couleurs.primary,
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
                t(context, 'Préférences'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              _surface(
                context,
                Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.tune_rounded,
                        color: couleurs.primary,
                      ),
                      title: Text(t(context, 'Paramètres')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: onOpenSettings,
                    ),
                    Divider(height: 1, color: couleurs.outlineVariant),
                    ListTile(
                      leading: Icon(
                        Icons.swap_horiz_rounded,
                        color: couleurs.primary,
                      ),
                      title: Text(t(context, 'Modifier')),
                      subtitle: Text(
                        '${t(context, 'Filière')} · ${t(context, 'Semestre')} · '
                        '${t(context, 'Groupe')}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: onChangeSelection,
                    ),
                  ],
                ),
              ),
              if (sombre) const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  /// Accès caché à la console d'administration : appui long sur le blason
  /// (fiche §4 écran 1 — le simple tap ne déclenche rien).
  void _ouvrirConsoleAdmin(BuildContext contexte) {
    Navigator.of(contexte).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const AdminScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: AppMotion.page,
      ),
    );
  }

  /// Carte identité unifiée (fiche §4 écran 6) : ligne du haut logo 56 px +
  /// filière + Modifier intégré à droite ; ligne du milieu Semestre |
  /// Groupe ; bilan du bas sur fond surface secondaire.
  Widget _carteIdentite(
    BuildContext context,
    ColorScheme couleurs,
    String heuresTexte,
    int nombreSeances,
    int nombreModules,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: couleurs.surface,
        border: Border.all(color: couleurs.outlineVariant),
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                GestureDetector(
                  onLongPress: () => _ouvrirConsoleAdmin(context),
                  child: const FsoLogoMark(taille: 56),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    libelleFiliere(selection.filiere),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: couleurs.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: onChangeSelection,
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: Text(t(context, 'Modifier')),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: couleurs.outlineVariant),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: _colonne(
                    context,
                    t(context, 'Semestre'),
                    selection.semestre,
                  ),
                ),
                VerticalDivider(
                  width: 24,
                  thickness: 1,
                  color: couleurs.outlineVariant,
                ),
                Expanded(
                  child: _colonne(
                    context,
                    t(context, 'Groupe'),
                    selection.groupe,
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Theme.of(context).brightness == Brightness.dark
                ? FsoPalette.darkElevated
                : FsoPalette.lightElevated,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: _statistique(
                    context,
                    '$heuresTexte h',
                    t(context, 'Volume/sem.'),
                  ),
                ),
                Expanded(
                  child: _statistique(
                    context,
                    '$nombreSeances',
                    t(context, 'Séances'),
                  ),
                ),
                Expanded(
                  child: _statistique(
                    context,
                    '$nombreModules',
                    t(context, 'Modules'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _colonne(BuildContext context, String label, String valeur) {
    final couleurs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: couleurs.onSurfaceVariant,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          valeur,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: couleurs.onSurface,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _statistique(BuildContext context, String valeur, String label) {
    final couleurs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          valeur,
          style: TextStyle(
            color: couleurs.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.w800,
            fontFeatures: FsoTypographie.chiffresTabulaires,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: couleurs.onSurfaceVariant, fontSize: 10),
        ),
      ],
    );
  }

  Widget _surface(BuildContext context, Widget child) {
    final couleurs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: couleurs.surface,
        border: Border.all(color: couleurs.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(color: couleurs.surface, child: child),
    );
  }
}
