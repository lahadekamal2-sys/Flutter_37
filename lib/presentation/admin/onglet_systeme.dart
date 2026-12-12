part of '../admin_screen.dart';

/// Onglet Système : annonce officielle vers Alertes, changement du code,
/// export/import de la sauvegarde JSON complète.
class _OngletSysteme extends StatefulWidget {
  const _OngletSysteme();

  @override
  State<_OngletSysteme> createState() => _OngletSystemeState();
}

class _OngletSystemeState extends State<_OngletSysteme>
    with AutomaticKeepAliveClientMixin<_OngletSysteme> {
  final _titreAnnonce = TextEditingController();
  final _texteAnnonce = TextEditingController();
  final _ancienCode = TextEditingController();
  final _nouveauCode = TextEditingController();
  final _sauvegarde = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _titreAnnonce.dispose();
    _texteAnnonce.dispose();
    _ancienCode.dispose();
    _nouveauCode.dispose();
    _sauvegarde.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final couleurs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _carteAdmin(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _titreCarteAdmin(context, t(context, 'Annonce officielle')),
              const SizedBox(height: 10),
              TextField(
                controller: _titreAnnonce,
                decoration: InputDecoration(
                  hintText: t(context, 'Annonce officielle'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _texteAnnonce,
                maxLines: 2,
                decoration: const InputDecoration(hintText: 'Message…'),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                icon: const Icon(Icons.campaign_rounded, size: 17),
                label: Text(t(context, 'Annonces')),
                onPressed: () async {
                  final messager = ScaffoldMessenger.of(context);
                  final rappels = context.read<RappelsProvider>();
                  final gestion = context.read<GestionAcademique>();
                  final confirme = t(context, 'Annonce officielle');
                  final titre = _titreAnnonce.text.trim();
                  final texte = _texteAnnonce.text.trim();
                  if (titre.isEmpty || texte.isEmpty) return;
                  await rappels.publierAnnonce(titre, texte);
                  await gestion.journaliser('Annonce', titre);
                  _titreAnnonce.clear();
                  _texteAnnonce.clear();
                  messager.showSnackBar(SnackBar(content: Text(confirme)));
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _carteAdmin(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _titreCarteAdmin(
                context,
                t(context, 'Configurer le code administrateur'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _ancienCode,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: t(context, 'Code administrateur'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nouveauCode,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: t(context, 'Configurer le code administrateur'),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () async {
                  final messager = ScaffoldMessenger.of(context);
                  final securite = context.read<AdminCodeSecurise>();
                  try {
                    await securite.changerCode(
                      _ancienCode.text,
                      _nouveauCode.text,
                    );
                    _ancienCode.clear();
                    _nouveauCode.clear();
                    messager.showSnackBar(
                      const SnackBar(content: Text('Code mis à jour.')),
                    );
                  } catch (erreur) {
                    messager.showSnackBar(SnackBar(content: Text('$erreur')));
                  }
                },
                child: Text(t(context, 'OK')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _carteAdmin(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _titreCarteAdmin(context, 'Sauvegarde JSON'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.download_rounded, size: 17),
                      label: Text(t(context, 'Exporter')),
                      onPressed: () async {
                        final gestion = context.read<GestionAcademique>();
                        final messager = ScaffoldMessenger.of(context);
                        final confirme = t(context, 'Résumé copié');
                        final sauvegarde = await gestion.exporterJson();
                        await Clipboard.setData(
                          ClipboardData(text: sauvegarde),
                        );
                        if (!mounted) return;
                        setState(() => _sauvegarde.text = sauvegarde);
                        messager.showSnackBar(
                          SnackBar(content: Text(confirme)),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.upload_rounded, size: 17),
                      label: Text('Importer'),
                      onPressed: () async {
                        final messager = ScaffoldMessenger.of(context);
                        final gestion = context.read<GestionAcademique>();
                        try {
                          await gestion.importerJson(_sauvegarde.text);
                          messager.showSnackBar(
                            const SnackBar(content: Text('Import terminé.')),
                          );
                        } catch (erreur) {
                          messager.showSnackBar(
                            SnackBar(content: Text('JSON invalide : $erreur')),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _sauvegarde,
                maxLines: 4,
                style: const TextStyle(fontSize: 10.5),
                decoration: const InputDecoration(
                  hintText: '{"version": 1, …}',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          '${t(context, 'Stockage 100% local')} · SQLite',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: couleurs.onSurfaceVariant),
        ),
      ],
    );
  }
}
