import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart';
import '../domain/regles/regles_rappels.dart';
import 'providers/rappels_provider.dart';
import 'widgets/alerte_salle.dart';

class DetailSeanceScreen extends StatelessWidget {
  const DetailSeanceScreen({
    super.key,
    required this.selection,
    required this.jour,
    required this.seance,
  });

  final Selection selection;
  final int jour;
  final Seance seance;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final rappels = context.watch<RappelsProvider>();
    final rappelActif = rappels.estActif(selection, jour, seance);

    return Scaffold(
      appBar: AppBar(title: const Text('Détail de la séance')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ligneInfo(context, 'Matière (${seance.type})', seance.matiere),
                Divider(color: colors.outlineVariant, height: 24),
                _ligneInfo(context, 'Enseignant', seance.enseignant),
                Divider(color: colors.outlineVariant, height: 24),
                _ligneInfo(
                  context,
                  'Horaire',
                  '${joursSemaine[jour]} · ${seance.horaire}',
                ),
                Divider(color: colors.outlineVariant, height: 24),
                _ligneInfo(context, 'Salle', seance.salle),
                if (salleModifiee(seance)) ...[
                  const SizedBox(height: 8),
                  AlerteSalle(seance: seance),
                ],
                Divider(color: colors.outlineVariant, height: 24),
                _ligneInfo(
                  context,
                  'Filière · Semestre · Groupe',
                  '${selection.filiere} · ${selection.semestre} · '
                      '${selection.groupe}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_none),
            title: Text('Rappel ${rappels.rappelMinutes} min avant'),
            value: rappelActif,
            activeThumbColor: colors.primary,
            onChanged: (valeur) => _changerRappel(context, valeur),
            tileColor: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: colors.outlineVariant),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _changerRappel(BuildContext context, bool actif) async {
    final messager = ScaffoldMessenger.of(context);
    final rappels = context.read<RappelsProvider>();
    var message = actif
        ? 'Rappel programmé ${rappels.rappelMinutes} min avant, pour les '
              '$semainesProgrammees prochaines semaines'
        : 'Rappel désactivé';
    try {
      await rappels.basculer(
        selection: selection,
        jour: jour,
        seance: seance,
        actif: actif,
      );
    } on RappelImpossible catch (error) {
      message = error.message;
    } catch (error) {
      message = 'Impossible de modifier le rappel : $error';
    }
    messager.showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _ligneInfo(BuildContext context, String label, String valeur) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          valeur,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
