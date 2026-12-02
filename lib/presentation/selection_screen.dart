import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'planning_screen.dart';
import 'providers/reglages_provider.dart';

class SelectionScreen extends StatelessWidget {
  const SelectionScreen({super.key});

  Future<void> _continuer(BuildContext context) async {
    try {
      await context.read<ReglagesProvider>().validerSelection();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible d’enregistrer la sélection : $error'),
        ),
      );
      return;
    }
    if (!context.mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const PlanningScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reglages = context.watch<ReglagesProvider>();

    if (!reglages.pret) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (reglages.erreur != null) {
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
                    '${reglages.erreur}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: reglages.charger,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final selection = reglages.selection!;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final hauteurContenu = constraints.maxHeight > 32
                ? constraints.maxHeight - 32
                : constraints.maxHeight;
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: hauteurContenu),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        key: const ValueKey('selection-content'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.school_rounded,
                            size: 56,
                            color: colors.primary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Emploi du Temps',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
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
                          const SizedBox(height: 22),
                          DropdownButtonFormField<String>(
                            key: ValueKey('filiere-${selection.filiere}'),
                            initialValue: selection.filiere,
                            isExpanded: true,
                            dropdownColor: colors.surface,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 16,
                            ),
                            decoration: _decoration(context, 'Filière'),
                            items: reglages.filieres
                                .map(
                                  (filiere) => DropdownMenuItem(
                                    value: filiere,
                                    child: Text(
                                      libelleFiliere(filiere),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                reglages.choisir(filiere: value),
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            key: ValueKey(
                              'semestre-${selection.filiere}-${selection.semestre}',
                            ),
                            initialValue: selection.semestre,
                            isExpanded: true,
                            dropdownColor: colors.surface,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 16,
                            ),
                            decoration: _decoration(context, 'Semestre'),
                            items: reglages.semestres
                                .map(
                                  (semestre) => DropdownMenuItem(
                                    value: semestre,
                                    child: Text(semestre),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                reglages.choisir(semestre: value),
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            key: ValueKey('groupe-${selection.cle}'),
                            initialValue: selection.groupe,
                            isExpanded: true,
                            dropdownColor: colors.surface,
                            style: TextStyle(
                              color: colors.onSurface,
                              fontSize: 16,
                            ),
                            decoration: _decoration(context, 'Groupe'),
                            items: reglages.groupes
                                .map(
                                  (groupe) => DropdownMenuItem(
                                    value: groupe,
                                    child: Text(groupe),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                reglages.choisir(groupe: value),
                          ),
                          const SizedBox(height: 22),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: colors.primary,
                                foregroundColor: colors.onPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () => _continuer(context),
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
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  InputDecoration _decoration(BuildContext context, String label) {
    final colors = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: colors.onSurfaceVariant),
      filled: true,
      fillColor: colors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

String libelleFiliere(String filiere) => filiere
    .replaceAll(RegExp(r'\s*[-,|]?\s*\(?S[1-6]\)?', caseSensitive: false), ' ')
    .replaceAll(RegExp(r'\s*[-,|]?\s*G\d+\s*$', caseSensitive: false), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(RegExp(r'[-,|]\s*$'), '')
    .trim();
