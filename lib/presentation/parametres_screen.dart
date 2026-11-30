import 'package:material_ui/material_ui.dart';

import 'admin_screen.dart';
import '../models/seance.dart';

class ParametresScreen extends StatelessWidget {
  const ParametresScreen({
    super.key,
    required this.themeMode,
    required this.notificationsEnabled,
    required this.seancesParJour,
    required this.onSeancesUpdated,
  });

  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<bool> notificationsEnabled;
  final Map<int, List<Seance>> seancesParJour;
  final VoidCallback onSeancesUpdated;

  static const _codeAdmin = 'FSO-ADMIN-2026';

  bool _verifierCodeAdmin(String codeSaisi) => codeSaisi.trim() == _codeAdmin;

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
    final codeSaisi = await showDialog<String>(
      context: context,
      builder: (_) => const _CodeAdminDialog(),
    );
    if (!context.mounted || codeSaisi == null) return;
    if (!_verifierCodeAdmin(codeSaisi)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Code incorrect')));
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminScreen(
          seancesParJour: seancesParJour,
          onMiseAJour: onSeancesUpdated,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        children: [
          const _SectionTitre('Préférences'),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeMode,
            builder: (context, mode, _) => SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Mode sombre'),
              subtitle: Text(mode == ThemeMode.dark ? 'Activé' : 'Désactivé'),
              value: mode == ThemeMode.dark,
              onChanged: (enabled) {
                themeMode.value = enabled ? ThemeMode.dark : ThemeMode.light;
              },
            ),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: notificationsEnabled,
            builder: (context, enabled, _) => SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined),
              title: const Text('Notifications'),
              subtitle: const Text('Activer les rappels de séance'),
              value: enabled,
              onChanged: (value) => notificationsEnabled.value = value,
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
