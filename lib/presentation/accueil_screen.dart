import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/entities/type_seance.dart';
import '../domain/regles/regles_planning.dart';
import 'animations.dart';
import 'app_theme.dart';
import 'detail_seance_screen.dart';
import 'format_date.dart';
import 'langues.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';
import 'widgets/carte_salles_libres.dart';
import 'widgets/fso_logo_mark.dart';

/// Écran Aujourd'hui — fiche §4 écran 2 : pull-to-refresh, bannière
/// « Bienvenue » épurée, segment [Tous|Cours|TD|TP], tuiles du jour avec
/// décompte en direct, puis carte « Prochaine séance » en dessous.
class AccueilScreen extends StatefulWidget {
  const AccueilScreen({
    super.key,
    required this.selection,
    required this.onVoirSemaine,
    this.onChangerGroupe,
  });

  final Selection selection;
  final VoidCallback onVoirSemaine;

  /// Ouvre le choix filière / semestre / groupe (chevron de l'en-tête).
  final VoidCallback? onChangerGroupe;

  @override
  State<AccueilScreen> createState() => _AccueilScreenState();
}

class _AccueilScreenState extends State<AccueilScreen> {
  static const _filtres = ['Tous', 'Cours', 'TD', 'TP'];

  String _filtreSelectionne = _filtres.first;
  DateTime _maintenant = DateTime.now();
  Timer? _horloge;

