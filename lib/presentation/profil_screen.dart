import 'package:material_ui/material_ui.dart';

import 'integration_contracts.dart';

class ProfilScreen extends StatelessWidget {
  const ProfilScreen({
    super.key,
    required this.filiere,
    required this.semestre,
    required this.groupe,
    required this.onOpenSettings,
    required this.onChangeSelection,
    this.adminAuthorizer,
    this.preferencesRepository,
  });

  final String filiere;
  final String semestre;
  final String groupe;
  final void Function(
    AdminAuthorizer? authorizer,
    PreferencesRepository? preferencesRepository,
  )
  onOpenSettings;
  final VoidCallback onChangeSelection;
  final AdminAuthorizer? adminAuthorizer;
  final PreferencesRepository? preferencesRepository;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 12),
        CircleAvatar(
          radius: 42,
          backgroundColor: colors.primaryContainer,
          child: Icon(Icons.person, size: 44, color: colors.onPrimaryContainer),
        ),
        const SizedBox(height: 16),
        Text(
          'Mon profil étudiant',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 24),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.school_outlined),
                title: const Text('Filière'),
                subtitle: Text(filiere),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('Semestre'),
                subtitle: Text(semestre),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.groups_outlined),
                title: const Text('Groupe'),
                subtitle: Text(groupe),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.tune),
                title: const Text('Paramètres'),
                subtitle: const Text('Thème, notifications, contact et admin'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    onOpenSettings(adminAuthorizer, preferencesRepository),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.swap_horiz),
                title: const Text(
                  'Changer de filière, de semestre ou de groupe',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: onChangeSelection,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
