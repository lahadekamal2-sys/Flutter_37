import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/entities/seance.dart';
import '../domain/repositories.dart';
import '../domain/regles/regles_planning.dart';
import 'ajouter_seance_screen.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';
import 'widgets/alerte_salle.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  Future<void> _modifierSeance(int jourIndex, Seance seance) async {
    final planning = context.read<PlanningProvider>();
    final rappels = context.read<RappelsProvider>();
    final selection = planning.selection;
    final resultat = await Navigator.of(context).push<MapEntry<int, Seance>>(
      MaterialPageRoute(
        builder: (_) =>
            AjouterSeanceScreen(seanceInitiale: MapEntry(jourIndex, seance)),
      ),
    );
    if (!mounted || resultat == null || selection == null) return;

    try {
      await planning.modifier(
        ancienJour: jourIndex,
        ancienne: seance,
        nouveauJour: resultat.key,
        nouvelle: resultat.value,
      );
      await rappels.suivreModification(
        selection: selection,
        ancienJour: jourIndex,
        ancienne: seance,
        nouveauJour: resultat.key,
        nouvelle: resultat.value,
      );
      await rappels.synchroniser(selection, planning.seances);
    } catch (error) {
      _afficherErreur('Impossible de modifier la séance', error);
    }
  }

  Future<void> _confirmerSuppression(int jourIndex, Seance seance) async {
    final planning = context.read<PlanningProvider>();
    final rappels = context.read<RappelsProvider>();
    final selection = planning.selection;
    final confirmer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer la séance ?'),
        content: Text('Retirer « ${seance.matiere} » du planning ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (!mounted || confirmer != true || selection == null) return;

    try {
      await planning.supprimer(jourIndex, seance);
      await rappels.synchroniser(selection, planning.seances);
    } catch (error) {
      _afficherErreur('Impossible de supprimer la séance', error);
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Séance « ${seance.matiere} » supprimée')),
    );
  }

  Future<void> _ajouterSeance() async {
    final planning = context.read<PlanningProvider>();
    final rappels = context.read<RappelsProvider>();
    final selection = planning.selection;
    final resultat = await Navigator.of(context).push<MapEntry<int, Seance>>(
      MaterialPageRoute(builder: (_) => const AjouterSeanceScreen()),
    );
    if (!mounted || resultat == null || selection == null) return;

    try {
      await planning.ajouter(resultat.key, resultat.value);
      await rappels.synchroniser(selection, planning.seances);
    } catch (error) {
      _afficherErreur('Impossible d’ajouter la séance', error);
    }
  }

  void _afficherErreur(String message, Object error) {
    if (!mounted) return;
    if (error is PlanningVersionConflict) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Un autre administrateur a modifié ce planning. Il a été rechargé ; vérifiez vos changements avant de réessayer.',
          ),
        ),
      );
      return;
    }
    if (error is SessionAdministrateurExpiree) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Session expirée. Reconnectez-vous comme administrateur.',
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$message : $error')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final planning = context.watch<PlanningProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Administration')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle séance'),
        onPressed: _ajouterSeance,
      ),
      body: _construireContenu(planning, colors),
    );
  }

  Widget _construireContenu(PlanningProvider planning, ColorScheme colors) {
    if (planning.chargement && planning.totalSeances == 0) {
      return const Center(child: CircularProgressIndicator());
    }
    if (planning.erreur != null && planning.totalSeances == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Impossible de charger les séances.'),
              const SizedBox(height: 8),
              Text(
                '${planning.erreur}',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: planning.selection == null
                    ? null
                    : () => planning.charger(planning.selection!),
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (planning.erreur != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Données locales affichées; actualisation impossible : ${planning.erreur}',
              style: TextStyle(color: colors.error),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: _carteStat(
                'Séances actives',
                '${planning.totalSeances}',
                colors,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _carteStat(
                'Salles modifiées',
                '${planning.totalSallesModifiees}',
                colors,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (planning.totalSeances == 0)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Center(child: Text('Aucune séance dans ce groupe.')),
          )
        else
          for (var jourIndex = 0; jourIndex < joursSemaine.length; jourIndex++)
            ..._construireSeancesDuJour(planning, jourIndex),
      ],
    );
  }

  List<Widget> _construireSeancesDuJour(
    PlanningProvider planning,
    int jourIndex,
  ) {
    final colors = Theme.of(context).colorScheme;
    final seances = planning.seances[jourIndex] ?? const <Seance>[];
    if (seances.isEmpty) return const [];

    return [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          joursSemaine[jourIndex].toUpperCase(),
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
      ...seances.map((seance) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${seance.type} · ${seance.matiere}',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${seance.horaire} · ${seance.salle} (${seance.enseignant})',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    if (salleModifiee(seance)) ...[
                      const SizedBox(height: 6),
                      AlerteSalle(seance: seance),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Modifier la séance',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _modifierSeance(jourIndex, seance),
              ),
              IconButton(
                tooltip: 'Supprimer la séance',
                icon: Icon(
                  Icons.delete_outline,
                  color: colors.onSurfaceVariant,
                ),
                onPressed: () => _confirmerSuppression(jourIndex, seance),
              ),
            ],
          ),
        );
      }),
    ];
  }

  Widget _carteStat(String titre, String valeur, ColorScheme colors) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titre,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            valeur,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
