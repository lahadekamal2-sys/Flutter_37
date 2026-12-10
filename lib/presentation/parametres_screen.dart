import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/regles/regles_rappels.dart';
import '../domain/repositories.dart';
import 'app_theme.dart';
import 'langues.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';
import 'providers/reglages_provider.dart';

/// Écran Paramètres — fiche §4 écran 7 : groupes épurés, chaque ligne ouvre
/// un tiroir coulissant depuis le bas (poignée visible) ; aucune option de
/// rafraîchissement manuel (géré par le pull-to-refresh de l'accueil).
class ParametresScreen extends StatelessWidget {
  const ParametresScreen({super.key});

  static const _emailSupport = 'support.fso@ump.ma';

  @override
  Widget build(BuildContext context) {
    final reglages = context.watch<ReglagesProvider>();
    final rappels = context.watch<RappelsProvider>();
    final couleurs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(t(context, 'Paramètres'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              _titreGroupe(context, t(context, 'Préférences')),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.language_rounded,
                        color: couleurs.onSurfaceVariant,
                      ),
                      title: Text(t(context, "Langue de l'interface")),
                      subtitle: Text(reglages.langue.libelle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _tiroirLangue(context, reglages),
                    ),
                    Divider(height: 1, color: couleurs.outlineVariant),
                    ListTile(
                      leading: Icon(
                        Icons.notifications_outlined,
                        color: couleurs.onSurfaceVariant,
                      ),
                      title: Text(t(context, 'Rappels de cours')),
                      subtitle: Text(
                        rappels.actives
                            ? '${t(context, 'Rappel')} ${rappels.rappelMinutes} '
                                  '${t(context, 'min avant')}'
                            : t(context, 'Rappels désactivés'),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _tiroirRappels(context, rappels),
                    ),
                    Divider(height: 1, color: couleurs.outlineVariant),
                    ListTile(
                      leading: Icon(
                        Icons.dark_mode_outlined,
                        color: couleurs.onSurfaceVariant,
                      ),
                      title: Text(t(context, 'Apparence & thème')),
                      subtitle: Text(switch (reglages.preferenceTheme) {
                        ThemePreference.clair => t(context, 'Clair'),
                        ThemePreference.sombre => t(context, 'Sombre'),
                        ThemePreference.automatique => t(
                          context,
                          'Automatique',
                        ),
                      }),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _tiroirTheme(context, reglages),
                    ),
                  ],
                ),
              ),
              _titreGroupe(context, t(context, 'Assistance et informations')),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.help_outline_rounded,
                        color: couleurs.onSurfaceVariant,
                      ),
                      title: Text(t(context, "Centre d'aide (FAQ)")),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _tiroirAide(context),
                    ),
                    Divider(height: 1, color: couleurs.outlineVariant),
                    ListTile(
                      leading: Icon(
                        Icons.lock_outline_rounded,
                        color: couleurs.onSurfaceVariant,
                      ),
                      title: Text(t(context, 'Confidentialité & données')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _tiroirConfidentialite(context),
                    ),
                    Divider(height: 1, color: couleurs.outlineVariant),
                    ListTile(
                      leading: Icon(
                        Icons.mail_outline_rounded,
                        color: couleurs.onSurfaceVariant,
                      ),
                      title: Text(t(context, 'Contacter le support')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _contacterSupport(context),
                    ),
                    Divider(height: 1, color: couleurs.outlineVariant),
                    ListTile(
                      leading: Icon(
                        Icons.star_outline_rounded,
                        color: couleurs.onSurfaceVariant,
                      ),
                      title: Text(t(context, 'Donner un avis')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _tiroirAvis(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Emploi du temps FSO · v1.1.0',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: couleurs.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _titreGroupe(BuildContext context, String titre) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(titre, style: Theme.of(context).textTheme.titleSmall),
    );
  }

  // ─── Tiroirs du bas (showModalBottomSheet avec poignée) ───────────────

  void _tiroirLangue(BuildContext context, ReglagesProvider reglages) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
              child: Text(
                t(context, "Langue de l'interface"),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final langue in Langue.values)
              ListTile(
                title: Text(langue.libelle),
                trailing: langue == reglages.langue
                    ? const Icon(Icons.check_rounded, color: FsoPalette.primary)
                    : null,
                onTap: () {
                  reglages.changerLangue(langue);
                  Navigator.pop(context);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _tiroirRappels(BuildContext context, RappelsProvider rappels) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, modifier) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t(context, 'Rappels de cours'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(t(context, 'Rappels de cours')),
                  subtitle: Text(
                    rappels.disponible
                        ? t(context, 'Rappels désactivés')
                        : 'Android / iOS uniquement',
                  ),
                  value: rappels.actives,
                  onChanged: rappels.disponible
                      ? (valeur) async {
                          final messager = ScaffoldMessenger.of(context);
                          final planning = context.read<PlanningProvider>();
                          try {
                            await rappels.definirActives(valeur);
                            final selection = planning.selection;
                            if (valeur && selection != null) {
                              await rappels.synchroniser(
                                selection,
                                planning.seances,
                              );
                            }
                            modifier(() {});
                          } catch (erreur) {
                            messager.showSnackBar(
                              SnackBar(content: Text('$erreur')),
                            );
                          }
                        }
                      : null,
                ),
                const SizedBox(height: 6),
                Text(
                  '${t(context, 'Rappel')} — ${t(context, 'min avant')}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 8),
                _segmentDelais(context, rappels, modifier),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: rappels.actives && rappels.disponible
                      ? () async {
                          final messager = ScaffoldMessenger.of(context);
                          try {
                            await rappels.envoyerTest();
                          } catch (erreur) {
                            messager.showSnackBar(
                              SnackBar(content: Text('$erreur')),
                            );
                          }
                        }
                      : null,
                  icon: const Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                  ),
                  label: Text(t(context, 'Tester les notifications')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _segmentDelais(
    BuildContext context,
    RappelsProvider rappels,
    StateSetter modifier,
  ) {
    final couleurs = Theme.of(context).colorScheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: sombre ? FsoPalette.darkSegmentBg : FsoPalette.lightSegmentBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final minutes in dureesRappelMinutes)
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  final planning = context.read<PlanningProvider>();
                  try {
                    await rappels.definirAvanceMinutes(minutes);
                    final selection = planning.selection;
                    if (selection != null && rappels.actives) {
                      await rappels.synchroniser(selection, planning.seances);
                    }
                    modifier(() {});
                  } catch (_) {
                    // Valeur refusée : ignorée.
                  }
                },
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: rappels.rappelMinutes == minutes
                        ? couleurs.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$minutes ${t(context, 'min')}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: rappels.rappelMinutes == minutes
                          ? FontWeight.w700
                          : FontWeight.w500,
                      fontFeatures: FsoTypographie.chiffresTabulaires,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _tiroirTheme(BuildContext context, ReglagesProvider reglages) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
              child: Text(
                t(context, 'Apparence & thème'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final preference in ThemePreference.values)
              ListTile(
                title: Text(switch (preference) {
                  ThemePreference.clair => t(context, 'Clair'),
                  ThemePreference.sombre => t(context, 'Sombre'),
                  ThemePreference.automatique => t(context, 'Automatique'),
                }),
                trailing: preference == reglages.preferenceTheme
                    ? const Icon(Icons.check_rounded, color: FsoPalette.primary)
                    : null,
                onTap: () {
                  reglages.changerPreferenceTheme(preference);
                  Navigator.pop(context);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _tiroirAide(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t(context, "Centre d'aide (FAQ)"),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Text(
                t(context, 'Comment fonctionne l\'export .ics ?'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Planning → ${t(context, 'Exporter')} → '
                '${t(context, 'Calendrier (.ics)')} → ${t(context, 'Copier')}. '
                'Le fichier suit la norme RFC 5545 : collez-le dans un '
                '.ics et importez-le dans Google Agenda, Outlook ou Apple '
                'Calendrier.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(height: 1.5),
              ),
              const SizedBox(height: 12),
              Text(
                t(context, 'Comment recevoir les rappels ?'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                '${t(context, 'Rappels de cours')} → '
                '${t(context, 'Tester les notifications')}. '
                'Les rappels sont programmés 4 semaines à l\'avance.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _tiroirConfidentialite(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t(context, 'Confidentialité & données'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Text(
                '${t(context, 'Stockage 100% local')} — SQLite. '
                'Aucun serveur, aucun compte, aucun suivi : toutes les '
                'données (planning, rappels, alertes, réglages) restent sur '
                'votre appareil et ne quittent jamais votre téléphone.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _contacterSupport(BuildContext context) async {
    final reglages = context.read<ReglagesProvider>();
    final selection = reglages.selection;
    final objet =
        'Support Emploi du temps FSO — '
        '${selection?.filiere ?? '?'} ${selection?.semestre ?? ''} '
        '${selection?.groupe ?? ''}';
    final uri = Uri(
      scheme: 'mailto',
      path: _emailSupport,
      queryParameters: {'subject': objet},
    );
    final messager = ScaffoldMessenger.of(context);
    final texteCopie = t(context, 'Adresse copiée');
    try {
      final lance = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!lance) {
        await Clipboard.setData(const ClipboardData(text: _emailSupport));
        messager.showSnackBar(SnackBar(content: Text(texteCopie)));
      }
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: _emailSupport));
      messager.showSnackBar(SnackBar(content: Text(texteCopie)));
    }
  }

  void _tiroirAvis(BuildContext context) {
    var etoiles = 0;
    final commentaire = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isDismissible: false,
      enableDrag: false,
      builder: (context) => StatefulBuilder(
        builder: (context, modifier) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t(context, 'Donner un avis'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var index = 1; index <= 5; index++)
                      IconButton(
                        iconSize: 34,
                        icon: Icon(
                          index <= etoiles
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: FsoPalette.splashGold,
                        ),
                        onPressed: () => modifier(() => etoiles = index),
                      ),
                  ],
                ),
                TextField(
                  controller: commentaire,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Commentaire (optionnel)',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: etoiles == 0
                      ? null
                      : () {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                t(context, 'Merci pour votre avis !'),
                              ),
                            ),
                          );
                        },
                  child: Text(t(context, 'OK')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
