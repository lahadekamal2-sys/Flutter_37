import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:provider/provider.dart';

import '../data/admin_code.dart';
import '../domain/entities/local.dart';
import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart';
import '../domain/repositories.dart';
import 'ajouter_seance_screen.dart';
import 'app_theme.dart';
import 'langues.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';
import 'widgets/alerte_salle.dart';
import 'widgets/fso_logo_mark.dart';

enum _EtatAcces { chargement, aConfigurer, verrouille, ouvert }

/// Console d'administration FSO — fiche §4 écran 8 : configuration locale du
/// code à la première ouverture, vérification SHA-256 salée, blocage
/// temporaire après échecs répétés, verrouillage automatique après 5 min
/// d'inactivité, TabBar de 5 onglets.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  _EtatAcces _etat = _EtatAcces.chargement;
  int _blocageRestant = 0;
  Timer? _compteRebours;
  DateTime _derniereActivite = DateTime.now();
  Timer? _surveillanceInactivite;

  @override
  void initState() {
    super.initState();
    _chargerEtat();
  }

  @override
  void dispose() {
    _compteRebours?.cancel();
    _surveillanceInactivite?.cancel();
    super.dispose();
  }

  AdminCodeSecurise get _code => context.read<AdminCodeSecurise>();

  Future<void> _chargerEtat() async {
    final configure = await _code.estConfigure;
    final blocage = await _code.blocageRestant;
    if (!mounted) return;
    setState(() {
      _etat = configure ? _EtatAcces.verrouille : _EtatAcces.aConfigurer;
      _blocageRestant = blocage;
    });
    _demarrerRebours();
  }

  void _demarrerRebours() {
    _compteRebours?.cancel();
    if (_blocageRestant <= 0) return;
    _compteRebours = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _blocageRestant = (_blocageRestant - 1).clamp(0, 1 << 30));
      if (_blocageRestant == 0) timer.cancel();
    });
  }

  void _noterActivite() => _derniereActivite = DateTime.now();

  void _surveillerInactivite() {
    _surveillanceInactivite?.cancel();
    _derniereActivite = DateTime.now();
    _surveillanceInactivite = Timer.periodic(const Duration(seconds: 15), (
      timer,
    ) {
      if (!mounted) return timer.cancel();
      if (DateTime.now().difference(_derniereActivite) >=
          const Duration(minutes: 5)) {
        // Verrouillage automatique après 5 min d'inactivité.
        timer.cancel();
        setState(() {
          _etat = _EtatAcces.verrouille;
          _blocageRestant = 0;
        });
      }
    });
  }

  Future<void> _deverrouiller(String code) async {
    final messager = ScaffoldMessenger.of(context);
    final resultat = await _code.verifier(code);
    if (!mounted) return;
    switch (resultat) {
      case ResultatVerification.reussi:
        setState(() => _etat = _EtatAcces.ouvert);
        _surveillerInactivite();
      case ResultatVerification.echec:
        messager.showSnackBar(
          SnackBar(content: Text(t(context, 'Code incorrect'))),
        );
      case ResultatVerification.bloque:
        final blocage = await _code.blocageRestant;
        if (!mounted) return;
        setState(() => _blocageRestant = blocage);
        _demarrerRebours();
        messager.showSnackBar(
          SnackBar(content: Text('${t(context, 'Réessayer')} : $blocage s.')),
        );
    }
  }

  Future<void> _configurer(String code, String confirmation) async {
    final messager = ScaffoldMessenger.of(context);
    if (code.trim().length < 4) {
      messager.showSnackBar(
        SnackBar(content: const Text('Minimum 4 caractères.')),
      );
      return;
    }
    if (code != confirmation) {
      messager.showSnackBar(
        const SnackBar(content: Text('Les deux codes ne correspondent pas.')),
      );
      return;
    }
    try {
      await _code.configurer(code);
      if (!mounted) return;
      setState(() => _etat = _EtatAcces.ouvert);
      _surveillerInactivite();
    } catch (erreur) {
      messager.showSnackBar(SnackBar(content: Text('$erreur')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (_etat) {
      _EtatAcces.chargement => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      _EtatAcces.aConfigurer => _EcranConfiguration(onValider: _configurer),
      _EtatAcces.verrouille => _EcranVerrouille(
        blocageRestant: _blocageRestant,
        onDeverrouiller: _deverrouiller,
      ),
      _EtatAcces.ouvert => Listener(
        onPointerDown: (_) => _noterActivite(),
        child: _ConsoleAdmin(
          onVerrouiller: () {
            _surveillanceInactivite?.cancel();
            setState(() {
              _etat = _EtatAcces.verrouille;
              _blocageRestant = 0;
            });
          },
        ),
      ),
    };
  }
}

/// Écran de configuration du premier code (épuré, fiche §4 écran 8).
class _EcranConfiguration extends StatefulWidget {
  const _EcranConfiguration({required this.onValider});

  final void Function(String code, String confirmation) onValider;

  @override
  State<_EcranConfiguration> createState() => _EcranConfigurationState();
}

class _EcranConfigurationState extends State<_EcranConfiguration> {
  final _code = TextEditingController();
  final _confirmation = TextEditingController();
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(t(context, 'Administration FSO')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: t(context, 'Espace étudiant'),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: FsoLogoMark(taille: 56)),
                const SizedBox(height: 16),
                Text(
                  t(context, 'Configurer le code administrateur'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _code,
                  autofocus: true,
                  obscureText: !_visible,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: t(context, 'Code administrateur'),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _visible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => _visible = !_visible),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _confirmation,
                  obscureText: !_visible,
                  decoration: InputDecoration(
                    labelText: t(context, 'Confirmer le code'),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () =>
                      widget.onValider(_code.text, _confirmation.text),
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

/// Écran de verrouillage épuré : logo + titre + champ mot de passe avec œil
/// + bouton Déverrouiller (fiche §4 écran 8).
class _EcranVerrouille extends StatefulWidget {
  const _EcranVerrouille({
    required this.blocageRestant,
    required this.onDeverrouiller,
  });

  final int blocageRestant;
  final void Function(String code) onDeverrouiller;

  @override
  State<_EcranVerrouille> createState() => _EcranVerrouilleState();
}

class _EcranVerrouilleState extends State<_EcranVerrouille> {
  final _controleur = TextEditingController();
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final bloque = widget.blocageRestant > 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(t(context, 'Administration FSO')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: t(context, 'Espace étudiant'),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: FsoLogoMark(taille: 56)),
                const SizedBox(height: 16),
                Text(
                  t(context, 'Administration FSO'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _controleur,
                  autofocus: !bloque,
                  obscureText: !_visible,
                  enabled: !bloque,
                  onSubmitted: bloque
                      ? null
                      : (valeur) => widget.onDeverrouiller(valeur),
                  decoration: InputDecoration(
                    labelText: t(context, 'Code administrateur'),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _visible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => _visible = !_visible),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: bloque
                      ? null
                      : () => widget.onDeverrouiller(_controleur.text),
                  child: Text(
                    bloque
                        ? '${t(context, 'Réessayer')} dans '
                              '${widget.blocageRestant} s'
                        : t(context, 'Déverrouiller'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Console déverrouillée : AppBar « Administration FSO », retour Espace
/// étudiant, cadenas Verrouiller, TabBar scrollable à 5 onglets.
class _ConsoleAdmin extends StatelessWidget {
  const _ConsoleAdmin({required this.onVerrouiller});

  final VoidCallback onVerrouiller;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t(context, 'Administration FSO')),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: t(context, 'Espace étudiant'),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.lock_outline),
              tooltip: t(context, 'Verrouiller'),
              onPressed: onVerrouiller,
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: couleurs.primary,
            unselectedLabelColor: couleurs.onSurfaceVariant,
            tabs: [
              Tab(text: t(context, 'Aperçu')),
              Tab(text: t(context, 'Filières')),
              Tab(text: t(context, 'Séances')),
              Tab(text: t(context, 'Locaux')),
              Tab(text: t(context, 'Système')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            const _OngletApercu(),
            _OngletFilieres(),
            _OngletSeances(),
            const _OngletLocaux(),
            const _OngletSysteme(),
          ],
        ),
      ),
    );
  }
}

/// Interface monochrome ardoise : cartes KPI, listes simples, accent bleu
/// réservé aux actions principales, rouge réservé aux suppressions/erreurs.
Color _encreAdmin(BuildContext context) =>
    Theme.of(context).colorScheme.onSurface;

Widget _carteAdmin(BuildContext context, Widget child, {EdgeInsets? padding}) {
  final couleurs = Theme.of(context).colorScheme;
  return Container(
    width: double.infinity,
    padding: padding ?? const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: couleurs.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: couleurs.outlineVariant),
    ),
    child: child,
  );
}

Text _titreCarteAdmin(BuildContext context, String texte) =>
    Text(texte, style: Theme.of(context).textTheme.titleSmall);

/// Onglet Aperçu : 4 cartes KPI monochromes (Séances, Filières, Locaux,
/// Groupes), carte Filières (Nom · X séances), activité récente (6 dernières
/// entrées du journal).
class _OngletApercu extends StatefulWidget {
  const _OngletApercu();

  @override
  State<_OngletApercu> createState() => _OngletApercuState();
}

class _OngletApercuState extends State<_OngletApercu>
    with AutomaticKeepAliveClientMixin<_OngletApercu> {
  late Future<_VueApercu> _chargement;
  TabController? _tabController;
  int? _dernierOnglet;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _chargement = _charger(context.read<GestionAcademique>());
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
    if (index == 0 && _dernierOnglet != 0) {
      setState(() {
        _chargement = _charger(context.read<GestionAcademique>());
      });
    }
    _dernierOnglet = index;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<_VueApercu>(
      future: _chargement,
      builder: (context, instantane) {
        if (!instantane.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final vue = instantane.data!;
        final couleurs = Theme.of(context).colorScheme;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                for (final kpi in [
                  (t(context, 'Séances'), vue.totalSeances),
                  (t(context, 'Filières'), vue.catalogue.length),
                  (t(context, 'Locaux'), vue.locaux.length),
                  (
                    t(context, 'Groupes'),
                    vue.catalogue.values.fold(
                      0,
                      (total, semestres) =>
                          total +
                          semestres.values.fold(
                            0,
                            (somme, groupes) => somme + groupes.length,
                          ),
                    ),
                  ),
                ]) ...[
                  Expanded(child: _kpi(context, kpi.$1, kpi.$2)),
                  const SizedBox(width: 10),
                ],
              ],
            ),
            const SizedBox(height: 16),
            _carteAdmin(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _titreCarteAdmin(context, t(context, 'Filières')),
                  const SizedBox(height: 8),
                  if (vue.catalogue.isEmpty)
                    Text(
                      '—',
                      style: TextStyle(color: couleurs.onSurfaceVariant),
                    )
                  else
                    for (final filiere in vue.catalogue.entries) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          '${filiere.key} · '
                          '${vue.seancesParFiliere[filiere.key] ?? 0} '
                          '${t(context, 'Séances')}',
                          style: TextStyle(
                            fontSize: 13,
                            color: _encreAdmin(context),
                          ),
                        ),
                      ),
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
                  _titreCarteAdmin(context, t(context, 'Alertes')),
                  const SizedBox(height: 8),
                  Text(
                    t(context, 'Activité récente'),
                    style: TextStyle(
                      fontSize: 12,
                      color: couleurs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (vue.journal.isEmpty)
                    Text(
                      '—',
                      style: TextStyle(color: couleurs.onSurfaceVariant),
                    )
                  else
                    for (final entree in vue.journal.take(6)) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          '${entree.action} · ${entree.cible}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: _encreAdmin(context),
                          ),
                        ),
                      ),
                    ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<_VueApercu> _charger(GestionAcademique gestion) async {
    final catalogueFuture = gestion.lireCatalogue();
    final locauxFuture = gestion.listerLocaux();
    final journalFuture = gestion.chargerJournal();
    final selectionsFuture = gestion.listerPlannings();
    final catalogue = await catalogueFuture;
    final locaux = await locauxFuture;
    final journal = await journalFuture;
    final selections = await selectionsFuture;
    final plannings = await Future.wait(selections.map(gestion.lirePlanning));
    final seancesParFiliere = <String, int>{};
    var totalSeances = 0;
    for (var index = 0; index < selections.length; index++) {
      final selection = selections[index];
      final planning = plannings[index];
      final total = planning.values.fold<int>(
        0,
        (total, seances) => total + seances.length,
      );
      totalSeances += total;
      seancesParFiliere[selection.filiere] =
          (seancesParFiliere[selection.filiere] ?? 0) + total;
    }
    return (
      catalogue: catalogue,
      locaux: locaux,
      journal: journal,
      totalSeances: totalSeances,
      seancesParFiliere: seancesParFiliere,
    );
  }
}

typedef _VueApercu = ({
  PlanningCatalogue catalogue,
  List<LocalSalle> locaux,
  List<EntreeJournal> journal,
  int totalSeances,
  Map<String, int> seancesParFiliere,
});

Widget _kpi(BuildContext context, String label, int valeur) {
  final couleurs = Theme.of(context).colorScheme;
  return Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: BoxDecoration(
      color: couleurs.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: couleurs.outlineVariant),
    ),
    child: Column(
      children: [
        Text(
          '$valeur',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: _encreAdmin(context),
            fontFeatures: FsoTypographie.chiffresTabulaires,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 10.5, color: couleurs.onSurfaceVariant),
        ),
      ],
    ),
  );
}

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
