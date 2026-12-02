import 'package:flutter/material.dart';

import '../domain/entities/seance.dart';
import '../domain/regles/regles_planning.dart';
import 'widgets/alerte_salle.dart';

class AccueilScreen extends StatefulWidget {
  const AccueilScreen({
    super.key,
    required this.filiere,
    required this.semestre,
    required this.groupe,
    required this.seancesParJour,
    required this.onSeanceTap,
  });

  final String filiere;
  final String semestre;
  final String groupe;
  final Map<int, List<Seance>> seancesParJour;
  final ValueChanged<Seance> onSeanceTap;

  @override
  State<AccueilScreen> createState() => _AccueilScreenState();
}

class _AccueilScreenState extends State<AccueilScreen> {
  static const _filtres = ['Tous', 'Cours', 'TD', 'TP'];

  String _filtreSelectionne = _filtres.first;

  List<MapEntry<int, Seance>> get _seancesFiltrees {
    final seances = [
      for (final jour in widget.seancesParJour.entries)
        for (final seance in jour.value)
          if (_correspondAuFiltre(seance)) MapEntry(jour.key, seance),
    ];
    seances.sort((a, b) {
      final comparaisonJour = a.key.compareTo(b.key);
      return comparaisonJour != 0
          ? comparaisonJour
          : a.value.horaire.compareTo(b.value.horaire);
    });
    return seances;
  }

  bool _correspondAuFiltre(Seance seance) {
    return switch (_filtreSelectionne) {
      'Cours' => seance.type == 'CM' || seance.type == 'Cours',
      'TD' => seance.type == 'TD',
      'TP' => seance.type == 'TP',
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final seances = _seancesFiltrees;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Icon(Icons.waving_hand_outlined, size: 38, color: colors.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bienvenue',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.filiere} · ${widget.semestre} · ${widget.groupe}',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Filtrer les séances',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final filtre in _filtres)
              ChoiceChip(
                label: Text(filtre),
                selected: filtre == _filtreSelectionne,
                onSelected: (_) => setState(() => _filtreSelectionne = filtre),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                _filtreSelectionne == 'Tous'
                    ? 'Séances de la semaine'
                    : 'Séances · $_filtreSelectionne',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Text(
              '${seances.length}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (seances.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                Icon(
                  Icons.event_busy_outlined,
                  size: 48,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text(
                  'Aucune séance dans ce filtre',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          )
        else
          for (final entry in seances)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  backgroundColor: colors.secondaryContainer,
                  child: Text(
                    entry.value.type,
                    style: TextStyle(
                      color: colors.onSecondaryContainer,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  entry.value.matiere,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${joursSemaine[entry.key]} · ${entry.value.horaire}\n'
                        '${entry.value.enseignant} · ${entry.value.salle}',
                      ),
                      if (salleModifiee(entry.value)) ...[
                        const SizedBox(height: 6),
                        AlerteSalle(seance: entry.value),
                      ],
                    ],
                  ),
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => widget.onSeanceTap(entry.value),
              ),
            ),
      ],
    );
  }
}
