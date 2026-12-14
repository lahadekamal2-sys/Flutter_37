import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/entities/local.dart';
import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart';
import '../domain/regles/regles_rappels.dart';
import '../domain/repositories.dart';
import 'animations.dart';
import 'app_theme.dart';
import 'langues.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';

/// Écran Détail d'une séance — fiche §4 écran 4 : bandeaux d'alerte
/// conditionnels, en-tête séance, carte d'informations avec bâtiment &
/// capacité, plan interactif du campus (CustomPainter), bouton rappel.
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
    final couleurs = Theme.of(context).colorScheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final rappels = context.watch<RappelsProvider>();
    final planning = context.watch<PlanningProvider>();
    final selectionCourante = planning.selection ?? selection;
    final rappelActif = rappels.estActif(selectionCourante, jour, seance);
    final accent = FsoPalette.couleurType(seance.type, sombre: sombre);

    return Scaffold(
      appBar: AppBar(
        title: Text(t(context, 'Détail de la séance')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Bandeau d'alerte conditionnel : annulation d'abord, puis salle.
          if (seance.annulee) ...[
            _bandeauAlerte(
              context,
              couleur: FsoPalette.redAccent,
              icone: Icons.block_rounded,
              texte: t(context, 'Séance annulée'),
            ),
            const SizedBox(height: 12),
          ] else if (seance.estimee) ...[
            _bandeauAlerte(
              context,
              couleur: FsoPalette.amberAccent,
              icone: Icons.schedule_rounded,
              texte: t(
                context,
                'Brouillon estimé · rappels désactivés jusqu’à confirmation',
              ),
            ),
            const SizedBox(height: 12),
          ] else if (salleModifiee(seance)) ...[
            _bandeauAlerte(
              context,
              couleur: FsoPalette.redAccent,
              icone: Icons.swap_horiz_rounded,
              texte:
                  '${t(context, 'Salle modifiée')} · '
                  '${seance.ancienneSalle} → ${seance.salle}',
            ),
            const SizedBox(height: 12),
          ],
          // En-tête séance : tag, jour + horaire, module 22 px w800.
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: couleurs.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: couleurs.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    HeroSeance(
                      seanceId: seance.id,
                      child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        seance.type,
                        style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${joursSemaine[jour]} · '
                      '${formaterHoraire(seance.horaire)}',
                      style: TextStyle(
                        color: couleurs.onSurfaceVariant,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFeatures: FsoTypographie.chiffresTabulaires,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  seance.matiere,
                  style: TextStyle(
                    fontFamily: FsoTypographie.famille,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    color: seance.annulee ? couleurs.onSurfaceVariant : null,
                    decoration: seance.annulee
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Carte d'informations : enseignant, salle compacte, bâtiment.
          _ChargeurLocal(
            salle: seance.salle,
            builder: (context, local) => Column(
              children: [
                _carteInformations(context, local),
                const SizedBox(height: 14),
                // Plan schématique du campus (CustomPainter).
                _planCampus(context, local),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!seance.annulee && !seance.estimee) ...[
            SwitchListTile(
              secondary: const Icon(Icons.notifications_none),
              title: Text(
                '${t(context, 'Rappel')} ${rappels.rappelMinutes} '
                '${t(context, 'min avant')}',
              ),
              value: rappelActif,
              activeThumbColor: couleurs.primary,
              onChanged: (valeur) => _changerRappel(context, valeur),
              tileColor: couleurs.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: couleurs.outlineVariant),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _bandeauAlerte(
    BuildContext context, {
    required Color couleur,
    required IconData icone,
    required String texte,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: couleur.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icone, size: 18, color: couleur),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texte,
              style: TextStyle(
                color: couleur,
                fontWeight: FontWeight.w700,
                fontSize: 13,
                fontFeatures: FsoTypographie.chiffresTabulaires,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _carteInformations(BuildContext context, LocalisationCampus local) {
    final couleurs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: couleurs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: couleurs.outlineVariant),
      ),
      child: Column(
        children: [
          _ligne(context, t(context, 'Enseignant'), seance.enseignant),
          Divider(height: 22, color: couleurs.outlineVariant),
          _ligne(context, t(context, 'Salle'), seance.salle),
          Divider(height: 22, color: couleurs.outlineVariant),
          _ligne(
            context,
            t(context, 'Bâtiment & capacité'),
            '${local.batiment} · ${local.etage} · '
            '${local.capacite} ${t(context, 'places')}',
          ),
        ],
      ),
    );
  }

  Widget _planCampus(BuildContext context, LocalisationCampus local) {
    final couleurs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: couleurs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: couleurs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t(context, 'Plan du campus'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 190,
            width: double.infinity,
            child: CustomPaint(
              painter: _PlanCampusPainter(
                lignes: Theme.of(context).colorScheme.outlineVariant,
                remplissage: Theme.of(context)
                    .colorScheme
                    .surfaceContainerLowest,
                selection: couleurs.primary,
                texte: couleurs.onSurfaceVariant,
                batiActif: local.bloc,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${local.batiment} — ${local.etage}',
            style: TextStyle(
              color: couleurs.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ligne(BuildContext context, String label, String valeur) {
    final couleurs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 148,
          child: Text(
            label,
            style: TextStyle(color: couleurs.onSurfaceVariant, fontSize: 12.5),
          ),
        ),
        Expanded(
          child: Text(
            valeur,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: couleurs.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              fontFeatures: FsoTypographie.chiffresTabulaires,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _changerRappel(BuildContext context, bool actif) async {
    final messager = ScaffoldMessenger.of(context);
    final rappels = context.read<RappelsProvider>();
    final planning = context.read<PlanningProvider>();
    final selectionCourante = planning.selection ?? selection;
    var message = actif
        ? '${t(context, 'Rappel activé')} — ${rappels.rappelMinutes} '
              '${t(context, 'min avant')}, $semainesProgrammees '
              '${t(context, 'Semaine')}s'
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

/// Localisation schématique d'une salle sur le campus (bloc, étage,
/// capacité) — fiche §4 écran 4, « Bâtiment & capacité ».
class LocalisationCampus {
  const LocalisationCampus({
    required this.bloc,
    required this.batiment,
    required this.etage,
    required this.capacite,
  });

  final int bloc;
  final String batiment;
  final String etage;
  final int capacite;

  /// Local issu du catalogue de l'administration (données réelles de l'app).
  factory LocalisationCampus.depuisLocal(LocalSalle local) =>
      LocalisationCampus(
        bloc: local.bloc.clamp(0, 3),
        batiment: local.batiment,
        etage: local.etage,
        capacite: local.capacite,
      );

  /// Repli quand la salle n'est pas dans le catalogue : déduction par le nom.
  /// Numéros de bloc alignés sur le plan : 0 amphis, 1 bloc central,
  /// 2 labos et salles info (TP), 3 salles de TD.
  static final _registre = <RegExp, LocalisationCampus>{
    RegExp(r'amphi', caseSensitive: false): const LocalisationCampus(
      bloc: 0,
      batiment: 'Amphithéâtre',
      etage: 'RDC',
      capacite: 250,
    ),
    RegExp(r'labo|info', caseSensitive: false): const LocalisationCampus(
      bloc: 2,
      batiment: 'Laboratoires et salles info',
      etage: '1er étage',
      capacite: 30,
    ),
    RegExp(
      r'bloc\s*[a-e]|salle\s*[a-e]|\btd\b',
      caseSensitive: false,
    ): const LocalisationCampus(
      bloc: 3,
      batiment: 'Bloc pédagogique',
      etage: '1er étage',
      capacite: 60,
    ),
  };

  static const _defaut = LocalisationCampus(
    bloc: 1,
    batiment: 'Bloc central',
    etage: 'RDC',
    capacite: 40,
  );

  static LocalisationCampus pourSalle(String salle) {
    for (final entree in _registre.entries) {
      if (entree.key.hasMatch(salle)) return entree.value;
    }
    return _defaut;
  }
}

/// Plan schématique du campus : blocs dessinés, salle de la séance mise en
/// évidence en accent (CustomPainter, fiche §4 écran 4).
class _PlanCampusPainter extends CustomPainter {
  const _PlanCampusPainter({
    required this.lignes,
    required this.remplissage,
    required this.selection,
    required this.texte,
    required this.batiActif,
  });

  final Color lignes;
  final Color remplissage;
  final Color selection;
  final Color texte;
  final int batiActif;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final peintreFond = Paint()..color = remplissage;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(14)),
      Paint()..color = lignes.withValues(alpha: 0.25),
    );

    final blocs = [
      Rect.fromLTWH(
        rect.width * 0.06,
        rect.height * 0.12,
        rect.width * 0.42,
        rect.height * 0.30,
      ),
      Rect.fromLTWH(
        rect.width * 0.54,
        rect.height * 0.12,
        rect.width * 0.40,
        rect.height * 0.30,
      ),
      Rect.fromLTWH(
        rect.width * 0.06,
        rect.height * 0.52,
        rect.width * 0.42,
        rect.height * 0.34,
      ),
      Rect.fromLTWH(
        rect.width * 0.54,
        rect.height * 0.52,
        rect.width * 0.40,
        rect.height * 0.34,
      ),
    ];
    const noms = ['Amphis', 'Bloc central', 'Labos & info', 'Salles de TD'];

    for (var index = 0; index < blocs.length; index++) {
      final actif = index == batiActif;
      final peintre = Paint()
        ..color = actif ? selection.withValues(alpha: 0.16) : peintreFond.color
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(blocs[index], const Radius.circular(10)),
        peintre,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(blocs[index], const Radius.circular(10)),
        Paint()
          ..color = actif ? selection : lignes
          ..style = PaintingStyle.stroke
          ..strokeWidth = actif ? 2 : 1.2,
      );
      final peintreTexte = TextPainter(
        text: TextSpan(
          text: noms[index],
          style: TextStyle(
            fontSize: 11,
            fontWeight: actif ? FontWeight.w800 : FontWeight.w600,
            color: actif ? selection : texte,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      peintreTexte.paint(
        canvas,
        Offset(
          blocs[index].center.dx - peintreTexte.width / 2,
          blocs[index].center.dy - peintreTexte.height / 2,
        ),
      );
    }

    // Allée centrale.
    canvas.drawLine(
      Offset(rect.width * 0.5, rect.height * 0.08),
      Offset(rect.width * 0.5, rect.height * 0.92),
      Paint()
        ..color = lignes.withValues(alpha: 0.5)
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant _PlanCampusPainter ancien) =>
      ancien.batiActif != batiActif;
}

/// Charge le local de la salle depuis le catalogue ; affiche d'abord le repli
/// déduit du nom, puis le local réel dès qu'il est trouvé.
class _ChargeurLocal extends StatefulWidget {
  const _ChargeurLocal({required this.salle, required this.builder});

  final String salle;
  final Widget Function(BuildContext context, LocalisationCampus local)
  builder;

  @override
  State<_ChargeurLocal> createState() => _ChargeurLocalState();
}

class _ChargeurLocalState extends State<_ChargeurLocal> {
  late LocalisationCampus _local = LocalisationCampus.pourSalle(widget.salle);

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final locaux = await context.read<GestionAcademique>().listerLocaux();
      final cle = normaliser(texte: widget.salle);
      for (final local in locaux) {
        if (normaliser(texte: local.nom) == cle) {
          if (mounted) {
            setState(() => _local = LocalisationCampus.depuisLocal(local));
          }
          return;
        }
      }
    } catch (_) {
      // Pas de catalogue disponible : le repli déduit du nom reste affiché.
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _local);
}
