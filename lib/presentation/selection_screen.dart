import 'package:flutter/material.dart';

import '../data/donnees_exemple_planning.dart';
import 'integration_contracts.dart';
import 'planning_screen.dart';

class SelectionScreen extends StatefulWidget {
  const SelectionScreen({
    super.key,
    required this.themeMode,
    required this.notificationsEnabled,
    this.planningRepository,
    this.catalogueRepository,
    this.preferencesRepository,
    this.adminAuthorizer,
    this.onAjouter,
    this.onModifier,
    this.onSupprimer,
    this.onRappelChanged,
  });

  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<bool> notificationsEnabled;
  final PlanningRepository? planningRepository;
  final CatalogueRepository? catalogueRepository;
  final PreferencesRepository? preferencesRepository;
  final AdminAuthorizer? adminAuthorizer;
  final AjouterSeanceCallback? onAjouter;
  final ModifierSeanceCallback? onModifier;
  final SupprimerSeanceCallback? onSupprimer;
  final RappelChangedCallback? onRappelChanged;

  @override
  State<SelectionScreen> createState() => _SelectionScreenState();
}

class _SelectionScreenState extends State<SelectionScreen> {
  late final PreferencesRepository _preferencesRepository;
  late final CatalogueRepository _catalogueRepository;
  PlanningCatalogue _catalogue = DonneesExemplePlanning.filieresEtGroupes;
  String _filiere = DonneesExemplePlanning.filiere;
  String _semestre = DonneesExemplePlanning.semestre;
  String _groupe = 'G1';
  bool _catalogueCharge = false;
  bool _selectionModifiee = false;
  Object? _erreurCatalogue;

  @override
  void initState() {
    super.initState();
    _preferencesRepository =
        widget.preferencesRepository ?? InMemoryPreferencesRepository();
    _catalogueRepository =
        widget.catalogueRepository ?? const LocalPlanningRepository();
    _catalogueCharge = _catalogueRepository is LocalPlanningRepository;
    _initialiserCatalogue();
  }

  Future<void> _initialiserCatalogue() async {
    try {
      final catalogue = await _catalogueRepository.chargerCatalogue();
      if (catalogue.isEmpty ||
          catalogue.values.any(
            (semestres) =>
                semestres.isEmpty ||
                semestres.values.any((groupes) => groupes.isEmpty),
          )) {
        throw StateError('Le catalogue ne contient aucun groupe disponible.');
      }

      Map<String, String?> preferences = {};
      try {
        preferences = await _preferencesRepository.chargerPreferences();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Impossible de charger les préférences : $error'),
            ),
          );
        }
      }

      final filiereEnregistree = preferences['filiere'];
      final filiere = filiereEnregistree != null &&
              catalogue.containsKey(filiereEnregistree)
          ? filiereEnregistree
          : catalogue.keys.first;
      final semestres = catalogue[filiere]!;
      final semestreEnregistre = preferences['semestre'];
      final semestre =
          semestreEnregistre != null &&
              semestres.containsKey(semestreEnregistre)
          ? semestreEnregistre
          : semestres.keys.first;
      final groupes = semestres[semestre]!;
      final groupeEnregistre = preferences['groupe'];
      final themeMode = switch (preferences['theme']) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => null,
      };
      if (themeMode != null) widget.themeMode.value = themeMode;

      if (!mounted) return;
      setState(() {
        _catalogue = catalogue;
        if (!_selectionModifiee) {
          _filiere = filiere;
          _semestre = semestre;
          _groupe =
              groupeEnregistre != null && groupes.contains(groupeEnregistre)
              ? groupeEnregistre
              : groupes.first;
        }
        _catalogueCharge = true;
        _erreurCatalogue = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _catalogueCharge = true;
        _erreurCatalogue = error;
      });
    }
  }

  Future<void> _continuer() async {
    try {
      await _preferencesRepository.sauvegarderSelection(
        filiere: _filiere,
        semestre: _semestre,
        groupe: _groupe,
      );
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PlanningScreen(
            filiere: _filiere,
            semestre: _semestre,
            groupe: _groupe,
            themeMode: widget.themeMode,
            notificationsEnabled: widget.notificationsEnabled,
            repository: widget.planningRepository,
            catalogueRepository: _catalogueRepository,
            adminAuthorizer: widget.adminAuthorizer,
            preferencesRepository: _preferencesRepository,
            onAjouter: widget.onAjouter,
            onModifier: widget.onModifier,
            onSupprimer: widget.onSupprimer,
            onRappelChanged: widget.onRappelChanged,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible d’enregistrer la sélection : $error'),
        ),
      );
    }
  }

  List<String> get _filieres => _catalogue.keys.toList();

  List<String> get _semestres => _catalogue[_filiere]!.keys.toList();

  List<String> get _groupes => _catalogue[_filiere]![_semestre]!;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (!_catalogueCharge) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_erreurCatalogue != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Impossible de charger les filières et groupes.'),
                  const SizedBox(height: 8),
                  Text(
                    '$_erreurCatalogue',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      setState(() {
                        _catalogueCharge = false;
                        _erreurCatalogue = null;
                      });
                      _initialiserCatalogue();
                    },
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          children: [
            Icon(Icons.school_rounded, size: 72, color: colors.primary),
            const SizedBox(height: 16),
            Text(
              'Emploi du Temps',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Faculté des Sciences d\'Oujda',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Text(
              'Choisissez votre filière, votre semestre et votre groupe.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 32),
            DropdownButtonFormField<String>(
              initialValue: _filiere,
              dropdownColor: colors.surface,
              style: TextStyle(color: colors.onSurface, fontSize: 16),
              decoration: InputDecoration(
                labelText: 'Filière',
                labelStyle: TextStyle(color: colors.onSurfaceVariant),
                filled: true,
                fillColor: colors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: _filieres
                  .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  _selectionModifiee = true;
                  setState(() {
                    _filiere = value;
                    _semestre = _semestres.first;
                    _groupe = _groupes.first;
                  });
                }
              },
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _semestre,
              dropdownColor: colors.surface,
              style: TextStyle(color: colors.onSurface, fontSize: 16),
              decoration: InputDecoration(
                labelText: 'Semestre',
                labelStyle: TextStyle(color: colors.onSurfaceVariant),
                filled: true,
                fillColor: colors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: _semestres
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  _selectionModifiee = true;
                  setState(() {
                    _semestre = value;
                    _groupe = _groupes.first;
                  });
                }
              },
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _groupe,
              dropdownColor: colors.surface,
              style: TextStyle(color: colors.onSurface, fontSize: 16),
              decoration: InputDecoration(
                labelText: 'Groupe',
                labelStyle: TextStyle(color: colors.onSurfaceVariant),
                filled: true,
                fillColor: colors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: _groupes
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  _selectionModifiee = true;
                  setState(() => _groupe = value);
                }
              },
            ),
            const SizedBox(height: 36),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _continuer,
                child: const Text(
                  'CONTINUER',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    fontSize: 15,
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
