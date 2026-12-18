import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/seance.dart';
import '../../domain/regles/regles_planning.dart';
import '../../domain/repositories.dart';
import '../animations.dart';
import '../langues.dart';
import 'carte_verre.dart';

/// Locaux du catalogue et plannings de tous les groupes (lecture locale).
typedef DonneesSalles = ({
  List<String> locaux,
  List<Map<int, List<Seance>>> plannings,
});

({DateTime instant, DonneesSalles donnees})? _cacheSalles;

/// Charge les données nécessaires au calcul des salles libres ; `null` si la
/// source n'est pas disponible (la fonction reste alors invisible).
Future<DonneesSalles?> chargerDonneesSalles(BuildContext context) async {
  // Lire les plannings de tous les groupes est coûteux : on garde le résultat
  // une minute pour ne pas le refaire à chaque retour sur l'écran Aujourd'hui.
  final cache = _cacheSalles;
  if (cache != null &&
      DateTime.now().difference(cache.instant) < const Duration(minutes: 1)) {
    return cache.donnees;
  }
  try {
    final gestion = context.read<GestionAcademique>();
    final locaux = await gestion.listerLocaux();
    final selections = await gestion.listerPlannings();
    final plannings = await Future.wait(selections.map(gestion.lirePlanning));
    final donnees = (
      locaux: [for (final l in locaux) l.nom],
      plannings: plannings,
    );
    _cacheSalles = (instant: DateTime.now(), donnees: donnees);
    return donnees;
  } catch (_) {
    return null;
  }
}

/// Salles libres à l'instant donné. Hors des cours (pause, soir, dimanche),
/// aucune salle n'est occupée : tous les locaux sont libres.
List<String> sallesLibresMaintenant(DonneesSalles donnees, DateTime instant) {
  final enCours = seancesEnCours(donnees.plannings, instant).isNotEmpty;
  if (!enCours) return List.of(donnees.locaux);
  return sallesLibres(
    locaux: donnees.locaux,
    plannings: donnees.plannings,
    maintenant: instant,
  );
}

/// Ligne compacte « Salles libres » de l'écran Aujourd'hui : elle mène à
/// l'écran dédié [SallesLibresScreen]. Invisible tant qu'elle n'a rien
/// d'utile à dire (hors des heures de cours ou sans données).
class CarteSallesLibres extends StatefulWidget {
  const CarteSallesLibres({super.key, required this.maintenant});

  final DateTime maintenant;

  @override
  State<CarteSallesLibres> createState() => _CarteSallesLibresState();
}

class _CarteSallesLibresState extends State<CarteSallesLibres> {
  DonneesSalles? _donnees;
  Timer? _minuteur;

  @override
  void initState() {
    super.initState();
    // Après l'affichage de l'écran : l'onglet apparaît tout de suite, la
    // ligne arrive ensuite.
    _minuteur = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      final d = await chargerDonneesSalles(context);
      if (mounted) setState(() => _donnees = d);
    });
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final donnees = _donnees;
    if (donnees == null) return const SizedBox.shrink();
    final libres = sallesLibresMaintenant(donnees, widget.maintenant);
    if (libres.isEmpty) return const SizedBox.shrink();
    final couleurs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: ApparitionCascade(
        index: 0,
        child: EffetAppui(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).push(
              PageRouteBuilder<void>(
                pageBuilder: (_, _, _) => SallesLibresScreen(donnees: donnees),
                transitionsBuilder: (_, animation, _, enfant) =>
                    FadeTransition(opacity: animation, child: enfant),
              ),
            ),
            child: CarteVerre(
              rayon: 16,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Icon(
                    Icons.meeting_room_rounded,
                    size: 21,
                    color: couleurs.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t(context, 'Salles libres'),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: couleurs.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${libres.length}',
                      style: TextStyle(
                        color: couleurs.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: couleurs.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Écran « Salles libres » : tous les locaux regroupés par bâtiment, les
/// salles libres en couleur, les salles occupées estompées.
class SallesLibresScreen extends StatelessWidget {
  const SallesLibresScreen({super.key, required this.donnees, this.maintenant});

  final DonneesSalles donnees;
  final DateTime? maintenant;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    final instant = maintenant ?? DateTime.now();
    final libres = sallesLibresMaintenant(donnees, instant).toSet();
    final groupes = grouperSallesParBloc(donnees.locaux);
    final aucunCours = seancesEnCours(donnees.plannings, instant).isEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(t(context, 'Salles libres'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${libres.length}',
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    color: couleurs.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    '${t(context, 'libres sur')} ${donnees.locaux.length}',
                    style: TextStyle(color: couleurs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            if (aucunCours)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  t(context, 'Pas de cours en ce moment'),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: couleurs.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 18),
            for (var i = 0; i < groupes.length; i++)
              ApparitionCascade(
                index: i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: CarteVerre(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          groupes[i].bloc,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final salle in groupes[i].salles)
                              _PuceSalle(
                                libelle: salle.libelle,
                                libre: libres.contains(salle.nom),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PuceSalle extends StatelessWidget {
  const _PuceSalle({required this.libelle, required this.libre});

  final String libelle;
  final bool libre;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: libre
            ? couleurs.primary.withValues(alpha: 0.14)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: libre
              ? couleurs.primary.withValues(alpha: 0.4)
              : couleurs.outlineVariant,
        ),
      ),
      child: Text(
        libelle,
        style: TextStyle(
          fontSize: 13,
          fontWeight: libre ? FontWeight.w700 : FontWeight.w500,
          color: libre
              ? couleurs.primary
              : couleurs.onSurfaceVariant.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}
