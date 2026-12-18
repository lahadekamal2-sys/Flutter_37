import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/seance.dart';
import '../../domain/entities/selection.dart';
import '../../domain/regles/regles_planning.dart';
import '../app_theme.dart';
import '../langues.dart';
import '../providers/planning_provider.dart';
import '../providers/rappels_provider.dart';

/// Fiche rapide d'une séance : une carte qui monte du bas de l'écran avec
/// l'essentiel (module, horaire, salle) et le bouton de rappel.
Future<void> ouvrirFeuilleSeance(
  BuildContext context, {
  required Selection selection,
  required int jour,
  required Seance seance,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.18),
    elevation: 0,
    builder: (_) =>
        _FeuilleSeance(selection: selection, jour: jour, seance: seance),
  );
}

class _FeuilleSeance extends StatelessWidget {
  const _FeuilleSeance({
    required this.selection,
    required this.jour,
    required this.seance,
  });

  final Selection selection;
  final int jour;
  final Seance seance;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final accent = FsoPalette.couleurType(seance.type, sombre: sombre);
    final rappels = context.watch<RappelsProvider>();
    final planning = context.watch<PlanningProvider>();
    final selectionCourante = planning.selection ?? selection;
    final actif = rappels.estActif(selectionCourante, jour, seance);
    final modifiee = salleModifiee(seance);
    final rappelPossible = !seance.annulee && !seance.estimee;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: sombre
                  ? [
                      const Color(0xFF1B2230).withValues(alpha: 0.78),
                      const Color(0xFF111723).withValues(alpha: 0.86),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.66),
                      Colors.white.withValues(alpha: 0.56),
                    ],
            ),
            border: Border(
              top: BorderSide(
                color: sombre
                    ? Colors.white.withValues(alpha: 0.18)
                    : Colors.white.withValues(alpha: 0.9),
              ),
            ),
          ),
          child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: couleurs.onSurfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    seance.type,
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    '${joursSemaine[jour]} · ${horaireAffiche(seance.horaire)}',
                    style: TextStyle(
                      color: couleurs.onSurfaceVariant,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              seance.matiere,
              style: TextStyle(
                color: couleurs.onSurface,
                fontSize: 26,
                fontWeight: FontWeight.w800,
                height: 1.15,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 20,
                  color: couleurs.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    seance.salle,
                    style: TextStyle(
                      color: couleurs.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (seance.enseignant.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.person_outline_rounded,
                    size: 20,
                    color: couleurs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      seance.enseignant,
                      style: TextStyle(
                        fontSize: 15,
                        color: couleurs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (seance.annulee || modifiee) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: FsoPalette.redAccent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  seance.annulee
                      ? t(context, 'Séance annulée')
                      : '${t(context, 'Salle modifiée')} · '
                            '${seance.ancienneSalle} → ${seance.salle}',
                  style: const TextStyle(
                    color: FsoPalette.redAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            if (rappelPossible) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('rappel-seance'),
                  style: actif
                      ? FilledButton.styleFrom(
                          backgroundColor: couleurs.primary.withValues(
                            alpha: 0.14,
                          ),
                          foregroundColor: couleurs.primary,
                        )
                      : null,
                  onPressed: () => _changerRappel(context, !actif),
                  icon: Icon(
                    actif
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    size: 20,
                  ),
                  label: Text(
                    actif
                        ? t(context, 'Rappel activé')
                        : '${t(context, 'Rappel')} ${rappels.rappelMinutes} '
                              '${t(context, 'min avant')}',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
        ),
      ),
    );
  }

  Future<void> _changerRappel(BuildContext context, bool actif) async {
    final messager = ScaffoldMessenger.of(context);
    final rappels = context.read<RappelsProvider>();
    final planning = context.read<PlanningProvider>();
    final selectionCourante = planning.selection ?? selection;
    var message = actif
        ? '${t(context, 'Rappel activé')} — ${rappels.rappelMinutes} '
              '${t(context, 'min avant')}'
        : t(context, 'Rappel désactivé');
    try {
      await rappels.basculer(
        selection: selectionCourante,
        jour: jour,
        seance: seance,
        actif: actif,
      );
    } on RappelImpossible catch (erreur) {
      message = erreur.message;
    } catch (erreur) {
      message = 'Rappel indisponible : $erreur';
    }
    messager.showSnackBar(SnackBar(content: Text(message)));
  }
}