  @override
  void initState() {
    super.initState();
    _horloge = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _maintenant = DateTime.now());
    });
  }

  @override
  void dispose() {
    _horloge?.cancel();
    super.dispose();
  }

  bool _correspondAuFiltre(Seance seance) => switch (_filtreSelectionne) {
    'Cours' => seance.typeSeance == TypeSeance.cours,
    'TD' => seance.typeSeance == TypeSeance.td,
    'TP' => seance.typeSeance == TypeSeance.tp,
    _ => true,
  };

  /// Jour de planning d'aujourd'hui ; `null` le dimanche (pas de cours).
  int? get _jourActuel => indiceJourPlanning(_maintenant);

  /// Recharge les données locales et resynchronise les rappels.
  Future<void> _rafraichir() async {
    final planning = context.read<PlanningProvider>();
    final rappels = context.read<RappelsProvider>();
    final ancien = copierPlanning(planning.seances);
    await planning.charger(widget.selection);
    if (planning.erreur != null) return;
    try {
      await rappels.enregistrerModifications(
        selection: widget.selection,
        ancien: ancien,
        nouveau: planning.seances,
      );
      await rappels.synchroniser(widget.selection, planning.seances);
    } catch (_) {
      // Les rappels sont renouvelés à la prochaine ouverture.
    }
  }

  String _heure(int minutes) => formaterHeure(
    '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}',
  );

  String _duree(int minutes) => libelleDuree(context, minutes);

  @override
  Widget build(BuildContext context) {
    final planning = context.watch<PlanningProvider>();
    final jourActuel = _jourActuel;
    final toutesDuJour = [
      if (jourActuel != null)
        ...(planning.seances[jourActuel] ?? const <Seance>[]),
    ];
    final seancesDuJour = [
      for (final seance in toutesDuJour)
        if (_correspondAuFiltre(seance)) seance,
    ]..sort((a, b) => comparerHoraires(a.horaire, b.horaire));
    final compteurs = <String, int>{
      'Tous': toutesDuJour.length,
      'Cours': toutesDuJour
          .where((s) => s.typeSeance == TypeSeance.cours)
          .length,
      'TD': toutesDuJour.where((s) => s.typeSeance == TypeSeance.td).length,
      'TP': toutesDuJour.where((s) => s.typeSeance == TypeSeance.tp).length,
    };

    final prochaine = prochaineSeance(
      planning.seances,
      _maintenant,
      filtre: _correspondAuFiltre,
    );
    // Journée finie (ou vide) : la prochaine séance passe avant la liste.
    final journeeFinie =
        seancesDuJour.isEmpty ||
        seancesDuJour.every(
          (s) =>
              s.annulee ||
              statutHoraire(s.horaire, _maintenant) == StatutSeance.passee,
        );
    final afficherProchaine =
        prochaine != null &&
        !seancesDuJour.any(
          (s) => s.id != null
              ? s.id == prochaine.seance.id
              : identical(s, prochaine.seance),
        );
    final blocProchaine = afficherProchaine
        ? _sectionProchaine(context, prochaine)
        : null;

    return SafeArea(
      top: true,
      bottom: false,
      child: RefreshIndicator.adaptive(
        onRefresh: _rafraichir,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              children: [
                _banniere(context),
                const SizedBox(height: 12),
                _segmentFiltres(context, compteurs),
                const SizedBox(height: 20),
                if (blocProchaine != null && journeeFinie) ...[
                  blocProchaine,
                  const SizedBox(height: 20),
                ],
                _sectionAujourdhui(context, seancesDuJour),
                if (blocProchaine != null && !journeeFinie) ...[
                  const SizedBox(height: 20),
                  blocProchaine,
                ],
                CarteSallesLibres(maintenant: _maintenant),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Bannière : logo, profil (filière · semestre · groupe) et date du jour.
  Widget _banniere(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    final selection = widget.selection;
    final codeFiliere = selection.filiere.split(' — ').first.trim();
    return Material(
      color: couleurs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: couleurs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onChangerGroupe,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
        children: [
          const FsoLogoMark(taille: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$codeFiliere · ${selection.semestre} · ${selection.groupe}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FsoTypographie.famille,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    height: 1.1,
                    color: couleurs.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  libelleDate(context, _maintenant),
                  style: TextStyle(
                    fontSize: 13,
                    color: couleurs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (widget.onChangerGroupe != null)
            Icon(
              Icons.expand_more_rounded,
              color: couleurs.onSurfaceVariant,
              semanticLabel: t(context, 'Modifier'),
            ),
        ],
      ),
        ),
      ),
    );
  }

  /// Segment unique [Tous | Cours | TD | TP] sur fond bande de segments.
  Widget _segmentFiltres(BuildContext context, Map<String, int> compteurs) {
    final couleurs = Theme.of(context).colorScheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final fondSegment = sombre
        ? FsoPalette.darkSegmentBg
        : FsoPalette.lightSegmentBg;
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: fondSegment,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final filtre in _filtres)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _filtreSelectionne = filtre),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _filtreSelectionne == filtre
                        ? couleurs.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        filtre == 'Tous' || filtre == 'Cours'
                            ? t(context, filtre)
                            : filtre,
                        style: TextStyle(
                          fontFamily: FsoTypographie.famille,
                          fontSize: 12.5,
                          fontWeight: _filtreSelectionne == filtre
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: _filtreSelectionne == filtre
                              ? couleurs.onSurface
                              : couleurs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${compteurs[filtre] ?? 0}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: couleurs.onSurfaceVariant.withValues(
                            alpha: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Section Aujourd'hui : lien « Voir la semaine » à droite, liste
  /// chronologique des tuiles ou carte vide (fiche §4).
  Widget _sectionAujourdhui(BuildContext context, List<Seance> seancesDuJour) {
    final couleurs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              t(context, "Aujourd'hui"),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            TextButton(
              onPressed: widget.onVoirSemaine,
              child: Text(t(context, 'Voir la semaine')),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (seancesDuJour.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 34),
            decoration: BoxDecoration(
              color: couleurs.surface,
              border: Border.all(color: couleurs.outlineVariant),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.event_busy_outlined,
                  size: 32,
                  color: couleurs.onSurfaceVariant,
                ),
                const SizedBox(height: 8),
                Text(
                  _jourActuel == null
                      ? t(context, 'Pas de cours le dimanche.')
                      : t(context, 'Aucune séance prévue.'),
                  style: TextStyle(color: couleurs.onSurfaceVariant),
                ),
              ],
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: couleurs.surface,
              border: Border.all(color: couleurs.outlineVariant),
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var index = 0; index < seancesDuJour.length; index++) ...[
                  ApparitionCascade(
                    key: ValueKey(
                      'cascade-${seancesDuJour[index].id ?? seancesDuJour[index].matiere}-${seancesDuJour[index].horaire}',
                    ),
                    index: index,
                    child: TuileSeance(
                    seance: seancesDuJour[index],
                    maintenant: _maintenant,
                    duree: _duree,
                    heure: _heure,
                    onOuvrir: () => _ouvrirDetail(seancesDuJour[index]),
                  ),
                  ),
                  if (index < seancesDuJour.length - 1)
                    Divider(
                      height: 1,
                      indent: 70,
                      color: couleurs.outlineVariant.withValues(alpha: 0.6),
                    ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  /// Section Prochaine séance, positionnée en dessous (fiche §4).
  Widget _sectionProchaine(
    BuildContext context,
    ProchaineSeance? prochaine,
  ) {
    if (prochaine == null) return const SizedBox.shrink();
    final horaire = lireHoraire(prochaine.seance.horaire);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t(context, 'Prochaine séance'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        CarteProchaineSeance(
          jour: prochaine.jour,
          seance: prochaine.seance,
          enCours: prochaine.enCours,
          minutesAvant: prochaine.minutesAvant,
          minutesRestantes: horaire == null
              ? null
              : horaire.fin - (_maintenant.hour * 60 + _maintenant.minute),
          heureDebut: horaire == null ? null : _heure(horaire.debut),
          duree: _duree,
          onOuvrir: () => _ouvrirDetail(prochaine.seance),
        ),
      ],
    );
  }

  void _ouvrirDetail(Seance seance) {
    final jour = context.read<PlanningProvider>().jourDe(seance);
    if (jour == null) return;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => DetailSeanceScreen(
          selection: widget.selection,
          jour: jour,
          seance: seance,
        ),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: AppMotion.page,
      ),
    );
  }
}

/// Tuile du jour : barre colorée 4 px, horaire accentué, décompte en direct,
/// titre barré si annulée, salle/enseignant, tag type, cloche de rappel.
class TuileSeance extends StatelessWidget {
  const TuileSeance({
    super.key,
    required this.seance,
    required this.maintenant,
    required this.duree,
    required this.heure,
    required this.onOuvrir,
    this.estAujourdhui = true,
  });

  final Seance seance;
  final DateTime maintenant;

  /// Faux quand la tuile appartient à un autre jour que aujourd'hui : aucun
  /// décompte ni statut « en cours » (l'heure seule ne suffit pas).
  final bool estAujourdhui;
  final String Function(int minutes) duree;
  final String Function(int minutes) heure;
  final VoidCallback onOuvrir;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final modifiee = salleModifiee(seance);
    final horaire = lireHoraire(seance.horaire);
    final statut = seance.annulee
        ? StatutSeance.passee
        : estAujourdhui
        ? statutHoraire(seance.horaire, maintenant)
        : StatutSeance.aVenir;
    final accent = seance.annulee || modifiee
        ? FsoPalette.redAccent
        : FsoPalette.couleurType(seance.type, sombre: sombre);

    final terminee = estAujourdhui && !seance.annulee && statut == StatutSeance.passee;
    final minutesActuelles = maintenant.hour * 60 + maintenant.minute;
    final minutesAvant = horaire == null || !estAujourdhui
        ? null
        : horaire.debut - minutesActuelles;
    final minutesRestantes = horaire == null || !estAujourdhui
        ? null
        : horaire.fin - minutesActuelles;

    return EffetAppui(
      child: FlashChangement(
        valeur: '${seance.salle}|${seance.annulee}',
        child: AnimatedOpacity(
          opacity: seance.annulee ? 0.6 : (terminee ? 0.55 : 1),
          duration: FsoMouvement.courte,
          curve: FsoMouvement.courbe,
          child: InkWell(
      onTap: onOuvrir,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 4,
              height: 56,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (terminee) ...[
                        Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: couleurs.onSurfaceVariant,
                        ),
                        const SizedBox(width: 3),
                      ],
                      Flexible(
                        child: Text(
                        formaterHoraire(seance.horaire),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accent,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: FsoTypographie.chiffresTabulaires,
                        ),
                      ),
                      ),
                      const SizedBox(width: 8),
                      HeroSeance(
                        seanceId: seance.id,
                        child: _TagType(seance: seance, sombre: sombre),
                      ),
                      const Spacer(),
                      if (statut == StatutSeance.enCours &&
                          minutesRestantes != null)
                        _badgeLive(
                          context,
                          t(context, 'En cours'),
                          '${t(context, 'Reste')} ${duree(minutesRestantes)}',
                          FsoPalette.greenAccent,
                          horaire == null ? null : minutesRestantes,
                          horaire,
                        )
                      else if (statut == StatutSeance.aVenir &&
                          minutesAvant != null &&
                          minutesAvant > 0)
                        _badgeLive(
                          context,
                          '${t(context, 'Dans')} ${duree(minutesAvant)}',
                          null,
                          accent,
                          null,
                          null,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    seance.matiere,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: couleurs.onSurface,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      decoration: seance.annulee
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    seance.annulee
                        ? t(context, 'Annulée')
                        : modifiee
                        ? '${t(context, 'Salle modifiée')} · ${seance.ancienneSalle} → ${seance.salle}'
                        : '${seance.salle} · ${seance.enseignant}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: seance.annulee || modifiee
                          ? FsoPalette.redAccent
                          : couleurs.onSurfaceVariant,
                      fontSize: 11.5,
                      fontWeight: modifiee ? FontWeight.w600 : FontWeight.w400,
                      fontFeatures: FsoTypographie.chiffresTabulaires,
                    ),
                  ),
                  if (seance.estimee) ...[
                    const SizedBox(height: 3),
                    Text(
                      t(context, 'Brouillon estimé · rappels désactivés'),
                      style: TextStyle(
                        color: FsoPalette.amberAccent,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            _BoutonRappelRapide(seance: seance),
          ],
        ),
      ),
    ),
        ),
      ),
    );
  }

  Widget _badgeLive(
    BuildContext context,
    String titre,
    String? sousTexte,
    Color couleur,
    int? minutesRestantes,
    ({int debut, int fin})? horaire,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: couleur.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            titre,
            style: TextStyle(
              color: couleur,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              fontFeatures: FsoTypographie.chiffresTabulaires,
            ),
          ),
        ),
        if (sousTexte != null) ...[
          const SizedBox(height: 4),
          SizedBox(
            width: 86,
            child: LinearProgressIndicator(
              value: horaire == null
                  ? null
                  : (1 - (minutesRestantes! / (horaire.fin - horaire.debut)))
                        .clamp(0.0, 1.0),
              minHeight: 3,
              backgroundColor: couleur.withValues(alpha: 0.15),
              color: couleur,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ],
    );
  }
}

