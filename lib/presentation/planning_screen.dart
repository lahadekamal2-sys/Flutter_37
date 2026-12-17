import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
// table_calendar (et ses InkWells) appartient à package:flutter/material : il
// faut donc le Material de cette même bibliothèque au-dessus de lui.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legatoire show Material;
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:table_calendar/table_calendar.dart';

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/regles/regles_export.dart';
import '../domain/regles/regles_planning.dart';
import '../domain/regles/regles_recherche.dart';
import 'accueil_screen.dart' show TuileSeance;
import 'animations.dart';
import 'app_theme.dart';
import 'widgets/feuille_seance.dart';
import 'format_date.dart';
import 'grille_hebdo_widget.dart';
import 'langues.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';
import 'providers/reglages_provider.dart';

enum _VuePlanning { jour, grille, calendrier }

/// Écran Planning — fiche §4 écran 3 : AppBar épurée (titre, loupe,
/// export), recherche instantanée normalisée, modes Jour · Grille ·
/// Calendrier avec marqueurs colorés par type.
class PlanningScreen extends StatefulWidget {
  const PlanningScreen({super.key});

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen>
    with WidgetsBindingObserver {
  _VuePlanning _vue = _VuePlanning.calendrier;
  CalendarFormat _formatCalendrier = CalendarFormat.week;
  /// Jour choisi par l'utilisateur dans l'onglet Jour (sinon jour par défaut).
  int? _jourManuel;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  bool _rechercheOuverte = false;
  String _requete = '';
  bool _synchronisationEnCours = false;
  late final Selection _selection;

  @override
  void initState() {
    super.initState();
    _selection = context.read<ReglagesProvider>().selection!;
    WidgetsBinding.instance.addObserver(this);
    // Un provider ne peut pas prévenir ses écouteurs pendant la construction.
    WidgetsBinding.instance.addPostFrameCallback((_) => _charger());
  }

  Future<void> _charger() async {
    if (!mounted || _synchronisationEnCours) return;
    _synchronisationEnCours = true;
    final planning = context.read<PlanningProvider>();
    final rappels = context.read<RappelsProvider>();
    final ancienPlanning = copierPlanning(planning.seances);
    try {
      await planning.charger(_selection);
      if (planning.erreur != null || planning.selection != _selection) return;
      try {
        await rappels.enregistrerModifications(
          selection: _selection,
          ancien: ancienPlanning,
          nouveau: planning.seances,
        );
        await rappels.synchroniser(_selection, planning.seances);
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${t(context, 'Rappels non reprogrammés')} : $error'),
          ),
        );
      }
    } finally {
      _synchronisationEnCours = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Relit les données locales et reprogramme les rappels au retour.
      unawaited(_charger());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _afficherDetail(Seance seance) {
    final jour = context.read<PlanningProvider>().jourDe(seance);
    if (jour == null) return;
    ouvrirFeuilleSeance(
      context,
      selection: _selection,
      jour: jour,
      seance: seance,
    );
  }


  @override
  Widget build(BuildContext context) {
    final planning = context.watch<PlanningProvider>();
    final reglages = context.watch<ReglagesProvider>();

    Widget contenu;
    if (planning.selection != _selection ||
        (planning.chargement && planning.totalSeances == 0)) {
      contenu = const SqueletteChargement();
    } else if (planning.erreur != null && planning.totalSeances == 0) {
      contenu = _etatErreur(planning.erreur);
    } else if (_rechercheOuverte && _requete.trim().isNotEmpty) {
      contenu = _resultatsRecherche(planning);
    } else {
      contenu = switch (_vue) {
        _VuePlanning.jour => _vueJour(planning),
        _VuePlanning.grille => _vueGrille(planning),
        _VuePlanning.calendrier => _vueCalendrier(planning, reglages),
      };
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(t(context, 'Emploi du temps')),
        actions: [
          IconButton(
            tooltip: t(context, 'Rechercher une séance'),
            icon: Icon(_rechercheOuverte ? Icons.search_off : Icons.search),
            onPressed: () {
              setState(() {
                _rechercheOuverte = !_rechercheOuverte;
                if (!_rechercheOuverte) _requete = '';
              });
            },
          ),
          IconButton(
            tooltip: t(context, 'Exporter'),
            icon: const Icon(Icons.ios_share),
            onPressed: () => _ouvrirExport(planning),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_rechercheOuverte)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: TextField(
                autofocus: true,
                onChanged: (valeur) => setState(() => _requete = valeur),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _requete.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => setState(() => _requete = ''),
                        ),
                  hintText: t(context, 'Matière, enseignant ou salle...'),
                ),
              ),
            )
          else
            _selecteurVue(context),
          Expanded(child: contenu),
        ],
      ),
    );
  }

  /// Sélecteur compact [Jour · Grille · Calendrier] sur bande de segments.
  Widget _selecteurVue(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final fondSegment = sombre
        ? FsoPalette.darkSegmentBg
        : FsoPalette.lightSegmentBg;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Container(
        height: 40,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: fondSegment,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            for (final vue in _VuePlanning.values)
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _vue = vue),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _vue == vue
                          ? couleurs.surface
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      switch (vue) {
                        _VuePlanning.jour => t(context, 'Jour'),
                        _VuePlanning.grille => t(context, 'Grille'),
                        _VuePlanning.calendrier => t(context, 'Calendrier'),
                      },
                      style: TextStyle(
                        fontFamily: FsoTypographie.famille,
                        fontSize: 12.5,
                        fontWeight: _vue == vue
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: _vue == vue
                            ? couleurs.onSurface
                            : couleurs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _etatErreur(Object? erreur) {
    final couleurs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 44, color: couleurs.error),
            const SizedBox(height: 12),
            const Text('Impossible de charger le planning.'),
            if (erreur != null) ...[
              const SizedBox(height: 8),
              Text(
                '$erreur',
                textAlign: TextAlign.center,
                style: TextStyle(color: couleurs.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _charger,
              child: Text(t(context, 'Réessayer')),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Mode Jour ────────────────────────────────────────────────────────

  /// Puces des jours Lundi → Samedi, sans compteurs (fiche §4).
  Widget _vueJour(PlanningProvider planning) {
    final couleurs = Theme.of(context).colorScheme;
    final jourChoisi =
        _jourManuel ?? jourParDefaut(planning.seances, DateTime.now());
    final seances = [
      for (final seance in planning.seances[jourChoisi] ?? const <Seance>[])
        seance,
    ]..sort((a, b) => comparerHoraires(a.horaire, b.horaire));

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        SizedBox(
          height: 38,
          child: Row(
            children: [
              for (var jour = 0; jour < joursSemaine.length; jour++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _jourManuel = jour),
                      child: AnimatedContainer(
                        duration: FsoMouvement.courte,
                        curve: FsoMouvement.courbe,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: jour == jourChoisi
                              ? couleurs.primary
                              : Theme.of(context).brightness == Brightness.dark
                              ? FsoPalette.darkSegmentBg
                              : FsoPalette.lightSegmentBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          joursSemaine[jour].substring(0, 3),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: jour == jourChoisi
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: jour == jourChoisi
                                ? Colors.white
                                : couleurs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (seances.isEmpty) ...[
          const SizedBox(height: 46),
          Column(
            children: [
              Icon(
                Icons.event_busy_outlined,
                size: 40,
                color: couleurs.onSurfaceVariant,
              ),
              const SizedBox(height: 10),
              Text(
                t(context, 'Aucune séance prévue.'),
                style: TextStyle(color: couleurs.onSurfaceVariant),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => setState(() => _vue = _VuePlanning.grille),
                icon: const Icon(Icons.grid_on, size: 17),
                label: Text(t(context, 'Grille')),
              ),
            ],
          ),
        ] else
          Container(
            decoration: BoxDecoration(
              color: couleurs.surface,
              border: Border.all(color: couleurs.outlineVariant),
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var index = 0; index < seances.length; index++) ...[
                  ApparitionCascade(
                    key: ValueKey(
                      'jour-$jourChoisi-${seances[index].id ?? seances[index].matiere}-${seances[index].horaire}',
                    ),
                    index: index,
                    child: TuileSeance(
                      seance: seances[index],
                      maintenant: DateTime.now(),
                      estAujourdhui:
                          indiceJourPlanning(DateTime.now()) == jourChoisi,
                      duree: (minutes) => _duree(minutes),
                      heure: (minutes) => _heure(minutes),
                      onOuvrir: () => _afficherDetail(seances[index]),
                    ),
                  ),
                  if (index < seances.length - 1)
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

  // ─── Mode Grille ──────────────────────────────────────────────────────

  Widget _vueGrille(PlanningProvider planning) {
    return RefreshIndicator(
      onRefresh: _charger,
      child: GrilleHebdoWidget(
        seancesParJour: planning.seances,
        onSeanceTap: _afficherDetail,
      ),
    );
  }

  // ─── Mode Calendrier ──────────────────────────────────────────────────

  Widget _vueCalendrier(PlanningProvider planning, ReglagesProvider reglages) {
    final couleurs = Theme.of(context).colorScheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final anneeCourante = DateTime.now().year;
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            padding: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              color: couleurs.surface,
              border: Border.all(color: couleurs.outlineVariant),
              borderRadius: BorderRadius.circular(18),
            ),
            clipBehavior: Clip.antiAlias,
            child: legatoire.Material(
              color: Colors.transparent,
              child: TableCalendar<Seance>(
                rowHeight: 54,
                daysOfWeekHeight: 28,
                daysOfWeekStyle: DaysOfWeekStyle(
                  weekdayStyle: TextStyle(
                    color: couleurs.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  weekendStyle: TextStyle(
                    color: couleurs.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                firstDay: DateTime.utc(anneeCourante - 5, 1, 1),
                lastDay: DateTime.utc(anneeCourante + 5, 12, 31),
                focusedDay: _focusedDay,
                startingDayOfWeek: StartingDayOfWeek.monday,
                calendarFormat: _formatCalendrier,
                availableCalendarFormats: {
                  CalendarFormat.month: t(context, 'Mois'),
                  CalendarFormat.twoWeeks: '2 ${t(context, 'Semaine')}s',
                  CalendarFormat.week: t(context, 'Semaine'),
                },
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                eventLoader: planning.seancesPourDate,
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay;
                  });
                },
                onFormatChanged: (format) {
                  setState(() => _formatCalendrier = format);
                },
                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                },
                locale: switch (reglages.langue) {
                  Langue.francais => 'fr_FR',
                  Langue.anglais => 'en_US',
                  Langue.arabe => 'ar',
                },
                headerStyle: HeaderStyle(
                  titleCentered: true,
                  formatButtonVisible: true,
                  formatButtonShowsNext: false,
                  formatButtonDecoration: BoxDecoration(
                    border: Border.all(color: couleurs.outlineVariant),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  formatButtonTextStyle: TextStyle(
                    color: couleurs.onSurface,
                    fontSize: 12,
                  ),
                  titleTextStyle: TextStyle(
                    color: couleurs.onSurface,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                calendarStyle: CalendarStyle(
                  defaultTextStyle: TextStyle(color: couleurs.onSurface),
                  weekendTextStyle: TextStyle(color: couleurs.onSurfaceVariant),
                  outsideTextStyle: TextStyle(
                    color: couleurs.onSurface.withValues(alpha: 0.38),
                  ),
                  todayDecoration: BoxDecoration(
                    color: couleurs.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  todayTextStyle: TextStyle(color: couleurs.onSurface),
                  selectedDecoration: BoxDecoration(
                    color: couleurs.primary,
                    shape: BoxShape.circle,
                  ),
                  selectedTextStyle: TextStyle(
                    color: couleurs.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                // Marqueurs colorés par type, 3 points max, rouge si
                // modifiée/annulée (fiche §4 — mode Calendrier).
                calendarBuilders: CalendarBuilders(
                  markerBuilder: (context, date, seances) {
                    if (seances.isEmpty || isSameDay(_selectedDay, date)) {
                      return const SizedBox.shrink();
                    }
                    final couleursMarqueurs = [
                      for (final seance in seances.take(3))
                        seance.annulee || salleModifiee(seance)
                            ? FsoPalette.redAccent
                            : FsoPalette.couleurType(
                                seance.type,
                                sombre: sombre,
                              ),
                    ];
                    return Positioned(
                      bottom: 5,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final couleur in couleursMarqueurs)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 1,
                              ),
                              child: Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: couleur,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Text(
              '${t(context, 'Séances')} · ${libelleDate(context, _selectedDay)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          _seancesDuJourSelectionne(planning),
        ],
      ),
    );
  }

  Widget _seancesDuJourSelectionne(PlanningProvider planning) {
    final couleurs = Theme.of(context).colorScheme;
    final seances = planning.seancesPourDate(_selectedDay)
      ..sort((a, b) => comparerHoraires(a.horaire, b.horaire));
    if (seances.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.event_available_outlined,
                size: 36,
                color: couleurs.onSurfaceVariant,
              ),
              const SizedBox(height: 10),
              Text(
                t(context, 'Aucune séance ce jour'),
                style: TextStyle(
                  color: couleurs.onSurfaceVariant,
                  fontSize: 14.5,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: couleurs.surface,
          border: Border.all(color: couleurs.outlineVariant),
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var index = 0; index < seances.length; index++) ...[
              ApparitionCascade(
                key: ValueKey(
                  'date-${_selectedDay.year}-${_selectedDay.month}-${_selectedDay.day}-${seances[index].id ?? seances[index].matiere}-${seances[index].horaire}',
                ),
                index: index,
                child: TuileSeance(
                  seance: seances[index],
                  maintenant: DateTime.now(),
                  estAujourdhui: isSameDay(_selectedDay, DateTime.now()),
                  duree: (minutes) => _duree(minutes),
                  heure: (minutes) => _heure(minutes),
                  onOuvrir: () => _afficherDetail(seances[index]),
                ),
              ),
              if (index < seances.length - 1)
                Divider(
                  height: 1,
                  indent: 70,
                  color: couleurs.outlineVariant.withValues(alpha: 0.6),
                ),
            ],
          ],
        ),
      ),
    );
  }

  // ─── Recherche & export ───────────────────────────────────────────────

  Widget _resultatsRecherche(PlanningProvider planning) {
    final resultats = rechercherSeances(planning.seances, _requete);
    final couleurs = Theme.of(context).colorScheme;
    if (resultats.isEmpty) {
      return Center(
        child: Text(
          'Aucune séance correspondante.',
          style: TextStyle(color: couleurs.onSurfaceVariant),
        ),
      );
    }
    final jours = planning.seances;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: resultats.length,
      separatorBuilder: (_, _) =>
          Divider(height: 1, color: couleurs.outlineVariant),
      itemBuilder: (context, index) {
        final seance = resultats[index];
        final jour = jours.entries
            .firstWhere(
              (entree) => entree.value.any((item) => identical(item, seance)),
            )
            .key;
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: Icon(
            Icons.menu_book_outlined,
            color: FsoPalette.couleurType(
              seance.type,
              sombre: Theme.of(context).brightness == Brightness.dark,
            ),
          ),
          title: Text(
            seance.matiere,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          subtitle: Text(
            '${joursSemaine[jour]} · '
            '${formaterHoraire(seance.horaire)} · ${seance.salle}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: couleurs.onSurfaceVariant,
              fontFeatures: FsoTypographie.chiffresTabulaires,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (seance.estimee)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Tooltip(
                    message: t(context, 'Brouillon estimé'),
                    child: const Icon(
                      Icons.schedule_rounded,
                      size: 15,
                      color: FsoPalette.amberAccent,
                    ),
                  ),
                ),
              Text(
                seance.type,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: couleurs.onSurfaceVariant,
                ),
              ),
            ],
          ),
          onTap: () => _afficherDetail(seance),
        );
      },
    );
  }

  /// Tiroir d'export : aperçu du calendrier .ics (RFC 5545) et résumé texte,
  /// copie en 1 tap (fiche §4 — écran 3).
  void _ouvrirExport(PlanningProvider planning) {
    final maintenant = DateTime.now();
    final ics = genererIcsSemaine(
      planning: planning.seances,
      maintenant: maintenant,
      nomCalendrier:
          '${_selection.filiere.split(' — ').first} · ${_selection.semestre} · ${_selection.groupe}',
    );
    final resume = resumerSemaine(planning.seances);
    final titreGrille =
        '${_selection.filiere.split(' — ').first} · ${_selection.semestre} · '
        '${_selection.groupe}';
    final grille = grillePartage(
      planning: planning.seances,
      titre: titreGrille,
    );
    var ongletIcs = true;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, modifier) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t(context, 'Exporter la semaine'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? FsoPalette.darkSegmentBg
                        : FsoPalette.lightSegmentBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      for (final icsChoisi in [true, false])
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => modifier(() => ongletIcs = icsChoisi),
                            child: Container(
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: ongletIcs == icsChoisi
                                    ? Theme.of(context).colorScheme.surface
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                icsChoisi
                                    ? t(context, 'Calendrier (.ics)')
                                    : t(context, 'Résumé de la semaine'),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: ongletIcs == icsChoisi
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerLowest,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        ongletIcs ? ics : resume,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.5,
                          fontFamily: 'monospace',
                          fontFeatures: FsoTypographie.chiffresTabulaires,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => SharePlus.instance.share(
                    ShareParams(text: grille, subject: titreGrille),
                  ),
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: Text(t(context, 'Partager la grille')),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: ongletIcs ? ics : resume),
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(t(context, 'Résumé copié'))),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(
                    ongletIcs
                        ? t(context, 'Copier')
                        : t(context, 'Copier le résumé'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _heure(int minutes) => formaterHeure(
    '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}',
  );

  String _duree(int minutes) => libelleDuree(context, minutes);
}
