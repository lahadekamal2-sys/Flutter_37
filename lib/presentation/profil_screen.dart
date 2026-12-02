import 'package:flutter/material.dart';

import '../domain/entities/selection.dart';

class ProfilScreen extends StatelessWidget {
  const ProfilScreen({
    super.key,
    required this.selection,
    required this.onOpenSettings,
    required this.onChangeSelection,
  });

  final Selection selection;
  final VoidCallback onOpenSettings;
  final VoidCallback onChangeSelection;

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
                subtitle: Text(selection.filiere),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('Semestre'),
                subtitle: Text(selection.semestre),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.groups_outlined),
                title: const Text('Groupe'),
                subtitle: Text(selection.groupe),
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
                onTap: onOpenSettings,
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
