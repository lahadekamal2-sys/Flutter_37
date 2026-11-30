import 'package:material_ui/material_ui.dart';

import '../data/donnees_exemple_planning.dart';
import 'planning_screen.dart';

class SelectionScreen extends StatefulWidget {
  const SelectionScreen({
    super.key,
    required this.themeMode,
    required this.notificationsEnabled,
  });

  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<bool> notificationsEnabled;

  @override
  State<SelectionScreen> createState() => _SelectionScreenState();
}

class _SelectionScreenState extends State<SelectionScreen> {
  String _filiere = DonneesExemplePlanning.filiere;
  String _semestre = DonneesExemplePlanning.semestre;
  String _groupe = 'G1';

  List<String> get _filieres =>
      DonneesExemplePlanning.filieresEtGroupes.keys.toList();

  List<String> get _semestres =>
      DonneesExemplePlanning.filieresEtGroupes[_filiere]!.keys.toList();

  List<String> get _groupes =>
      DonneesExemplePlanning.filieresEtGroupes[_filiere]![_semestre]!;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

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
                if (value != null) setState(() => _groupe = value);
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
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PlanningScreen(
                        filiere: _filiere,
                        semestre: _semestre,
                        groupe: _groupe,
                        themeMode: widget.themeMode,
                        notificationsEnabled: widget.notificationsEnabled,
                      ),
                    ),
                  );
                },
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
