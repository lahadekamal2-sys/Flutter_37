import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/seance.dart';
import '../../domain/regles/regles_planning.dart';
import '../../domain/repositories.dart';
import '../animations.dart';
import '../langues.dart';

/// « Salles libres maintenant » : croise les plannings de tous les groupes
/// avec la liste des locaux pour montrer où s'installer pour réviser.
///
/// Fonctionne hors ligne (données locales). La carte reste invisible tant
/// qu'elle n'a rien d'utile à dire : hors des heures de cours, ou si les
/// données ne sont pas disponibles.
class CarteSallesLibres extends StatefulWidget {
  const CarteSallesLibres({super.key, required this.maintenant});

  final DateTime maintenant;

  @override
  State<CarteSallesLibres> createState() => _CarteSallesLibresState();
}

class _CarteSallesLibresState extends State<CarteSallesLibres> {
  List<String> _locaux = const [];
  List<Map<int, List<Seance>>> _plannings = const [];
  bool _chargee = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    GestionAcademique gestion;
    try {
      gestion = context.read<GestionAcademique>();
    } catch (_) {
      return; // pas de source de données : la carte reste masquée
    }
    try {
      final locaux = await gestion.listerLocaux();
      final selections = await gestion.listerPlannings();
      final plannings = await Future.wait(selections.map(gestion.lirePlanning));
      if (!mounted) return;
      setState(() {
        _locaux = [for (final l in locaux) l.nom];
        _plannings = plannings;
        _chargee = true;
      });
    } catch (_) {
      // Carte facultative : une erreur de lecture ne doit rien bloquer.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_chargee) return const SizedBox.shrink();
    final libres = sallesLibres(
      locaux: _locaux,
      plannings: _plannings,
      maintenant: widget.maintenant,
    );
    if (libres.isEmpty) return const SizedBox.shrink();
    final couleurs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: ApparitionCascade(
        index: 0,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: couleurs.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: couleurs.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.meeting_room_outlined,
                    size: 20,
                    color: couleurs.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t(context, 'Salles libres maintenant'),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    '${libres.length}/${_locaux.length}',
                    style: TextStyle(
                      color: couleurs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                libres.join('   ·   '),
                style: TextStyle(
                  color: couleurs.primary,
                  fontSize: 13,
                  height: 1.7,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
