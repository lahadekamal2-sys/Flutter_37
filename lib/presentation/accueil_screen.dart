import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../domain/entities/seance.dart';
import '../domain/regles/regles_planning.dart';
import 'app_theme.dart';
import 'widgets/carte_bienvenue.dart';
import 'widgets/carte_seance_accueil.dart';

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

  ({MapEntry<int, Seance> seance, int minutesAvant, bool enCours})?
  get _prochaineSeance {
    final jourActuel = _maintenant.weekday == DateTime.sunday
        ? 0
        : _maintenant.weekday - 1;
    final minutesActuelles = _maintenant.hour * 60 + _maintenant.minute;

    for (var decalage = 0; decalage < joursSemaine.length; decalage++) {
      final jour = (jourActuel + decalage) % joursSemaine.length;
      final seances = List<Seance>.of(widget.seancesParJour[jour] ?? const [])
        ..sort((a, b) => a.horaire.compareTo(b.horaire));
      for (final seance in seances) {
        final horaire = lireHoraire(seance.horaire);
        if (horaire == null) continue;

        final enCours =
            decalage == 0 &&
            horaire.debut <= minutesActuelles &&
            minutesActuelles < horaire.fin;
        if (enCours) {
          return (
            seance: MapEntry(jour, seance),
            minutesAvant: 0,
            enCours: true,
          );
        }

        final minutesAvant =
            decalage * 24 * 60 + horaire.debut - minutesActuelles;
        if (minutesAvant >= 0) {
          return (
            seance: MapEntry(jour, seance),
            minutesAvant: minutesAvant,
            enCours: false,
          );
        }
      }
    }
    return null;
  }

  String _heure(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  String _duree(int minutes) {
    if (minutes < 60) return '$minutes min';
    final heures = minutes ~/ 60;
    final restantes = minutes % 60;
    return restantes == 0 ? '${heures}h' : '${heures}h ${restantes}min';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final canvas = Theme.of(context).scaffoldBackgroundColor;
    final seances = _seancesFiltrees;
    final parJour = <int, List<MapEntry<int, Seance>>>{};
    for (final seance in seances) {
      parJour.putIfAbsent(seance.key, () => []).add(seance);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: Image.asset(
              'assets/campus/campus-esplanade.jpg',
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              semanticLabel: 'Campus de la Faculté des Sciences d’Oujda',
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.28, 0.68, 1],
                  colors: [
                    canvas.withValues(alpha: 0.12),
                    canvas.withValues(alpha: 0.04),
                    canvas.withValues(alpha: 0.15),
                    canvas.withValues(alpha: 0.3),
                  ],
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                children: [
                  _buildHero(context),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Filtrer les séances',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        '${seances.length} séances',
                        key: const ValueKey('home-session-count'),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final filtre in _filtres)
                        ChoiceChip(
                          label: Text(filtre),
                          selected: filtre == _filtreSelectionne,
                          showCheckmark: false,
                          onSelected: (_) =>
                              setState(() => _filtreSelectionne = filtre),
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _filtreSelectionne == 'Tous'
                              ? 'Programme de la semaine'
                              : 'Séances · $_filtreSelectionne',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                        ),
                      ),
                      Icon(
                        Icons.calendar_month_outlined,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (seances.isEmpty)
                    _buildEtatVide(context)
                  else
                    for (final jour in parJour.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
                        child: Row(
                          children: [
                            Text(
                              joursSemaine[jour.key].toUpperCase(),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.1,
                                  ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Divider(color: colors.outlineVariant),
                            ),
                          ],
                        ),
                      ),
                      _buildListeJour(context, jour.value),
                    ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHero(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final prochaine = _prochaineSeance;
    final prochainHoraire = prochaine == null
        ? null
        : lireHoraire(prochaine.seance.value.horaire);
    final jourActuel = _maintenant.weekday == DateTime.sunday
        ? 0
        : _maintenant.weekday - 1;
    final filiere = widget.filiere.split(' — ').first.trim();

    return SizedBox(
      height: 330,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CarteBienvenue(
              sousTitre:
                  '${joursSemaine[jourActuel]} · $filiere · '
                  '${widget.semestre} · ${widget.groupe}',
            ),
            const Spacer(),
            Material(
              color: colors.surface.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: prochaine == null
                    ? null
                    : () => widget.onSeanceTap(prochaine.seance.value),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: colors.outlineVariant.withValues(alpha: 0.65),
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: FsoPalette.textPrimaryLight.withValues(
                          alpha: 0.08,
                        ),
                        blurRadius: 22,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: prochaine == null || prochainHoraire == null
                      ? _buildProchainVide(context)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  prochaine.enCours
                                      ? Icons.play_circle_outline_rounded
                                      : Icons.schedule_rounded,
                                  color: colors.primary,
                                  size: 17,
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    prochaine.enCours
                                        ? 'COURS EN COURS'
                                        : 'PROCHAIN COURS · '
                                              '${joursSemaine[prochaine.seance.key]}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: colors.onSurfaceVariant,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                if (!prochaine.enCours)
                                  Text(
                                    'Dans ${_duree(prochaine.minutesAvant)}',
                                    style: TextStyle(
                                      color: colors.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Text(
                              prochaine.seance.value.matiere,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: colors.onSurface,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.35,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 16,
                              runSpacing: 6,
                              children: [
                                _detailIcon(
                                  context,
                                  Icons.access_time_rounded,
                                  '${_heure(prochainHoraire.debut)} – '
                                  '${_heure(prochainHoraire.fin)}',
                                ),
                                _detailIcon(
                                  context,
                                  Icons.location_on_outlined,
                                  prochaine.seance.value.salle,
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

  Widget _buildProchainVide(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(Icons.event_available_outlined, color: colors.primary, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Aucune séance à venir cette semaine',
            style: TextStyle(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailIcon(BuildContext context, IconData icon, String label) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: colors.onSurfaceVariant),
        const SizedBox(width: 5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 210),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildEtatVide(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(
            Icons.event_busy_outlined,
            size: 34,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          Text(
            'Aucune séance dans ce filtre',
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildListeJour(
    BuildContext context,
    List<MapEntry<int, Seance>> seances,
  ) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < seances.length; index++) ...[
            CarteSeanceAccueil(
              seance: seances[index].value,
              onTap: () => widget.onSeanceTap(seances[index].value),
            ),
            if (index < seances.length - 1)
              Divider(
                height: 1,
                indent: 76,
                color: colors.outlineVariant.withValues(alpha: 0.7),
              ),
          ],
        ],
      ),
    );
  }
}
