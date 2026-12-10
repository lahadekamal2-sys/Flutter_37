import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/repositories.dart';
import 'admin_screen.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';
import 'providers/reglages_provider.dart';

class ParametresScreen extends StatelessWidget {
  const ParametresScreen({super.key});

  Future<void> _afficherContact(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contact'),
        content: const Text(
          'Faculté des Sciences d’Oujda\n'
          'Les coordonnées officielles seront ajoutées lorsqu’elles seront disponibles.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _demanderAccesAdmin(BuildContext context) async {
    final adminAuthorizer = context.read<AdminAuthorizer>();
    final motif = adminAuthorizer.motifIndisponibilite;
    if (motif != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(motif)));
      return;
    }

    final codeSaisi = await showDialog<String>(
      context: context,
      builder: (_) => const _CodeAdminDialog(),
    );
    if (!context.mounted || codeSaisi == null) return;
    final bool codeValide;
    try {
      codeValide = await adminAuthorizer.verifierCode(codeSaisi);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de vérifier le code : $error')),
      );
      return;
    }

    if (!context.mounted) return;
    if (!codeValide) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Code incorrect')));
      return;
    }

    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AdminScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final preferenceTheme = context.watch<ReglagesProvider>().preferenceTheme;
    final rappels = context.watch<RappelsProvider>();
    final actives = rappels.actives;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            children: [
              Text(
                'Personnalisez votre expérience',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Gérez l’apparence et les rappels de votre emploi du temps.',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
              ),
              const _SectionTitre('Préférences'),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.dark_mode_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Apparence et thème'),
                      subtitle: Text(switch (preferenceTheme) {
                        ThemePreference.clair => 'Clair',
                        ThemePreference.sombre => 'Sombre',
                        ThemePreference.automatique => 'Automatique',
                      }),
                      trailing: DropdownButton<ThemePreference>(
                        key: const ValueKey('theme-preference-setting'),
                        value: preferenceTheme,
                        items: const [
                          DropdownMenuItem(
                            value: ThemePreference.clair,
                            child: Text('Clair'),
                          ),
                          DropdownMenuItem(
                            value: ThemePreference.sombre,
                            child: Text('Sombre'),
                          ),
                          DropdownMenuItem(
                            value: ThemePreference.automatique,
                            child: Text('Automatique'),
                          ),
                        ],
                        onChanged: (valeur) {
                          if (valeur != null) {
                            _changerTheme(context, valeur);
                          }
                        },
                      ),
                    ),
                    Divider(height: 1, color: colors.outlineVariant),
                    SwitchListTile(
                      key: const ValueKey('notifications-setting'),
                      secondary: Icon(
                        Icons.notifications_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Notifications'),
                      subtitle: Text(
                        rappels.disponible ? 'Activer les rappels de séance' : 'Les rappels programmés nécessitent Android ou iOS',
                      ),
                      value: actives,
                      onChanged: rappels.disponible
                          ? (valeur) => _changerNotifications(context, valeur)
                          : null,
                    ),
                    Divider(height: 1, color: colors.outlineVariant),
                    ListTile(
                      leading: Icon(
                        Icons.alarm_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Avance du rappel'),
                      subtitle: const Text('Délai avant le début de la séance'),
                      trailing: DropdownButton<int>(
                        key: const ValueKey('rappel-advance-setting'),
                        value: rappels.rappelMinutes,
                        items: const [
                          DropdownMenuItem(value: 5, child: Text('5 min')),
                          DropdownMenuItem(value: 15, child: Text('15 min')),
                          DropdownMenuItem(value: 30, child: Text('30 min')),
                        ],
                        onChanged: (minutes) {
                          if (minutes != null) {
                            _changerAvanceRappel(context, minutes);
                          }
                        },
                      ),
                    ),
                    Divider(height: 1, color: colors.outlineVariant),
                    ListTile(
                      key: const ValueKey('synchroniser-parametres'),
                      leading: Icon(Icons.sync, color: colors.primary),
                      title: const Text('Synchroniser maintenant'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _synchroniser(context),
                    ),
                  ],
                ),
              ),
              const _SectionTitre('Aide et accès'),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.contact_support_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Contact'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _afficherContact(context),
                    ),
                    Divider(height: 1, color: colors.outlineVariant),
                    ListTile(
                      leading: Icon(
                        Icons.admin_panel_settings_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Accès administrateur'),
                      subtitle: const Text('Gestion des séances'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _demanderAccesAdmin(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _synchroniser(BuildContext context) async {
    final planning = context.read<PlanningProvider>();
    final selection = planning.selection;
    if (selection == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun groupe sélectionné.')),
      );
      return;
    }
    await planning.charger(selection);
    if (!context.mounted) return;
    if (planning.erreur != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Synchronisation impossible : ${planning.erreur}'),
        ),
      );
      return;
    }
    try {
      await context.read<RappelsProvider>().synchroniser(
        selection,
        planning.seances,
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Rappels non reprogrammés : $error')),
      );
      return;
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          planning.horsLigne
              ? 'Hors ligne : planning chargé depuis le cache; synchronisation non effectuée.'
              : 'Planning synchronisé.',
        ),
      ),
    );
  }

  Future<void> _changerTheme(
    BuildContext context,
    ThemePreference preference,
  ) async {
    try {
      await context.read<ReglagesProvider>().changerPreferenceTheme(preference);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d’enregistrer le thème : $error')),
      );
    }
  }

  Future<void> _changerAvanceRappel(BuildContext context, int minutes) async {
    final rappels = context.read<RappelsProvider>();
    final planning = context.read<PlanningProvider>();
    try {
      await rappels.definirAvanceMinutes(minutes);
      final selection = planning.selection;
      if (selection != null && rappels.actives) {
        await rappels.synchroniser(selection, planning.seances);
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de modifier le délai : $error')),
      );
    }
  }

  Future<void> _changerNotifications(BuildContext context, bool actives) async {
    final rappels = context.read<RappelsProvider>();
    final planning = context.read<PlanningProvider>();
    try {
      await rappels.definirActives(actives);
      final selection = planning.selection;
      if (actives && selection != null) {
        await rappels.synchroniser(selection, planning.seances);
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de modifier les rappels : $error')),
      );
    }
  }
}

class _CodeAdminDialog extends StatefulWidget {
  const _CodeAdminDialog();

  @override
  State<_CodeAdminDialog> createState() => _CodeAdminDialogState();
}

class _CodeAdminDialogState extends State<_CodeAdminDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Accès administrateur'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        obscureText: true,
        decoration: const InputDecoration(
          labelText: 'Code administrateur',
          helperText:
              'Le serveur vérifie le code; il n’est pas enregistré ici.',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Continuer'),
        ),
      ],
    );
  }
}

class _SectionTitre extends StatelessWidget {
  const _SectionTitre(this.titre);

  final String titre;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(titre, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}
