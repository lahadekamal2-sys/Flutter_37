import 'package:material_ui/material_ui.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:table_calendar/table_calendar.dart';

import '../data/donnees_exemple_planning.dart';
import '../models/seance.dart';
import 'accueil_screen.dart';
import 'detail_seance_screen.dart';
import 'grille_hebdo_widget.dart';
import 'notifications_screen.dart';
import 'parametres_screen.dart';
import 'profil_screen.dart';
import 'selection_screen.dart';

class PlanningScreen extends StatefulWidget {
  const PlanningScreen({
    super.key,
    required this.filiere,
    required this.semestre,
    required this.groupe,
    required this.themeMode,
    required this.notificationsEnabled,
  });

  final String filiere;
  final String semestre;
  final String groupe;
  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<bool> notificationsEnabled;

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  late final Map<int, List<Seance>> _seancesParJour;
  CalendarFormat _calendarFormat = CalendarFormat.week;
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  bool? _modeGrille;
  int _ongletSelectionne = 0;

  @override
  void initState() {
    super.initState();
    final seancesSource = DonneesExemplePlanning.seancesPour(
      filiere: widget.filiere,
      semestre: widget.semestre,
      groupe: widget.groupe,
    );
    _seancesParJour = {
      for (final entry in seancesSource.entries)
        entry.key: List<Seance>.of(entry.value),
    };
  }

  List<Seance> _seancesPourDate(DateTime date) {
    final jourIndex = date.weekday - DateTime.monday;
    if (jourIndex < 0 || jourIndex > 4) return const [];
    return _seancesParJour[jourIndex] ?? const [];
  }

  void _afficherDetail(Seance seance) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailSeanceScreen(
          seance: seance,
          filiere: widget.filiere,
          semestre: widget.semestre,
          groupe: widget.groupe,
        ),
      ),
    );
  }

  void _ouvrirParametres() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ParametresScreen(
          themeMode: widget.themeMode,
          notificationsEnabled: widget.notificationsEnabled,
          seancesParJour: _seancesParJour,
          onSeancesUpdated: () {
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }

  void _changerSelection() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SelectionScreen(
          themeMode: widget.themeMode,
          notificationsEnabled: widget.notificationsEnabled,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final afficherGrille =
        _modeGrille ?? MediaQuery.sizeOf(context).width > 900;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _ongletSelectionne == 0
              ? 'Accueil'
              : _ongletSelectionne == 1
              ? '${widget.filiere.split(' — ').first} · ${widget.semestre} · ${widget.groupe}'
              : 'Profil',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (_ongletSelectionne < 2) ...[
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
                    builder: (_) => NotificationsScreen(
                      enabled: widget.notificationsEnabled.value,
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
      body: _ongletSelectionne == 1
          ? afficherGrille
                ? GrilleHebdoWidget(
                    seancesParJour: _seancesParJour,
                    onSeanceTap: _afficherDetail,
                  )
                : _buildCalendrier()
          : _ongletSelectionne == 2
          ? ProfilScreen(
              filiere: widget.filiere,
              semestre: widget.semestre,
              groupe: widget.groupe,
              onOpenSettings: _ouvrirParametres,
              onChangeSelection: _changerSelection,
            )
          : AccueilScreen(
              filiere: widget.filiere,
              semestre: widget.semestre,
              groupe: widget.groupe,
              seancesParJour: _seancesParJour,
              onSeanceTap: _afficherDetail,
            ),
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

  Widget _buildCalendrier() {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          color: colors.surface,
          padding: const EdgeInsets.only(bottom: 8),
          // ignore: deprecated_member_use
          child: MaterialUiCompatibilityBridge(
            child: legacy.Material(
              color: legacy.Colors.transparent,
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
                eventLoader: _seancesPourDate,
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
        Expanded(child: _buildSeancesDuJour()),
      ],
    );
  }

  Widget _buildSeancesDuJour() {
    final colors = Theme.of(context).colorScheme;
    final seances = _seancesPourDate(_selectedDay);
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
            SizedBox(height: 16),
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
        final salleModifiee = seance.ancienneSalle?.isNotEmpty ?? false;

        return Card(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: salleModifiee ? colors.error : colors.outlineVariant,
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
                      if (salleModifiee)
                        const Text(
                          'SALLE MODIFIÉE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
