part of '../admin_screen.dart';

/// Onglet Filières & Clonage : création/suppression de filière, semestres et
/// groupes en InputChip, clonage d'un emploi du temps vers un autre scope.
class _OngletFilieres extends StatefulWidget {
  @override
  State<_OngletFilieres> createState() => _OngletFilieresState();
}

class _OngletFilieresState extends State<_OngletFilieres>
    with AutomaticKeepAliveClientMixin<_OngletFilieres> {
  PlanningCatalogue? _catalogue;
  Selection? _source;
  Selection? _cible;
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
    final catalogue = await context.read<GestionAcademique>().lireCatalogue();
    if (!mounted) return;
    setState(() => _catalogue = catalogue);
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
    if (index == 1 && _dernierOnglet != 1 && _catalogue != null) {
      _recharger();
    }
    _dernierOnglet = index;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final catalogue = _catalogue;
    if (catalogue == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final couleurs = Theme.of(context).colorScheme;
    final gestion = context.read<GestionAcademique>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _carteAdmin(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _titreCarteAdmin(context, t(context, 'Filières')),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add, size: 17),
                    label: Text(t(context, 'Ajouter')),
                    onPressed: () => _ajouterFiliere(context, gestion),
                  ),
                ],
              ),
              for (final filiere in catalogue.entries) ...[
                const Divider(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        filiere.key,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _encreAdmin(context),
                        ),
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
                        await gestion.enregistrerCatalogue(
                          {...catalogue}..remove(filiere.key),
                        );
                        await gestion.journaliser(
                          'Suppression filière',
                          filiere.key,
                        );
                        _recharger();
                      },
                    ),
                  ],
                ),
                for (final semestre in filiere.value.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 6),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 92,
                          child: Text(
                            semestre.key,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: couleurs.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final groupe in semestre.value)
                                InputChip(
                                  label: Text(groupe),
                                  visualDensity: VisualDensity.compact,
                                  onDeleted: () async {
                                    await gestion.supprimerGroupe(
                                      filiere.key,
                                      semestre.key,
                                      groupe,
                                    );
                                    _recharger();
                                  },
                                ),
                              ActionChip(
                                label: const Icon(Icons.add, size: 15),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _ajouterGroupe(
                                  context,
                                  gestion,
                                  filiere.key,
                                  semestre.key,
                                ),
                              ),
                              ActionChip(
                                label: Text(
                                  '${t(context, 'Semestre')} +',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _ajouterSemestre(
                                  context,
                                  gestion,
                                  filiere.key,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: t(context, 'Supprimer'),
                          icon: Icon(
                            Icons.highlight_off,
                            size: 17,
                            color: FsoPalette.redAccent,
                          ),
                          onPressed: () async {
                            await gestion.supprimerSemestre(
                              filiere.key,
                              semestre.key,
                            );
                            _recharger();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _carteAdmin(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _titreCarteAdmin(context, t(context, 'Clonage')),
              const SizedBox(height: 4),
              Text(
                '${t(context, 'Jour')} source → ${t(context, 'Groupe')} cible',
                style: TextStyle(
                  fontSize: 11.5,
                  color: couleurs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              _selecteurScope(
                context,
                catalogue,
                _source,
                t(context, 'Source'),
                (selection) => setState(() => _source = selection),
              ),
              const SizedBox(height: 8),
              _selecteurScope(
                context,
                catalogue,
                _cible,
                "${t(context, 'Groupe')} (cible)",
                (selection) => setState(() => _cible = selection),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: Text(t(context, 'Cloner')),
                onPressed:
                    _source == null || _cible == null || _source == _cible
                    ? null
                    : () async {
                        final messager = ScaffoldMessenger.of(context);
                        try {
                          await gestion.clonerEmploiDuTemps(_source!, _cible!);
                          messager.showSnackBar(
                            const SnackBar(content: Text('Clonage terminé.')),
                          );
                        } catch (erreur) {
                          messager.showSnackBar(
                            SnackBar(content: Text('$erreur')),
                          );
                        }
                      },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _selecteurScope(
    BuildContext context,
    PlanningCatalogue catalogue,
    Selection? valeur,
    String label,
    ValueChanged<Selection> onChoisi,
  ) {
    final filieres = catalogue.keys.toList()..sort();
    final filiere =
        valeur?.filiere ?? (filieres.isNotEmpty ? filieres.first : '');
    final semestres = catalogue[filiere]?.keys.toList() ?? <String>[];
    final semestre =
        valeur?.semestre ?? (semestres.isNotEmpty ? semestres.first : '');
    final groupes = catalogue[filiere]?[semestre] ?? <String>[];
    final groupe = valeur?.groupe ?? (groupes.isNotEmpty ? groupes.first : '');

    return Row(
      children: [
        SizedBox(
          width: 68,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: DropdownButton<String>(
            isExpanded: true,
            value: filiere.isEmpty ? null : filiere,
            underline: const SizedBox.shrink(),
            items: [
              for (final item in filieres)
                DropdownMenuItem(
                  value: item,
                  child: Text(item, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (choix) {
              if (choix == null) return;
              final semestresChoisis =
                  (catalogue[choix]?.keys.toList() ?? <String>[])..sort();
              onChoisi(
                Selection(
                  filiere: choix,
                  semestre: semestresChoisis.isNotEmpty
                      ? semestresChoisis.first
                      : '',
                  groupe: '',
                ),
              );
            },
          ),
        ),
        Expanded(
          child: DropdownButton<String>(
            isExpanded: true,
            value: semestre.isEmpty ? null : semestre,
            underline: const SizedBox.shrink(),
            items: [
              for (final item in semestres)
                DropdownMenuItem(value: item, child: Text(item)),
            ],
            onChanged: (choix) {
              if (choix == null) return;
              onChoisi(
                Selection(
                  filiere: filiere,
                  semestre: choix,
                  groupe: (catalogue[filiere]?[choix] ?? const []).isNotEmpty
                      ? catalogue[filiere]![choix]!.first
                      : '',
                ),
              );
            },
          ),
        ),
        Expanded(
          child: DropdownButton<String>(
            isExpanded: true,
            value: groupe.isEmpty ? null : groupe,
            underline: const SizedBox.shrink(),
            items: [
              for (final item in groupes)
                DropdownMenuItem(value: item, child: Text(item)),
            ],
            onChanged: (choix) {
              if (choix == null) return;
              onChoisi(
                Selection(filiere: filiere, semestre: semestre, groupe: choix),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _ajouterFiliere(
    BuildContext context,
    GestionAcademique gestion,
  ) async {
    final controleur = TextEditingController();
    final nom = await showDialog<String>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: Text(t(context, 'Filière')),
        content: TextField(
          controller: controleur,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'MI — Mathématiques'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogue),
            child: Text(t(context, 'Annuler')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogue, controleur.text.trim()),
            child: Text(t(context, 'OK')),
          ),
        ],
      ),
    );
    if (nom == null || nom.isEmpty || !context.mounted) return;
    final catalogue = await gestion.lireCatalogue();
    catalogue[nom] = {
      'S1': ['G1'],
    };
    await gestion.enregistrerCatalogue(catalogue);
    await gestion.journaliser('Ajout filière', nom);
    _recharger();
  }

  Future<void> _ajouterSemestre(
    BuildContext context,
    GestionAcademique gestion,
    String filiere,
  ) async {
    final controleur = TextEditingController();
    final nom = await showDialog<String>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: Text(t(context, 'Semestre')),
        content: TextField(
          controller: controleur,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'S2'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogue),
            child: Text(t(context, 'Annuler')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogue, controleur.text.trim()),
            child: Text(t(context, 'OK')),
          ),
        ],
      ),
    );
    if (nom == null || nom.isEmpty) return;
    await gestion.ajouterSemestre(filiere, nom);
    _recharger();
  }

  Future<void> _ajouterGroupe(
    BuildContext context,
    GestionAcademique gestion,
    String filiere,
    String semestre,
  ) async {
    final controleur = TextEditingController();
    final nom = await showDialog<String>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: Text(t(context, 'Groupe')),
        content: TextField(
          controller: controleur,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'G4'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogue),
            child: Text(t(context, 'Annuler')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogue, controleur.text.trim()),
            child: Text(t(context, 'OK')),
          ),
        ],
      ),
    );
    if (nom == null || nom.isEmpty) return;
    await gestion.ajouterGroupe(filiere, semestre, nom);
    _recharger();
  }
}
