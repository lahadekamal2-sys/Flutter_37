import 'package:flutter/material.dart';

import '../models/seance.dart';
import 'ajouter_seance_screen.dart';
import 'integration_contracts.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({
    super.key,
    required this.seancesParJour,
    required this.onMiseAJour,
    this.onAjouter,
    this.onModifier,
    this.onSupprimer,
  });

  final Map<int, List<Seance>> seancesParJour;
  final VoidCallback onMiseAJour;
  final AjouterSeanceCallback? onAjouter;
  final ModifierSeanceCallback? onModifier;
  final SupprimerSeanceCallback? onSupprimer;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  static const List<String> _jours = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ];

  int get _totalSeances => widget.seancesParJour.values.fold(
    0,
    (total, seances) => total + seances.length,
  );

  int get _sallesModifiees => widget.seancesParJour.values
      .expand((seances) => seances)
      .where((seance) => seance.ancienneSalle?.isNotEmpty ?? false)
      .length;

  Future<void> _modifierSeance(
    int jourIndex,
    int seanceIndex,
    Seance seance,
  ) async {
    final resultat = await Navigator.of(context).push<MapEntry<int, Seance>>(
      MaterialPageRoute(
        builder: (_) =>
            AjouterSeanceScreen(seanceInitiale: MapEntry(jourIndex, seance)),
      ),
    );
    if (!mounted || resultat == null) return;

    final seancesDuJour = widget.seancesParJour[jourIndex];
    if (seancesDuJour == null || seanceIndex >= seancesDuJour.length) return;

    try {
      await widget.onModifier?.call(
        ancienJour: jourIndex,
        ancienneSeance: seance,
        nouveauJour: resultat.key,
        nouvelleSeance: resultat.value,
      );
    } catch (error) {
      _afficherErreur('Impossible de modifier la séance', error);
      return;
    }

    if (!mounted) return;
    setState(() {
      if (resultat.key == jourIndex) {
        seancesDuJour[seanceIndex] = resultat.value;
      } else {
        seancesDuJour.removeAt(seanceIndex);
        if (seancesDuJour.isEmpty) widget.seancesParJour.remove(jourIndex);
        widget.seancesParJour
            .putIfAbsent(resultat.key, () => [])
            .add(resultat.value);
      }
    });
    widget.onMiseAJour();
  }

  Future<void> _confirmerSuppression(
    int jourIndex,
    int seanceIndex,
    Seance seance,
  ) async {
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

    if (!mounted || confirmer != true) return;

    try {
      await widget.onSupprimer?.call(jour: jourIndex, seance: seance);
    } catch (error) {
      _afficherErreur('Impossible de supprimer la séance', error);
      return;
    }
    if (!mounted) return;

    setState(() {
      final seances = widget.seancesParJour[jourIndex];
      if (seances == null || seanceIndex >= seances.length) return;
      seances.removeAt(seanceIndex);
      if (seances.isEmpty) widget.seancesParJour.remove(jourIndex);
    });
    widget.onMiseAJour();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Séance « ${seance.matiere} » supprimée')),
    );
  }

  Future<void> _ajouterSeance() async {
    final resultat = await Navigator.of(context).push<MapEntry<int, Seance>>(
      MaterialPageRoute(builder: (_) => const AjouterSeanceScreen()),
    );
    if (!mounted || resultat == null) return;

    try {
      await widget.onAjouter?.call(jour: resultat.key, seance: resultat.value);
    } catch (error) {
      _afficherErreur('Impossible d’ajouter la séance', error);
      return;
    }
    if (!mounted) return;

    setState(() {
      widget.seancesParJour
          .putIfAbsent(resultat.key, () => [])
          .add(resultat.value);
    });
    widget.onMiseAJour();
  }

  void _afficherErreur(String message, Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$message : $error')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Administration')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle séance'),
        onPressed: _ajouterSeance,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _carteStat('Séances actives', '$_totalSeances', colors),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _carteStat(
                  'Salles modifiées',
                  '$_sallesModifiees',
                  colors,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          for (var jourIndex = 0; jourIndex < _jours.length; jourIndex++)
            ..._construireSeancesDuJour(jourIndex),
        ],
      ),
    );
  }

  List<Widget> _construireSeancesDuJour(int jourIndex) {
    final colors = Theme.of(context).colorScheme;
    final seances = widget.seancesParJour[jourIndex] ?? const <Seance>[];
    if (seances.isEmpty) return const [];

    return [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          _jours[jourIndex].toUpperCase(),
          style: TextStyle(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
      ...seances.asMap().entries.map((entry) {
        final index = entry.key;
        final seance = entry.value;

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
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Modifier la séance',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _modifierSeance(jourIndex, index, seance),
              ),
              IconButton(
                tooltip: 'Supprimer la séance',
                icon: Icon(
                  Icons.delete_outline,
                  color: colors.onSurfaceVariant,
                ),
                onPressed: () =>
                    _confirmerSuppression(jourIndex, index, seance),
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
