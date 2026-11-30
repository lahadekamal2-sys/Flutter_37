import 'package:material_ui/material_ui.dart';

import '../models/seance.dart';
import 'integration_contracts.dart';

class DetailSeanceScreen extends StatefulWidget {
  const DetailSeanceScreen({
    super.key,
    required this.seance,
    required this.filiere,
    required this.semestre,
    required this.groupe,
    this.onRappelChanged,
  });

  final Seance seance;
  final String filiere;
  final String semestre;
  final String groupe;
  final RappelChangedCallback? onRappelChanged;

  @override
  State<DetailSeanceScreen> createState() => _DetailSeanceScreenState();
}

class _DetailSeanceScreenState extends State<DetailSeanceScreen> {
  bool _rappelActif = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final seance = widget.seance;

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
                _ligneInfo(context, 'Horaire', seance.horaire),
                Divider(color: colors.outlineVariant, height: 24),
                _ligneInfo(
                  context,
                  'Salle',
                  seance.ancienneSalle == null
                      ? seance.salle
                      : '${seance.salle} (anciennement ${seance.ancienneSalle})',
                ),
                Divider(color: colors.outlineVariant, height: 24),
                _ligneInfo(
                  context,
                  'Filière · Semestre · Groupe',
                  '${widget.filiere} · ${widget.semestre} · ${widget.groupe}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_none),
            title: const Text('Rappel 15 min avant'),
            value: _rappelActif,
            activeThumbColor: colors.primary,
            onChanged: _changerRappel,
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

  Future<void> _changerRappel(bool value) async {
    try {
      await widget.onRappelChanged?.call(seance: widget.seance, actif: value);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de modifier le rappel : $error')),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _rappelActif = value);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value ? 'Option de rappel activée' : 'Option de rappel désactivée',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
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
