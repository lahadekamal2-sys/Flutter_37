import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'providers/rappels_provider.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  Future<void> _tester(BuildContext context) async {
    final messager = ScaffoldMessenger.of(context);
    var message = 'Notification de test envoyée';
    try {
      await context.read<RappelsProvider>().envoyerTest();
    } on RappelImpossible catch (error) {
      message = error.message;
    } catch (error) {
      message = 'Impossible de programmer le test : $error';
    }
    messager.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final rappels = context.watch<RappelsProvider>();
    final alertes = rappels.alertes;
    final format = DateFormat('dd/MM HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (alertes.isNotEmpty)
            IconButton(
              tooltip: 'Vider l’historique',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () =>
                  context.read<RappelsProvider>().viderHistorique(),
            ),
        ],
      ),
      body: !rappels.actives
          ? const Center(
              child: Text('Notifications désactivées dans les paramètres'),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: colors.surface,
                  child: ListTile(
                    leading: const Icon(Icons.alarm_on_outlined),
                    title: Text('${rappels.nombreRappels} rappel(s) actif(s)'),
                    subtitle: const Text(
                      'Ouvrez une séance pour activer son rappel.',
                    ),
                    trailing: TextButton(
                      onPressed: () => _tester(context),
                      child: const Text('Tester'),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (alertes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        Icon(
                          Icons.notifications_none,
                          size: 48,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Aucune notification',
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  )
                else
                  for (final alerte in alertes)
                    Card(
                      color: colors.surface,
                      child: ListTile(
                        leading: Icon(
                          alerte.titre == 'Changement de salle'
                              ? Icons.warning_amber_rounded
                              : Icons.notifications_none,
                          color: alerte.titre == 'Changement de salle'
                              ? colors.error
                              : colors.onSurfaceVariant,
                        ),
                        title: Text(alerte.titre),
                        subtitle: Text(alerte.detail),
                        trailing: Text(
                          format.format(alerte.date),
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
    );
  }
}
