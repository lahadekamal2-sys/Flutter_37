import 'package:flutter/material.dart';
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
    final sombre = context.watch<ReglagesProvider>().themeSombre;
    final rappels = context.watch<RappelsProvider>();
    final actives = rappels.actives;
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        children: [
          const _SectionTitre('Préférences'),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Mode sombre'),
            subtitle: Text(sombre ? 'Activé' : 'Désactivé'),
            value: sombre,
            onChanged: (valeur) => _changerTheme(context, valeur),
          ),
          SwitchListTile(
            key: const ValueKey('notifications-setting'),
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Notifications'),
            subtitle: const Text('Activer les rappels de séance'),
            value: actives,
            onChanged: (valeur) => _changerNotifications(context, valeur),
          ),
          ListTile(
            leading: const Icon(Icons.alarm_outlined),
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
          const Divider(),
          const _SectionTitre('Aide et accès'),
          ListTile(
            leading: const Icon(Icons.contact_support_outlined),
            title: const Text('Contact'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _afficherContact(context),
          ),
          ListTile(
            leading: const Icon(Icons.admin_panel_settings_outlined),
            title: const Text('Accès administrateur'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _demanderAccesAdmin(context),
          ),
        ],
      ),
    );
  }

  Future<void> _changerTheme(BuildContext context, bool sombre) async {
    try {
      await context.read<ReglagesProvider>().changerTheme(sombre: sombre);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d’enregistrer le thème : $error')),
      );
    }
  }

  Future<void> _changerAvanceRappel(
    BuildContext context,
    int minutes,
  ) async {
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
          labelText: 'Code d’accès',
          helperText:
              'Saisissez la valeur seule, sans ADMIN_CODE= ni guillemets.',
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
