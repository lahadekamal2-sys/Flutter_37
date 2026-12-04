import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart';
import 'accueil_screen.dart';
import 'detail_seance_screen.dart';
import 'grille_hebdo_widget.dart';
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

class _PlanningScreenState extends State<PlanningScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.week;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  bool? _modeGrille;
  int _ongletSelectionne = 0;
  late final Selection _selection;

  @override
  void initState() {
    super.initState();
    _selection = context.read<ReglagesProvider>().selection!;
    // Un provider ne peut pas prévenir ses écouteurs pendant la construction.
    WidgetsBinding.instance.addPostFrameCallback((_) => _charger());
  }

  Future<void> _charger() async {
    if (!mounted) return;
    final planning = context.read<PlanningProvider>();
    final rappels = context.read<RappelsProvider>();
    await planning.charger(_selection);
    if (planning.erreur != null || planning.selection != _selection) return;
    try {
      await rappels.synchroniser(_selection, planning.seances);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Rappels non reprogrammés : $error')),
      );
    }
  }

  void _afficherDetail(Seance seance) {
    final jour = context.read<PlanningProvider>().jourDe(seance);
    if (jour == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailSeanceScreen(
          selection: _selection,
          jour: jour,
          seance: seance,
        ),
      ),
    );
  }

  void _ouvrirParametres() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ParametresScreen()));
  }

  void _changerSelection() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const SelectionScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final planning = context.watch<PlanningProvider>();
    final afficherGrille =
        _modeGrille ?? MediaQuery.sizeOf(context).width > 900;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _ongletSelectionne == 0
              ? 'Accueil'
              : _ongletSelectionne == 1
              ? '${_selection.filiere.split(' — ').first} · '
                    '${_selection.semestre} · ${_selection.groupe}'
              : 'Profil',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (_ongletSelectionne < 2) ...[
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
            if (_ongletSelectionne == 1)
              IconButton(
                tooltip: afficherGrille ? 'Vue calendrier' : 'Vue semaine',
                icon: Icon(
                  afficherGrille ? Icons.calendar_view_day : Icons.grid_on,
                ),
                onPressed: () => setState(() => _modeGrille = !afficherGrille),
              ),
            IconButton(
              tooltip: 'Notifications',
              icon: const Icon(Icons.notifications_none),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                );
              },
            ),
          ],
        ],
      ),
      body: planning.selection != _selection || planning.chargement
          ? const Center(child: CircularProgressIndicator())
          : planning.erreur != null
          ? _buildErreurChargement(planning.erreur)
          : _buildContenuPlanning(planning, afficherGrille),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _ongletSelectionne,
        onDestinationSelected: (index) =>
            setState(() => _ongletSelectionne = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Planning',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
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
      return afficherGrille
          ? GrilleHebdoWidget(
              seancesParJour: planning.seances,
              onSeanceTap: _afficherDetail,
            )
          : _buildCalendrier(planning);
    }
    if (_ongletSelectionne == 2) {
      return ProfilScreen(
        selection: _selection,
        onOpenSettings: _ouvrirParametres,
        onChangeSelection: _changerSelection,
      );
    }
    return AccueilScreen(
      filiere: _selection.filiere,
      semestre: _selection.semestre,
      groupe: _selection.groupe,
      seancesParJour: planning.seances,
      onSeanceTap: _afficherDetail,
    );
  }

  Widget _buildCalendrier(PlanningProvider planning) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          color: colors.surface,
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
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
        Expanded(child: _buildSeancesDuJour(planning)),
      ],
    );
  }

  Widget _buildSeancesDuJour(PlanningProvider planning) {
    final colors = Theme.of(context).colorScheme;
    final seances = planning.seancesPourDate(_selectedDay);
    if (seances.isEmpty) {
      return Center(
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
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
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
