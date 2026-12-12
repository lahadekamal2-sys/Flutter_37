part of '../admin_screen.dart';

/// Onglet Locaux : ajout/suppression des salles (nom, bâtiment, étage,
/// capacité, bloc du plan).
class _OngletLocaux extends StatefulWidget {
  const _OngletLocaux();

  @override
  State<_OngletLocaux> createState() => _OngletLocauxState();
}

class _OngletLocauxState extends State<_OngletLocaux>
    with AutomaticKeepAliveClientMixin<_OngletLocaux> {
  List<LocalSalle>? _locaux;
  TabController? _tabController;
  int? _dernierOnglet;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _recharger();
  }

  Future<void> _recharger() async {
    final locaux = await context.read<GestionAcademique>().listerLocaux();
    if (!mounted) return;
    setState(() => _locaux = locaux);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = DefaultTabController.of(context);
    if (identical(controller, _tabController)) return;
    _tabController?.removeListener(_onTabChanged);
    _tabController = controller;
    _dernierOnglet = controller.index;
    controller.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabController?.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() {
    final index = _tabController?.index;
    if (index == null) return;
    if (index == 3 && _dernierOnglet != 3 && _locaux != null) _recharger();
    _dernierOnglet = index;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final locaux = _locaux;
    if (locaux == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final gestion = context.read<GestionAcademique>();
    final couleurs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: _titreCarteAdmin(context, t(context, 'Locaux'))),
            FilledButton.icon(
              icon: const Icon(Icons.add, size: 17),
              label: Text(t(context, 'Ajouter')),
              onPressed: () => _ajouterLocal(context, gestion),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (locaux.isEmpty)
          _carteAdmin(
            context,
            Center(
              child: Text(
                '—',
                style: TextStyle(color: couleurs.onSurfaceVariant),
              ),
            ),
          )
        else
          for (final local in locaux)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: couleurs.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: couleurs.outlineVariant),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          local.nom,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: _encreAdmin(context),
                          ),
                        ),
                        Text(
                          '${local.batiment} · ${local.etage} · '
                          '${local.capacite} ${t(context, 'places')}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: couleurs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: t(context, 'Supprimer'),
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: FsoPalette.redAccent,
                    ),
                    onPressed: () async {
                      await gestion.supprimerLocal(local);
                      _recharger();
                    },
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Future<void> _ajouterLocal(
    BuildContext context,
    GestionAcademique gestion,
  ) async {
    final nom = TextEditingController();
    final batiment = TextEditingController();
    final etage = TextEditingController(text: 'RDC');
    final capacite = TextEditingController(text: '40');
    final formulaire = GlobalKey<FormState>();
    final ajoute = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: Text(t(context, 'Locaux')),
        content: Form(
          key: formulaire,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nom,
                decoration: InputDecoration(labelText: t(context, 'Salle')),
                validator: (valeur) =>
                    valeur == null || valeur.trim().isEmpty ? 'Requis' : null,
              ),
              TextFormField(
                controller: batiment,
                decoration: InputDecoration(
                  labelText: t(context, 'Bâtiment & capacité'),
                ),
              ),
              TextFormField(
                controller: etage,
                decoration: InputDecoration(labelText: 'Bloc / étage'),
              ),
              TextFormField(
                controller: capacite,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: t(context, 'places')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogue, false),
            child: Text(t(context, 'Annuler')),
          ),
          FilledButton(
            onPressed: () {
              if (formulaire.currentState?.validate() ?? false) {
                Navigator.pop(dialogue, true);
              }
            },
            child: Text(t(context, 'OK')),
          ),
        ],
      ),
    );
    if (ajoute != true || !context.mounted) return;
    await gestion.ajouterLocal(
      LocalSalle(
        nom: nom.text.trim(),
        batiment: batiment.text.trim().isEmpty
            ? 'Bloc central'
            : batiment.text.trim(),
        etage: etage.text.trim(),
        capacite: int.tryParse(capacite.text.trim()) ?? 0,
      ),
    );
    _recharger();
  }
}
