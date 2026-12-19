part of '../admin_screen.dart';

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
        final totalGroupes = vue.catalogue.values.fold<int>(
          0,
          (total, semestres) =>
              total +
              semestres.values.fold<int>(
                0,
                (somme, groupes) => somme + groupes.length,
              ),
        );
        final kpis = [
          (t(context, 'Séances'), vue.totalSeances, Icons.event_note_rounded),
          (t(context, 'Filières'), vue.catalogue.length, Icons.school_rounded),
          (t(context, 'Locaux'), vue.locaux.length, Icons.meeting_room_rounded),
          (t(context, 'Groupes'), totalGroupes, Icons.groups_rounded),
        ];
        final maxFiliere = vue.seancesParFiliere.values.fold<int>(
          1,
          (m, v) => v > m ? v : m,
        );
        final cartes = <Widget>[
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 72,
            ),
            children: [
              for (final kpi in kpis) _kpi(context, kpi.$1, kpi.$2, kpi.$3),
            ],
          ),
          _carteAdmin(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _titreCarteAdmin(context, t(context, 'Filières')),
                const SizedBox(height: 12),
                if (vue.catalogue.isEmpty)
                  Text('—', style: TextStyle(color: couleurs.onSurfaceVariant))
                else
                  for (final filiere in vue.catalogue.keys)
                    _barreFiliere(
                      context,
                      filiere,
                      vue.seancesParFiliere[filiere] ?? 0,
                      maxFiliere,
                    ),
              ],
            ),
          ),
          _carteAdmin(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _titreCarteAdmin(context, t(context, 'Activité récente')),
                const SizedBox(height: 10),
                if (vue.journal.isEmpty)
                  Text(
                    t(context, 'Aucune modification pour le moment.'),
                    style: TextStyle(color: couleurs.onSurfaceVariant),
                  )
                else
                  for (final entree in vue.journal.take(6))
                    _ligneJournal(context, entree),
              ],
            ),
          ),
        ];
        // Colonne dans un défilement simple : quelques cartes seulement, toutes
        // construites d'emblée (pas de construction paresseuse hors écran).
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (final (index, carte) in cartes.indexed) ...[
                ApparitionCascade(index: index, child: carte),
                const SizedBox(height: 14),
              ],
            ],
          ),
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

/// Carte KPI : icône, valeur qui monte jusqu'à son total, libellé.
Widget _kpi(BuildContext context, String label, int valeur, IconData icone) {
  final couleurs = Theme.of(context).colorScheme;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: couleurs.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: couleurs.outlineVariant),
    ),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: couleurs.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icone, size: 20, color: couleurs.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: valeur),
                duration: const Duration(milliseconds: 900),
                curve: FsoMouvement.courbe,
                builder: (context, v, _) => Text(
                  '$v',
                  style: TextStyle(
                    fontSize: 22,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: _encreAdmin(context),
                    fontFeatures: FsoTypographie.chiffresTabulaires,
                  ),
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: couleurs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Barre horizontale animée : une filière et son nombre de séances.
Widget _barreFiliere(BuildContext context, String nom, int valeur, int max) {
  final couleurs = Theme.of(context).colorScheme;
  final code = nom.split(' — ').first.trim();
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        SizedBox(
          width: 34,
          child: Text(
            code,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _encreAdmin(context),
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: valeur / max),
              duration: const Duration(milliseconds: 800),
              curve: FsoMouvement.courbe,
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 10,
                backgroundColor: couleurs.outlineVariant.withValues(
                  alpha: 0.45,
                ),
                color: couleurs.primary,
              ),
            ),
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            '$valeur',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: couleurs.onSurfaceVariant,
              fontFeatures: FsoTypographie.chiffresTabulaires,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Ligne de la frise d'activité : pastille, action, cible, date.
Widget _ligneJournal(BuildContext context, EntreeJournal entree) {
  final couleurs = Theme.of(context).colorScheme;
  final d = entree.date;
  final date =
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: couleurs.primary,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '${entree.action} · ${entree.cible}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, color: _encreAdmin(context)),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          date,
          style: TextStyle(fontSize: 11, color: couleurs.onSurfaceVariant),
        ),
      ],
    ),
  );
}
