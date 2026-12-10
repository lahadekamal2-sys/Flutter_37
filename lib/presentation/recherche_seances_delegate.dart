import 'package:material_ui/material_ui.dart';

import '../domain/entities/seance.dart';
import '../domain/regles/regles_planning.dart';
import '../domain/regles/regles_recherche.dart';
import '../domain/repositories.dart';

/// Recherche dans les matières et les noms des enseignants du planning chargé.
class RechercheSeancesDelegate extends SearchDelegate<Seance?> {
  RechercheSeancesDelegate({required this.planning, required this.onSelection});

  final PlanningParJour planning;
  final ValueChanged<Seance> onSelection;

  @override
  String get searchFieldLabel => 'Matière ou enseignant';

  @override
  List<Widget> buildActions(BuildContext context) => [
    IconButton(
      tooltip: 'Effacer',
      icon: const Icon(Icons.clear),
      onPressed: () => query = '',
    ),
  ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
    tooltip: 'Retour',
    icon: const Icon(Icons.arrow_back),
    onPressed: () => close(context, null),
  );

  @override
  Widget buildResults(BuildContext context) => _resultats(context);

  @override
  Widget buildSuggestions(BuildContext context) => _resultats(context);

  Widget _resultats(BuildContext context) {
    final resultats = rechercherSeances(planning, query);
    if (resultats.isEmpty) {
      return const Center(child: Text('Aucune séance correspondante.'));
    }
    final jours = planning.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return ListView.separated(
      itemCount: resultats.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final seance = resultats[index];
        final jour = jours
            .firstWhere(
              (entree) => entree.value.any((item) => identical(item, seance)),
            )
            .key;
        return ListTile(
          leading: const Icon(Icons.menu_book_outlined),
          title: Text(seance.matiere),
          subtitle: Text(
            '${seance.enseignant} · ${joursSemaine[jour]} · '
            '${seance.horaire} · ${seance.salle}',
          ),
          onTap: () {
            close(context, seance);
            onSelection(seance);
          },
        );
      },
    );
  }
}
