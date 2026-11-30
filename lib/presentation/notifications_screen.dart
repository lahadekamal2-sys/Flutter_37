import 'package:material_ui/material_ui.dart';

import '../data/donnees_exemple_planning.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final notifications = enabled
        ? DonneesExemplePlanning.notifications
        : const <Map<String, String>>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: !enabled
          ? const Center(
              child: Text('Notifications désactivées dans les paramètres'),
            )
          : notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_none,
                    size: 48,
                    color: colors.onSurfaceVariant,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Aucune notification',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: notifications.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final notification = notifications[index];
                return Card(
                  color: colors.surface,
                  child: ListTile(
                    leading: Icon(
                      Icons.notifications_none,
                      color: colors.onSurfaceVariant,
                    ),
                    title: Text(notification['titre']!),
                    subtitle: Text(notification['detail']!),
                  ),
                );
              },
            ),
    );
  }
}
