import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../domain/entities/alerte.dart';
import 'app_theme.dart';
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
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 28),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Alertes',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Les changements importants de votre planning',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  if (alertes.isNotEmpty)
                    IconButton(
                      tooltip: 'Vider l’historique',
                      icon: const Icon(Icons.delete_sweep_outlined),
                      onPressed: () =>
                          context.read<RappelsProvider>().viderHistorique(),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              if (rappels.erreur != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Impossible de charger l’historique : ${rappels.erreur}',
                    style: TextStyle(color: colors.error),
                  ),
                ),
              if (!rappels.actives || !rappels.disponible)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    !rappels.disponible
                        ? 'Les notifications programmées ne sont pas disponibles sur cet appareil.'
                        : 'Les notifications sont désactivées dans les paramètres.',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ),
              Container(
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.notifications_active_outlined,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  title: Text(
                    '${rappels.nombreRappels} rappel(s) actif(s)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text('Ouvrez une séance pour activer son rappel.'),
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: rappels.actives && rappels.disponible
                        ? () => _tester(context)
                        : null,
                    child: const Text('Tester'),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Historique',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  if (rappels.nombreAlertesNonLues > 0)
                    TextButton(
                      onPressed: rappels.marquerToutesLues,
                      child: const Text('Tout marquer comme lu'),
                    ),
                  Text(
                    '${alertes.length}',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (alertes.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 36,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 36,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Aucune notification',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(color: colors.outlineVariant),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var index = 0; index < alertes.length; index++) ...[
                        _alerteTile(context, alertes[index], format),
                        if (index < alertes.length - 1)
                          Divider(
                            height: 1,
                            indent: 18,
                            color: colors.outlineVariant,
                          ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _alerteTile(BuildContext context, Alerte alerte, DateFormat format) {
    final colors = Theme.of(context).colorScheme;
    final changementSalle = alerte.titre == 'Changement de salle';
    final couleur = changementSalle ? FsoPalette.amberText : colors.primary;

    return Material(
      color: colors.surface,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(52, 0, 16, 16),
        leading: Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: alerte.lue ? colors.outlineVariant : couleur,
            shape: BoxShape.circle,
          ),
        ),
        title: Text(
          alerte.titre,
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 14,
            fontWeight: alerte.lue ? FontWeight.w500 : FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Row(
            children: [
              Text(
                changementSalle ? 'Salle modifiée' : 'Information',
                style: TextStyle(
                  color: couleur,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                format.format(alerte.date),
                style: TextStyle(
                  color: colors.onSurfaceVariant,
                  fontSize: 11,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              alerte.detail,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                height: 1.45,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
