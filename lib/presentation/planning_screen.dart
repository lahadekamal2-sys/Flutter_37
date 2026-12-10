import 'dart:async';
import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy_material show Material;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart';
import '../domain/repositories.dart';
import 'accueil_screen.dart';
import 'detail_seance_screen.dart';
import 'grille_hebdo_widget.dart';
import 'app_theme.dart';
import 'notifications_screen.dart';
import 'parametres_screen.dart';
import 'profil_screen.dart';
import 'recherche_seances_delegate.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';
import 'providers/reglages_provider.dart';
import 'selection_screen.dart';
import 'widgets/alerte_salle.dart';

class PlanningScreen extends StatefulWidget {
  const PlanningScreen({super.key});

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen>
    with WidgetsBindingObserver {
  CalendarFormat _calendarFormat = CalendarFormat.week;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  bool? _modeGrille;
  bool? _reseauDisponible;
  bool _synchronisationEnCours = false;
  int _ongletSelectionne = 0;
  Timer? _actualisationTimer;
  late final Selection _selection;
  late final EtatReseauRepository _etatReseau;
  StreamSubscription<bool>? _abonnementReseau;

  @override
  void initState() {
    super.initState();
    _selection = context.read<ReglagesProvider>().selection!;
    _etatReseau = context.read<EtatReseauRepository>();
    WidgetsBinding.instance.addObserver(this);
    _abonnementReseau = _etatReseau.changements.listen(
      _onNetworkChanged,
      onError: (Object error, StackTrace stackTrace) {
        developer.log(
          'Impossible de suivre les changements de réseau.',
          name: 'PlanningScreen',
          error: error,
          stackTrace: stackTrace,
          level: 900,
        );
      },
    );
    if (context.read<PlanningProvider>().actualisationAutomatiqueDisponible) {
      _actualisationTimer = Timer.periodic(
        const Duration(seconds: 60),
        (_) => unawaited(_charger()),
      );
    }
    unawaited(_actualiserEtatReseau());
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
      for (final changement in detecterChangementsSalle(
        ancienPlanning,
        planning.seances,
      )) {
        await rappels.suivreModification(
          selection: _selection,
          ancienJour: changement.ancienJour,
          ancienne: changement.ancienne,
          nouveauJour: changement.nouveauJour,
          nouvelle: changement.nouvelle,
        );
      }
      try {
        await rappels.synchroniser(_selection, planning.seances);
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rappels non reprogrammés : $error')),
        );
      }
    } finally {
      _synchronisationEnCours = false;
    }
  }

  Future<void> _actualiserEtatReseau() async {
    try {
      final disponible = await _etatReseau.reseauDisponible;
      if (!mounted) return;
      setState(() => _reseauDisponible = disponible);
      if (disponible && context.read<PlanningProvider>().horsLigne) {
        await _charger();
      }
    } catch (error, stackTrace) {
      developer.log(
        'Impossible de vérifier la disponibilité du réseau.',
        name: 'PlanningScreen',
        error: error,
        stackTrace: stackTrace,
        level: 900,
      );
    }
  }

  void _onNetworkChanged(bool disponible) {
    if (!mounted) return;
    final etaitDeconnecte = _reseauDisponible == false;
    setState(() => _reseauDisponible = disponible);
    if (disponible &&
        (etaitDeconnecte || context.read<PlanningProvider>().horsLigne)) {
      unawaited(_charger());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_actualiserEtatReseau());
      if (context.read<PlanningProvider>().actualisationAutomatiqueDisponible) {
        unawaited(_charger());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _actualisationTimer?.cancel();
    unawaited(_abonnementReseau?.cancel());
    super.dispose();
  }

  void _afficherDetail(Seance seance) {
    final jour = context.read<PlanningProvider>().jourDe(seance);
    if (jour == null) return;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => DetailSeanceScreen(
          selection: _selection,
          jour: jour,
          seance: seance,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.02, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        transitionDuration: AppMotion.page,
      ),
    );
  }

  void _ouvrirParametres() {
    setState(() => _ongletSelectionne = 4);
  }

  void _changerSelection() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const SelectionScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: AppMotion.page,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final planning = context.watch<PlanningProvider>();
    final alertesNonLues = context
        .watch<RappelsProvider>()
        .nombreAlertesNonLues;
    final largeur = MediaQuery.sizeOf(context).width;
    final afficherGrille = _modeGrille ?? largeur > 900;
    final navigationEtendue = largeur > 1100;
    final navigationLaterale = largeur > 900;
    final afficherAppBar = _ongletSelectionne == 1;
    final cleContenu = ValueKey(
      '$_ongletSelectionne-${_ongletSelectionne == 1 ? afficherGrille : false}',
    );

    Widget contenu =
        planning.selection != _selection ||
            (planning.chargement && planning.totalSeances == 0)
        ? const Center(child: CircularProgressIndicator())
        : planning.erreur != null && planning.totalSeances == 0
        ? _buildErreurChargement(planning.erreur)
        : _buildContenuPlanning(planning, afficherGrille);

    if (_ongletSelectionne == 3) {
      contenu = SafeArea(top: true, bottom: false, child: contenu);
    }

    return Scaffold(
      appBar: afficherAppBar
          ? AppBar(
              title: Text(
                _ongletSelectionne == 0
                    ? 'Accueil'
                    : '${_selection.filiere.split(' — ').first} · '
                          '${_selection.semestre} · ${_selection.groupe}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'Rechercher une séance',
                  icon: const Icon(Icons.search),
                  onPressed: () => showSearch<Seance?>(
                    context: context,
                    delegate: RechercheSeancesDelegate(
                      planning: planning.seances,
                      onSelection: _afficherDetail,
                    ),
                  ),
                ),
                if (_ongletSelectionne == 1) ...[
                  IconButton(
                    key: const ValueKey('synchroniser-planning'),
                    tooltip: 'Synchroniser',
                    icon: const Icon(Icons.sync),
                    onPressed: planning.chargement ? null : _charger,
                  ),
                  IconButton(
                    tooltip: afficherGrille ? 'Vue calendrier' : 'Vue semaine',
                    icon: Icon(
                      afficherGrille ? Icons.calendar_view_day : Icons.grid_on,
                    ),
                    onPressed: () =>
                        setState(() => _modeGrille = !afficherGrille),
                  ),
                ],
                IconButton(
                  tooltip: 'Notifications',
                  icon: const Icon(Icons.notifications_none),
                  onPressed: () => setState(() => _ongletSelectionne = 2),
                ),
              ],
            )
          : null,
      body: Row(
        children: [
          if (navigationLaterale)
            NavigationRail(
              selectedIndex: _ongletSelectionne,
              onDestinationSelected: (index) =>
                  setState(() => _ongletSelectionne = index),
              extended: navigationEtendue,
              minWidth: 80,
              minExtendedWidth: 220,
              groupAlignment: -0.8,
              backgroundColor: Theme.of(context).colorScheme.surface,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 22),
                child: Column(
                  children: [
                    Icon(
                      Icons.school_rounded,
                      size: 28,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    if (navigationEtendue) ...[
                      const SizedBox(height: 8),
                      Text(
                        'CampusSync',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              destinations: [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: Text('Accueil'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month_rounded),
                  label: Text('Planning'),
                ),
                NavigationRailDestination(
                  icon: Badge(
                    isLabelVisible: alertesNonLues > 0,
                    label: Text('$alertesNonLues'),
                    child: const Icon(Icons.notifications_none_rounded),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: alertesNonLues > 0,
                    label: Text('$alertesNonLues'),
                    child: const Icon(Icons.notifications_rounded),
                  ),
                  label: Text('Alertes'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person),
                  label: Text('Profil'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: Text('Réglages'),
                ),
              ],
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: AppMotion.page,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.02, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(key: cleContenu, child: contenu),
            ),
          ),
        ],
      ),
      bottomNavigationBar: navigationLaterale
          ? null
          : NavigationBar(
              selectedIndex: _ongletSelectionne,
              onDestinationSelected: (index) =>
                  setState(() => _ongletSelectionne = index),
              destinations: [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Accueil',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month_rounded),
                  label: 'Planning',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: alertesNonLues > 0,
                    label: Text('$alertesNonLues'),
                    child: const Icon(Icons.notifications_none_rounded),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: alertesNonLues > 0,
                    label: Text('$alertesNonLues'),
                    child: const Icon(Icons.notifications_rounded),
                  ),
                  label: 'Alertes',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profil',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: 'Réglages',
                ),
              ],
            ),
    );
  }

  Widget _buildErreurChargement(Object? erreur) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 48, color: colors.error),
            const SizedBox(height: 12),
            const Text('Impossible de charger le planning.'),
            if (erreur != null) ...[
              const SizedBox(height: 8),
              Text(
                '$erreur',
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(onPressed: _charger, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }

  Widget _buildContenuPlanning(PlanningProvider planning, bool afficherGrille) {
    if (_ongletSelectionne == 1) {
      return Column(
        children: [
          _buildEtatSynchronisation(planning),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _charger,
              child: afficherGrille
                  ? GrilleHebdoWidget(
                      seancesParJour: planning.seances,
                      onSeanceTap: _afficherDetail,
                    )
                  : _buildCalendrier(planning),
            ),
          ),
        ],
      );
    }

    if (_ongletSelectionne == 2) return const NotificationsScreen();
    if (_ongletSelectionne == 3) {
      return ProfilScreen(
        selection: _selection,
        onOpenSettings: _ouvrirParametres,
        onChangeSelection: _changerSelection,
      );
    }
    if (_ongletSelectionne == 4) return const ParametresScreen();
    return AccueilScreen(
      filiere: _selection.filiere,
      semestre: _selection.semestre,
      groupe: _selection.groupe,
      seancesParJour: planning.seances,
      onSeanceTap: _afficherDetail,
    );
  }

  Widget _buildEtatSynchronisation(PlanningProvider planning) {
    final couleurs = Theme.of(context).colorScheme;
    final date = planning.derniereSynchronisation;
    final horsLigne = planning.horsLigne || _reseauDisponible == false;
    final heure = date == null
        ? null
        : DateFormat('dd/MM à HH:mm', 'fr_FR').format(date.toLocal());
    final message = horsLigne
        ? heure == null
              ? 'Hors ligne · aucune donnée synchronisée disponible'
              : 'Hors ligne · données du $heure'
        : _reseauDisponible == true
        ? heure == null
              ? 'En ligne · aucune synchronisation enregistrée'
              : 'En ligne · synchronisé à $heure'
        : heure == null
        ? 'État du réseau inconnu · aucune synchronisation enregistrée'
        : 'État du réseau inconnu · données du $heure';
    return Material(
      color: horsLigne
          ? couleurs.errorContainer
          : couleurs.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(
              horsLigne ? Icons.cloud_off : Icons.cloud_done_outlined,
              size: 18,
              color: horsLigne
                  ? couleurs.onErrorContainer
                  : couleurs.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendrier(PlanningProvider planning) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        ColoredBox(
          color: colors.surface,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            // ignore: deprecated_member_use
            child: MaterialUiCompatibilityBridge(
              // table_calendar still uses InkWell from package:flutter/material.dart.
              child: legacy_material.Material(
                color: Colors.transparent,
                child: TableCalendar<Seance>(
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2100, 12, 31),
                  focusedDay: _focusedDay,
                  startingDayOfWeek: StartingDayOfWeek.monday,
                  calendarFormat: _calendarFormat,
                  availableCalendarFormats: const {
                    CalendarFormat.month: 'Mois',
                    CalendarFormat.twoWeeks: '2 sem.',
                    CalendarFormat.week: 'Semaine',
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
                    setState(() => _calendarFormat = format);
                  },
                  onPageChanged: (focusedDay) {
                    _focusedDay = focusedDay;
                  },
                  locale: 'fr_FR',
                  headerStyle: HeaderStyle(
                    titleCentered: true,
                    formatButtonVisible: true,
                    formatButtonShowsNext: false,
                    formatButtonDecoration: BoxDecoration(
                      border: Border.all(color: colors.outline),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    formatButtonTextStyle: TextStyle(
                      color: colors.onSurface,
                      fontSize: 12,
                    ),
                    titleTextStyle: TextStyle(
                      color: colors.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    leftChevronIcon: const Icon(Icons.chevron_left),
                    rightChevronIcon: const Icon(Icons.chevron_right),
                  ),
                  calendarStyle: CalendarStyle(
                    defaultTextStyle: TextStyle(color: colors.onSurface),
                    weekendTextStyle: TextStyle(color: colors.onSurfaceVariant),
                    outsideTextStyle: TextStyle(
                      color: colors.onSurface.withValues(alpha: 0.38),
                    ),
                    todayDecoration: BoxDecoration(
                      color: colors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    selectedDecoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                    selectedTextStyle: TextStyle(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                    markerDecoration: BoxDecoration(
                      color: colors.tertiary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Expanded(child: _buildSeancesDuJour(planning)),
      ],
    );
  }

  Widget _buildSeancesDuJour(PlanningProvider planning) {
    final colors = Theme.of(context).colorScheme;
    final seances = planning.seancesPourDate(_selectedDay);
    if (seances.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 320,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 64,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aucune séance ce jour',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: seances.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final seance = seances[index];
        final modifiee = salleModifiee(seance);

        return Card(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: modifiee ? colors.error : colors.outlineVariant,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _afficherDetail(seance),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        seance.type,
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        seance.horaire,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                      const Spacer(),
                      Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    seance.matiere,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${seance.enseignant} · ${seance.salle}',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  if (modifiee) ...[
                    const SizedBox(height: 8),
                    AlerteSalle(seance: seance),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
