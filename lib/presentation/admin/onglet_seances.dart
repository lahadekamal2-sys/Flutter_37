part of '../admin_screen.dart';

/// Onglet Séances : sélecteurs de scope, liste par jour, ajout et gestion des
/// séances, collisions en temps réel.
class _OngletSeances extends StatefulWidget {
  @override
  State<_OngletSeances> createState() => _OngletSeancesState();
}

class _OngletSeancesState extends State<_OngletSeances>
    with AutomaticKeepAliveClientMixin<_OngletSeances> {
  PlanningCatalogue? _catalogue;
  Selection? _scope;
  PlanningParJour? _planning;
  List<Collision>? _collisions;
  TabController? _tabController;
  int? _dernierOnglet;
  int _generationChargement = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _recharger();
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
    if (index == 2 && _dernierOnglet != 2 && _planning != null) {
      _recharger();
    }
    _dernierOnglet = index;
  }

  Future<void> _recharger() async {
    final generation = ++_generationChargement;
    final gestion = context.read<GestionAcademique>();
    final planningEtudiant = context.read<PlanningProvider>();
    final catalogue = await gestion.lireCatalogue();
    if (!mounted || generation != _generationChargement) return;
    _catalogue = catalogue;
    Selection? selectionDisponible(Selection? selection) {
      if (selection == null) return null;
      final groupes = catalogue[selection.filiere]?[selection.semestre];
      if (groupes == null || groupes.isEmpty) return null;
      return Selection(
        filiere: selection.filiere,
        semestre: selection.semestre,
        groupe: groupes.contains(selection.groupe)
            ? selection.groupe
            : groupes.first,
      );
    }

    // Keep the current scope when possible, but recover if a group was removed.
    _scope =
        selectionDisponible(_scope) ??
        selectionDisponible(planningEtudiant.selection);
    if (_scope == null) {
      final filieres = catalogue.keys.toList()..sort();
      for (final filiere in filieres) {
        final semestres = catalogue[filiere]!.keys.toList()..sort();
        for (final semestre in semestres) {
          final groupes = catalogue[filiere]![semestre] ?? const [];
          if (groupes.isEmpty) continue;
          _scope = Selection(
            filiere: filiere,
            semestre: semestre,
            groupe: groupes.first,
          );
          break;
        }
        if (_scope != null) break;
      }
      if (_scope == null) {
        if (!mounted) return;
        setState(() {
          _planning = {};
          _collisions = [];
        });
        return;
      }
    }
    final plannings = <String, PlanningParJour>{};
    final selections = await gestion.listerPlannings();
    final planningsCharges = await Future.wait(
      selections.map(gestion.lirePlanning),
    );
    if (!mounted || generation != _generationChargement) return;
    for (var index = 0; index < selections.length; index++) {
      plannings[selections[index].cle] = planningsCharges[index];
    }
    setState(() {
      _planning = plannings[_scope!.cle] ?? {};
      _collisions = detecterCollisions(plannings);
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final catalogue = _catalogue;
    final planning = _planning;
    if (catalogue == null || planning == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final gestion = context.read<GestionAcademique>();
    final couleurs = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_scope != null) ...[
          _selecteursScope(context, catalogue),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => _ajouterSeance(context, gestion),
              icon: const Icon(Icons.add),
              label: Text(t(context, 'Ajouter une séance')),
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (_collisions != null && _collisions!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _carteAdmin(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 17,
                        color: FsoPalette.redAccent,
                      ),
                      const SizedBox(width: 8),
                      _titreCarteAdmin(
                        context,
                        '${_collisions!.length} ${t(context, 'collision(s)')}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (final collision in _collisions!.take(4))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        collision.toString(),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: FsoPalette.redAccent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (planning.isEmpty)
          _carteAdmin(
            context,
            Center(
              child: Text(
                t(context, 'Aucune séance prévue.'),
                style: TextStyle(color: couleurs.onSurfaceVariant),
              ),
            ),
          )
        else
          for (var jour = 0; jour < joursSemaine.length; jour++) ...[
            if ((planning[jour] ?? const []).isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  joursSemaine[jour].toUpperCase(),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: couleurs.onSurfaceVariant,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              for (final seance in [
                ...?planning[jour],
              ]..sort((a, b) => a.horaire.compareTo(b.horaire)))
                _ligneSeance(context, jour, seance, gestion),
            ],
          ],
      ],
    );
  }

  Widget _selecteursScope(BuildContext context, PlanningCatalogue catalogue) {
    final scope = _scope!;
    final semestres = (catalogue[scope.filiere]?.keys.toList() ?? <String>[])
      ..sort();
    final groupes = catalogue[scope.filiere]?[scope.semestre] ?? const [];
    return _carteAdmin(
      context,
      Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: scope.filiere,
              isExpanded: true,
              selectedItemBuilder: (context) => [
                for (final filiere in catalogue.keys.toList()..sort())
                  Text(
                    filiere.split(' — ').first.trim(),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
              decoration: InputDecoration(
                labelText: t(context, 'Filière'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
              items: [
                for (final filiere in catalogue.keys.toList()..sort())
                  DropdownMenuItem(
                    value: filiere,
                    child: Text(filiere, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (choix) {
                if (choix == null) return;
                final semestres = catalogue[choix]!.keys.toList()..sort();
                final groupes = catalogue[choix]![semestres.first] ?? const [];
                setState(() {
                  _scope = Selection(
                    filiere: choix,
                    semestre: semestres.first,
                    groupe: groupes.isNotEmpty ? groupes.first : '',
                  );
                });
                _recharger();
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: scope.semestre,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: t(context, 'Semestre'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
              items: [
                for (final semestre in semestres)
                  DropdownMenuItem(value: semestre, child: Text(semestre)),
              ],
              onChanged: (choix) {
                if (choix == null) return;
                final groupes = catalogue[scope.filiere]![choix] ?? const [];
                setState(() {
                  _scope = Selection(
                    filiere: scope.filiere,
                    semestre: choix,
                    groupe: groupes.isNotEmpty ? groupes.first : '',
                  );
                });
                _recharger();
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: scope.groupe,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: t(context, 'Groupe'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
              items: [
                for (final groupe in groupes)
                  DropdownMenuItem(value: groupe, child: Text(groupe)),
              ],
              onChanged: (choix) {
                if (choix == null) return;
                setState(() {
                  _scope = Selection(
                    filiere: scope.filiere,
                    semestre: scope.semestre,
                    groupe: choix,
                  );
                });
                _recharger();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _ligneSeance(
    BuildContext context,
    int jour,
    Seance seance,
    GestionAcademique gestion,
  ) {
    final couleurs = Theme.of(context).colorScheme;
    return Container(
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
                  '${seance.type} · ${seance.matiere}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: _encreAdmin(context),
                    decoration: seance.annulee
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${formaterHoraire(seance.horaire)} · '
                  '${seance.salle} (${seance.enseignant})',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: couleurs.onSurfaceVariant,
                    fontFeatures: FsoTypographie.chiffresTabulaires,
                  ),
                ),
                if (seance.estimee) ...[
                  const SizedBox(height: 4),
                  Text(
                    t(context, 'Brouillon estimé · modifier pour confirmer'),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: FsoPalette.amberAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (salleModifiee(seance)) ...[
                  const SizedBox(height: 5),
                  AlerteSalle(seance: seance),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: t(context, 'Modifier'),
            icon: const Icon(Icons.edit_outlined, size: 18),
            onPressed: () => _modifierSeance(context, jour, seance, gestion),
          ),
          IconButton(
            tooltip: t(context, 'Salle modifiée'),
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            onPressed: () => _changerSalle(context, jour, seance, gestion),
          ),
          IconButton(
            tooltip: seance.annulee
                ? t(context, 'Séance rétablie')
                : t(context, 'Séance annulée'),
            icon: Icon(
              seance.annulee ? Icons.restore_rounded : Icons.block_rounded,
              size: 18,
              color: seance.annulee
                  ? FsoPalette.greenAccent
                  : FsoPalette.amberAccent,
            ),
            onPressed: () => _basculerAnnulation(jour, seance, gestion),
          ),
          IconButton(
            tooltip: t(context, 'Supprimer'),
            icon: Icon(
              Icons.delete_outline,
              size: 18,
              color: FsoPalette.redAccent,
            ),
            onPressed: () => _supprimerSeance(context, jour, seance, gestion),
          ),
        ],
      ),
    );
  }

  Future<void> _ajouterSeance(
    BuildContext context,
    GestionAcademique gestion,
  ) async {
    final scope = _scope;
    if (scope == null) return;
    final resultat = await Navigator.of(context).push<MapEntry<int, Seance>>(
      MaterialPageRoute(builder: (_) => AjouterSeanceScreen(selection: scope)),
    );
    if (resultat == null || !context.mounted) return;
    await _appliquerAjout(
      context,
      gestion,
      scope: scope,
      jour: resultat.key,
      nouvelle: resultat.value,
    );
  }

  Future<void> _modifierSeance(
    BuildContext context,
    int jour,
    Seance seance,
    GestionAcademique gestion,
  ) async {
    final resultat = await Navigator.of(context).push<MapEntry<int, Seance>>(
      MaterialPageRoute(
        builder: (_) =>
            AjouterSeanceScreen(seanceInitiale: MapEntry(jour, seance)),
      ),
    );
    if (resultat == null || !context.mounted) return;
    await _appliquerModification(
      context,
      gestion,
      ancienJour: jour,
      ancienne: seance,
      nouveauJour: resultat.key,
      nouvelle: resultat.value,
    );
  }

  Future<void> _appliquerAjout(
    BuildContext context,
    GestionAcademique gestion, {
    required Selection scope,
    required int jour,
    required Seance nouvelle,
  }) async {
    final messager = ScaffoldMessenger.of(context);
    final ancien = _planning;
    if (ancien == null) return;
    try {
      final planning = Map<int, List<Seance>>.of(ancien);
      final occupant = seanceEnConflit([...?planning[jour]], nouvelle.horaire);
      if (occupant != null) throw ConflitHoraire(occupant);
      planning[jour] = [...?planning[jour], nouvelle];
      await _ecrireEtSignaler(
        context,
        gestion,
        scope,
        ancien,
        planning,
        action: 'Ajout séance',
        cible: '${nouvelle.matiere} · ${scope.groupe}',
      );
      await _recharger();
    } on ConflitHoraire catch (erreur) {
      messager.showSnackBar(
        SnackBar(content: Text('Conflit : ${erreur.occupant.matiere}')),
      );
    } catch (erreur) {
      messager.showSnackBar(SnackBar(content: Text('$erreur')));
    }
  }

  Future<void> _changerSalle(
    BuildContext context,
    int jour,
    Seance seance,
    GestionAcademique gestion,
  ) async {
    final controleur = TextEditingController(text: seance.salle);
    final salle = await showDialog<String>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: Text(t(context, 'Salle modifiée')),
        content: TextField(controller: controleur, autofocus: true),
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
    if (salle == null || salle == seance.salle || !context.mounted) return;
    final nouvelleSalle = ancienneSalleApresModification(seance, salle);
    await _appliquerModification(
      context,
      gestion,
      ancienJour: jour,
      ancienne: seance,
      nouveauJour: jour,
      nouvelle: seance.copyWith(salle: salle, ancienneSalle: nouvelleSalle),
    );
  }

  /// Écrit le planning modifié, journalise, recharge l'espace étudiant si le
  /// scope correspond, puis génère les alertes (salle, annulation, rétabli).
  Future<void> _ecrireEtSignaler(
    BuildContext context,
    GestionAcademique gestion,
    Selection scope,
    PlanningParJour ancien,
    PlanningParJour nouveau, {
    String action = 'Modification séance',
    String cible = '',
  }) async {
    final planningEtudiant = context.read<PlanningProvider>();
    final rappels = context.read<RappelsProvider>();
    await gestion.enregistrerPlanning(scope, nouveau);
    if (cible.isNotEmpty || action.isNotEmpty) {
      await gestion.journaliser(action, cible);
    }
    if (planningEtudiant.selection == scope) {
      await planningEtudiant.charger(scope);
    }
    try {
      await rappels.enregistrerModifications(
        selection: scope,
        ancien: ancien,
        nouveau: nouveau,
      );
      await rappels.synchroniser(scope, nouveau);
    } catch (_) {
      // L'alerte reste retracée dans le journal même si l'affichage échoue.
    }
  }

  Future<void> _basculerAnnulation(
    int jour,
    Seance seance,
    GestionAcademique gestion,
  ) async {
    final scope = _scope;
    final ancien = _planning;
    if (scope == null || ancien == null) return;
    final planning = Map<int, List<Seance>>.of(ancien);
    final liste = [...?planning[jour]];
    final index = liste.indexWhere((s) => identical(s, seance));
    if (index < 0) return;
    liste[index] = seance.copyWith(annulee: !seance.annulee);
    planning[jour] = liste;
    final contexte = context;
    await _ecrireEtSignaler(
      contexte,
      gestion,
      scope,
      ancien,
      planning,
      action: seance.annulee ? 'Rétablissement séance' : 'Annulation séance',
      cible: '${seance.matiere} · ${scope.groupe}',
    );
    _recharger();
  }

  Future<void> _supprimerSeance(
    BuildContext context,
    int jour,
    Seance seance,
    GestionAcademique gestion,
  ) async {
    final confirmer = await showDialog<bool>(
      context: context,
      builder: (dialogue) => AlertDialog(
        title: Text(t(context, 'Supprimer la séance ?')),
        content: Text(
          '« ${seance.matiere} » (${formaterHoraire(seance.horaire)})',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogue, false),
            child: Text(t(context, 'Annuler')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: FsoPalette.redAccent,
            ),
            onPressed: () => Navigator.pop(dialogue, true),
            child: Text(t(context, 'Supprimer')),
          ),
        ],
      ),
    );
    if (confirmer != true || !context.mounted) return;
    final scope = _scope;
    final ancien = _planning;
    if (scope == null || ancien == null) return;
    final planning = Map<int, List<Seance>>.of(ancien);
    final liste = [...?planning[jour]];
    liste.removeWhere((s) => identical(s, seance));
    planning[jour] = liste;
    await _ecrireEtSignaler(
      context,
      gestion,
      scope,
      ancien,
      planning,
      action: 'Suppression séance',
      cible: '${seance.matiere} · ${scope.groupe}',
    );
    _recharger();
  }

  Future<void> _appliquerModification(
    BuildContext context,
    GestionAcademique gestion, {
    required int ancienJour,
    required Seance ancienne,
    required int nouveauJour,
    required Seance nouvelle,
  }) async {
    final messager = ScaffoldMessenger.of(context);
    final scope = _scope;
    final ancien = _planning;
    if (scope == null || ancien == null) return;
    try {
      final planning = Map<int, List<Seance>>.of(ancien);
      // Retirer l'ancienne version.
      final ancienneListe = [...?planning[ancienJour]];
      ancienneListe.removeWhere((s) => identical(s, ancienne));
      planning[ancienJour] = ancienneListe;
      // Conflit si déplacement réel.
      final deplacee =
          ancienJour != nouveauJour || ancienne.horaire != nouvelle.horaire;
      if (deplacee) {
        final occupant = seanceEnConflit([
          ...?planning[nouveauJour],
        ], nouvelle.horaire);
        if (occupant != null) throw ConflitHoraire(occupant);
      }
      final nouvelleListe = [...?planning[nouveauJour], nouvelle];
      planning[nouveauJour] = nouvelleListe;
      await _ecrireEtSignaler(
        context,
        gestion,
        scope,
        ancien,
        planning,
        action: 'Modification séance',
        cible: '${nouvelle.matiere} · ${scope.groupe}',
      );
      await _recharger();
    } on ConflitHoraire catch (erreur) {
      messager.showSnackBar(
        SnackBar(content: Text('Conflit : ${erreur.occupant.matiere}')),
      );
    } catch (erreur) {
      messager.showSnackBar(SnackBar(content: Text('$erreur')));
    }
  }
}
