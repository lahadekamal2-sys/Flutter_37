import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/entities/alerte.dart';
import 'animations.dart';
import 'app_theme.dart';
import 'detail_seance_screen.dart';
import 'langues.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';

/// Écran Alertes — fiche §4 écran 5 : actions tout-lire (icône double coche)
/// et corbeille avec confirmation dans l'AppBar, filtres [Tout | Salles |
/// Annonces], liste groupée en carte unique, clic = lue + détail déplié.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

enum _FiltreAlertes { toutes, salles, annonces }

class _NotificationsScreenState extends State<NotificationsScreen> {
  _FiltreAlertes _filtre = _FiltreAlertes.toutes;
  final Set<int> _depliees = {};

  bool _correspond(Alerte alerte) => switch (_filtre) {
    _FiltreAlertes.salles =>
      alerte.type == TypeAlerte.salle ||
          alerte.type == TypeAlerte.annulation ||
          alerte.type == TypeAlerte.retablissement,
    _FiltreAlertes.annonces =>
      alerte.type == TypeAlerte.annonce || alerte.type == TypeAlerte.test,
    _FiltreAlertes.toutes => true,
  };

  @override
  Widget build(BuildContext context) {
    final rappels = context.watch<RappelsProvider>();
    final alertes = rappels.alertes.where(_correspond).toList();
    final couleurs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(t(context, 'Alertes')),
        actions: [
          if (rappels.nombreAlertesNonLues > 0)
            IconButton(
              tooltip: t(context, 'Tout marquer comme lu'),
              icon: const Icon(Icons.done_all_rounded),
              onPressed: rappels.marquerToutesLues,
            ),
          IconButton(
            tooltip: t(context, 'Vider l\'historique'),
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => _confirmerVidage(context),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              if (rappels.erreur != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                  child: Text(
                    '${t(context, 'Impossible de charger')} : ${rappels.erreur}',
                    style: TextStyle(color: couleurs.error),
                  ),
                ),
              _barreFiltres(),
              Expanded(
                child: alertes.isEmpty
                    ? _etatVide(context)
                    : _liste(context, alertes),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barreFiltres() {
    final couleurs = Theme.of(context).colorScheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final fondSegment = sombre
        ? FsoPalette.darkSegmentBg
        : FsoPalette.lightSegmentBg;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Container(
        height: 38,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: fondSegment,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            for (final filtre in _FiltreAlertes.values)
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _filtre = filtre),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _filtre == filtre
                          ? couleurs.surface
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      switch (filtre) {
                        _FiltreAlertes.toutes => t(context, 'Tous'),
                        _FiltreAlertes.salles => t(context, 'Salles'),
                        _FiltreAlertes.annonces => t(context, 'Annonces'),
                      },
                      style: TextStyle(
                        fontFamily: FsoTypographie.famille,
                        fontSize: 12.5,
                        fontWeight: _filtre == filtre
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: _filtre == filtre
                            ? couleurs.onSurface
                            : couleurs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _etatVide(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 44,
            color: couleurs.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          Text(
            t(context, 'Aucune alerte'),
            style: TextStyle(color: couleurs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _liste(BuildContext context, List<Alerte> alertes) {
    final couleurs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        Container(
          decoration: BoxDecoration(
            color: couleurs.surface,
            border: Border.all(color: couleurs.outlineVariant),
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var index = 0; index < alertes.length; index++) ...[
                ApparitionCascade(
                  key: ValueKey(
                    'alerte-${alertes[index].date.millisecondsSinceEpoch}',
                  ),
                  index: index,
                  child: _ligne(context, alertes[index]),
                ),
                if (index < alertes.length - 1)
                  Divider(
                    height: 1,
                    indent: 16,
                    color: couleurs.outlineVariant.withValues(alpha: 0.7),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _ligne(BuildContext context, Alerte alerte) {
    final couleurs = Theme.of(context).colorScheme;
    final depliee = _depliees.contains(alerte.date.millisecondsSinceEpoch);
    final (icone, couleur) = switch (alerte.type) {
      TypeAlerte.salle => (Icons.swap_horiz_rounded, FsoPalette.amberAccent),
      TypeAlerte.annulation => (Icons.block_rounded, FsoPalette.redAccent),
      TypeAlerte.retablissement => (
        Icons.restore_rounded,
        FsoPalette.greenAccent,
      ),
      TypeAlerte.annonce => (Icons.campaign_rounded, couleurs.primary),
      TypeAlerte.rappel => (Icons.notifications_none_rounded, couleurs.primary),
      TypeAlerte.test => (Icons.notifications_active_rounded, couleurs.primary),
    };
    final horodatage =
        '${alerte.date.day.toString().padLeft(2, '0')}/'
        '${alerte.date.month.toString().padLeft(2, '0')} '
        '${alerte.date.hour.toString().padLeft(2, '0')}:'
        '${alerte.date.minute.toString().padLeft(2, '0')}';

    return Material(
      color: couleurs.surface,
      child: InkWell(
        onTap: () async {
          setState(() {
            if (depliee) {
              _depliees.remove(alerte.date.millisecondsSinceEpoch);
            } else {
              _depliees.add(alerte.date.millisecondsSinceEpoch);
            }
          });
          if (!alerte.lue) {
            await context.read<RappelsProvider>().marquerLue(alerte);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Place réservée même une fois lue : tout reste aligné.
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: alerte.lue
                            ? Colors.transparent
                            : couleurs.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: couleur.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icone, size: 17, color: couleur),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alerte.titre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: couleurs.onSurface,
                            fontSize: 13.5,
                            fontWeight: alerte.lue
                                ? FontWeight.w500
                                : FontWeight.w700,
                          ),
                        ),
                        if (!depliee && alerte.detail.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            alerte.detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: couleurs.onSurfaceVariant,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                        const SizedBox(height: 3),
                        Text(
                          horodatage,
                          style: TextStyle(
                            color: couleurs.onSurfaceVariant,
                            fontSize: 11,
                            fontFeatures: FsoTypographie.chiffresTabulaires,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    depliee
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: couleurs.onSurfaceVariant,
                  ),
                ],
              ),
              if (depliee) ...[
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 44),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alerte.detail,
                        style: TextStyle(
                          color: couleurs.onSurfaceVariant,
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                      if (alerte.rattachee) ...[
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => _voirLaSeance(context, alerte),
                          icon: const Icon(Icons.open_in_new_rounded, size: 15),
                          label: Text(
                            t(context, 'Voir la séance'),
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _voirLaSeance(BuildContext context, Alerte alerte) {
    final planning = context.read<PlanningProvider>();
    final selection = planning.selection;
    if (selection == null || !alerte.rattachee) return;
    final horaire = alerte.horaire!;
    final matiere = alerte.matiere!;
    final jour = alerte.jour!;
    final trouvee = planning.seances[jour]?.where(
      (seance) =>
          seance.matiere == matiere &&
          seance.horaire == horaire,
    );
    final seance = trouvee == null || trouvee.isEmpty ? null : trouvee.first;
    if (seance == null) return;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => DetailSeanceScreen(
          selection: selection,
          jour: jour,
          seance: seance,
        ),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: AppMotion.page,
      ),
    );
  }

  Future<void> _confirmerVidage(BuildContext context) async {
    final confirmer = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: Text(t(context, 'Vider l\'historique des alertes ?')),
        content: Text(
          t(
            context,
            'Cette action supprime définitivement toutes les alertes.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogue, false),
            child: Text(t(context, 'Annuler')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: FsoPalette.redAccent,
            ),
            onPressed: () => Navigator.pop(dialogue, true),
            child: Text(t(context, 'Vider')),
          ),
        ],
      ),
    );
    if (confirmer == true && context.mounted) {
      await context.read<RappelsProvider>().viderHistorique();
    }
  }
}
