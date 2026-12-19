import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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

  static const _version = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final reglages = context.watch<ReglagesProvider>();
    final rappels = context.watch<RappelsProvider>();
    final couleurs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(t(context, 'Paramètres')),
      ),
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
                      leading: _emoji(_emojiLangue(reglages.langue)),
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
                        Icons.info_outline_rounded,
                        color: couleurs.onSurfaceVariant,
                      ),
                      title: Text(t(context, 'À propos')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _tiroirAPropos(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Emploi du temps FSO · v$_version',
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

  /// Emoji en tête de ligne, à la place d'une icône (largeur fixe pour aligner).
  static Widget _emoji(String symbole) => SizedBox(
    width: 28,
    child: Center(child: Text(symbole, style: const TextStyle(fontSize: 22))),
  );

  static String _emojiLangue(Langue langue) => switch (langue) {
    Langue.francais => '🇫🇷',
    Langue.anglais => '🇬🇧',
    Langue.arabe => '☀️',
  };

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
                leading: _emoji(_emojiLangue(langue)),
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

  /// Feuille du bas défilable, avec un titre et des paragraphes lisibles
  /// dans les deux thèmes (couleurs prises dans le thème courant).
  void _feuille(
    BuildContext context, {
    required String titre,
    required List<Widget> contenu,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titre, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              ...contenu,
            ],
          ),
        ),
      ),
    );
  }

  Widget _question(BuildContext context, String question, String reponse) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            reponse,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }

  void _tiroirAide(BuildContext context) {
    _feuille(
      context,
      titre: t(context, "Centre d'aide (FAQ)"),
      contenu: [
        _question(
          context,
          'Comment changer de filière, de semestre ou de groupe ?',
          'Ouvrez l’onglet Profil puis touchez Modifier. Cochez « Mémoriser '
              'mon profil » pour retrouver directement votre planning à la '
              'prochaine ouverture.',
        ),
        _question(
          context,
          'Que signifient Cours, TD et TP ?',
          'Cours : cours magistral, en amphithéâtre. TD : travaux dirigés, '
              'en salle de TD. TP : travaux pratiques, en salle informatique '
              'ou en laboratoire.',
        ),
        _question(
          context,
          'Pourquoi une séance est-elle en rouge ?',
          'Sa salle a changé (l’ancienne et la nouvelle salle sont '
              'indiquées) ou la séance est annulée. Chaque changement ajoute '
              'aussi une alerte dans l’onglet Alertes.',
        ),
        _question(
          context,
          'Comment recevoir des rappels avant un cours ?',
          'Dans Paramètres > Rappels de cours, activez les rappels, choisissez '
              'le délai (5, 10, 15 ou 30 minutes) et autorisez les '
              'notifications sur votre téléphone. Le bouton « Tester les '
              'notifications » vérifie que tout fonctionne. Les rappels sont '
              'programmés pour les 4 prochaines semaines et renouvelés à '
              'chaque ouverture de l’application.',
        ),
        _question(
          context,
          'Comment ajouter mon planning à mon agenda ?',
          'Dans Planning, touchez l’icône de partage, choisissez Calendrier '
              '(.ics) puis Copier. Collez le contenu dans un fichier .ics et '
              'importez-le dans Google Agenda, Outlook ou Apple Calendrier.',
        ),
        _question(
          context,
          'L’application fonctionne-t-elle sans connexion ?',
          'Oui. Le planning, les alertes et les réglages sont enregistrés '
              'sur votre téléphone. Une connexion n’est utile que si un '
              'serveur de synchronisation a été configuré.',
        ),
        _question(
          context,
          'Les horaires sont-ils ceux de la faculté ?',
          'Pas encore : il s’agit de données de démonstration (filières, '
              'enseignants et salles fictifs) qui illustrent le '
              'fonctionnement de l’application.',
        ),
      ],
    );
  }

  void _tiroirConfidentialite(BuildContext context) {
    _feuille(
      context,
      titre: t(context, 'Confidentialité & données'),
      contenu: [
        _question(
          context,
          'Que contient l’application ?',
          'Votre profil (filière, semestre, groupe), le planning, '
              'l’historique des alertes et vos réglages (langue, thème, '
              'rappels).',
        ),
        _question(
          context,
          'Où sont-elles stockées ?',
          'Uniquement sur ce téléphone. Il n’y a ni compte, ni publicité, '
              'ni outil de suivi.',
        ),
        _question(
          context,
          'Et le serveur ?',
          'Il est facultatif. Sans serveur configuré, l’application ne '
              'communique avec aucun service en ligne. Avec un serveur, seuls '
              'les plannings sont échangés avec lui.',
        ),
        _question(
          context,
          'Comment tout effacer ?',
          'Désinstallez l’application, ou videz son stockage dans les '
              'réglages Android.',
        ),
      ],
    );
  }

  void _tiroirAPropos(BuildContext context) {
    _feuille(
      context,
      titre: t(context, 'À propos'),
      contenu: [
        _question(
          context,
          'Emploi du temps FSO · v$_version',
          'Projet de Développement mobile (Licence IA / DI, semestre 5) de '
              'la Faculté des Sciences d’Oujda, Université Mohammed Ier. '
              'Encadrant : Pr. Aissa KERKOUR EL MIAD.',
        ),
        _question(
          context,
          'Équipe 37',
          'Lahady Dine Kamal ISSOUF, Abdessamad NOUISSER et Mohamed Nour '
              'LOTFI.',
        ),
        _question(
          context,
          'Données',
          'Les filières, enseignants, salles et horaires sont fictifs : ils '
              'servent à démontrer l’application.',
        ),
        _question(
          context,
          'Outils d’intelligence artificielle',
          'Des assistants IA (Claude, GitHub Copilot) ont aidé au '
              'développement. Leur usage est détaillé dans le rapport du '
              'projet.',
        ),
      ],
    );
  }
}