/// Tag court du type de séance (CM / TD / TP) dans la couleur sémantique.
class _TagType extends StatelessWidget {
  const _TagType({required this.seance, required this.sombre});

  final Seance seance;
  final bool sombre;

  @override
  Widget build(BuildContext context) {
    final couleur = FsoPalette.couleurType(seance.type, sombre: sombre);
    final libelle = switch (seance.typeSeance) {
      TypeSeance.cours => 'CM',
      TypeSeance.td => 'TD',
      TypeSeance.tp => 'TP',
      null => seance.type,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        libelle,
        style: TextStyle(
          color: couleur,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Cloche de rappel rapide sur la tuile (fiche §4 — tuile du jour).
class _BoutonRappelRapide extends StatelessWidget {
  const _BoutonRappelRapide({required this.seance});

  final Seance seance;

  @override
  Widget build(BuildContext context) {
    final rappels = context.watch<RappelsProvider>();
    final planning = context.watch<PlanningProvider>();
    final selection = planning.selection;
    final jour = planning.jourDe(seance);
    final actif = selection != null && jour != null
        ? rappels.estActif(selection, jour, seance)
        : false;

    if (seance.annulee || seance.estimee) {
      return const SizedBox(width: 8);
    }

    return IconButton(
      visualDensity: VisualDensity.compact,
      tooltip: actif
          ? t(context, 'Rappel désactivé')
          : t(context, 'Activer le rappel'),
      icon: Icon(
        actif ? Icons.notifications_active_rounded : Icons.notifications_none,
        size: 20,
        color: actif
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      onPressed: selection == null || jour == null
          ? null
          : () async {
              final messager = ScaffoldMessenger.of(context);
              try {
                await rappels.basculer(
                  selection: selection,
                  jour: jour,
                  seance: seance,
                  actif: !actif,
                );
              } on RappelImpossible catch (erreur) {
                messager.showSnackBar(SnackBar(content: Text(erreur.message)));
              } catch (_) {
                messager.showSnackBar(
                  const SnackBar(content: Text('Rappel indisponible')),
                );
              }
            },
    );
  }
}

/// Carte vedette « Prochaine séance » : badge jour + heure, cloche, tag,
/// titre 19 px w800, puces Horaire · Salle · Enseignant, bandeau rouge si
/// la salle a été modifiée (fiche §4 — _HeroSessionCard).
class CarteProchaineSeance extends StatelessWidget {
  const CarteProchaineSeance({
    super.key,
    required this.jour,
    required this.seance,
    required this.enCours,
    required this.minutesAvant,
    this.minutesRestantes,
    required this.heureDebut,
    required this.duree,
    required this.onOuvrir,
  });

  final int jour;
  final Seance seance;
  final bool enCours;
  final int minutesAvant;
  final int? minutesRestantes;
  final String? heureDebut;
  final String Function(int minutes) duree;
  final VoidCallback onOuvrir;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final modifiee = salleModifiee(seance);

    return EffetAppui(
      child: Material(
      color: couleurs.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOuvrir,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: couleurs.outlineVariant),
            borderRadius: BorderRadius.circular(18),
            boxShadow: FsoPalette.ombreDouce(
              Theme.of(context).brightness,
              blur: 14,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: couleurs.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${joursSemaine[jour]} · ${heureDebut ?? formaterHeure(seance.horaire.split(' - ').first)}',
                      style: TextStyle(
                        color: couleurs.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        fontFeatures: FsoTypographie.chiffresTabulaires,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _TagType(seance: seance, sombre: sombre),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                seance.matiere,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: FsoTypographie.famille,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.35,
                  color: couleurs.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                runSpacing: 5,
                children: [
                  _puce(
                    context,
                    Icons.access_time_rounded,
                    formaterHoraire(seance.horaire),
                  ),
                  _puce(context, Icons.location_on_outlined, seance.salle),
                  _puce(
                    context,
                    Icons.person_outline_rounded,
                    seance.enseignant,
                  ),
                ],
              ),
              if (enCours) ...[
                const SizedBox(height: 8),
                Text(
                  '${t(context, 'En cours')} · '
                  '${t(context, 'Reste')} ${duree(minutesRestantes ?? 0)}',
                  style: TextStyle(
                    color: FsoPalette.greenAccent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ] else if (minutesAvant > 0) ...[
                const SizedBox(height: 8),
                Text(
                  '${t(context, 'Dans')} ${duree(minutesAvant)}',
                  style: TextStyle(
                    color: couleurs.primary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: FsoTypographie.chiffresTabulaires,
                  ),
                ),
              ],
              if (modifiee) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: FsoPalette.redAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: FsoPalette.redAccent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    '${t(context, 'Salle modifiée')} · '
                    '${seance.ancienneSalle} → ${seance.salle}',
                    style: TextStyle(
                      color: FsoPalette.redAccent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      fontFeatures: FsoTypographie.chiffresTabulaires,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _puce(BuildContext context, IconData icone, String texte) {
    final couleurs = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 14, color: couleurs.onSurfaceVariant),
        const SizedBox(width: 5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Text(
            texte,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: couleurs.onSurfaceVariant,
              fontSize: 12,
              fontFeatures: FsoTypographie.chiffresTabulaires,
            ),
          ),
        ),
      ],
    );
  }
}
